terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.120"
    }
  }
}

provider "yandex" {
  token     = var.yc_token
  cloud_id  = var.yc_cloud_id
  folder_id = var.yc_folder_id
  zone      = var.yc_zone
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2204-lts"
}

# ==================== СЕТЬ И NAT ====================

resource "yandex_vpc_network" "redis-network" {
  name = "redis-network"
}

# NAT Gateway для выхода в интернет
resource "yandex_vpc_gateway" "nat_gateway" {
  name = "redis-nat-gateway"
  shared_egress_gateway {}
}

# Таблица маршрутизации с маршрутом по умолчанию через NAT Gateway
resource "yandex_vpc_route_table" "redis-route-table" {
  name       = "redis-route-table"
  network_id = yandex_vpc_network.redis-network.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gateway.id
  }
}

# Подсеть с привязкой к route table
resource "yandex_vpc_subnet" "redis-subnet" {
  name           = "redis-subnet"
  zone           = var.yc_zone
  v4_cidr_blocks = ["192.168.10.0/24"]
  network_id     = yandex_vpc_network.redis-network.id
  route_table_id = yandex_vpc_route_table.redis-route-table.id
}

# ==================== SECURITY GROUP ====================

resource "yandex_vpc_security_group" "redis-sg" {
  name        = "redis-sg"
  description = "Security group for Redis cluster"
  network_id  = yandex_vpc_network.redis-network.id

  ingress {
    protocol       = "TCP"
    description    = "SSH from inside subnet"
    v4_cidr_blocks = ["192.168.10.0/24"]
    port           = 22
  }

  ingress {
    protocol       = "TCP"
    description    = "Redis 6379"
    v4_cidr_blocks = ["192.168.10.0/24"]
    port           = 6379
  }

  ingress {
    protocol       = "TCP"
    description    = "Redis 6380"
    v4_cidr_blocks = ["192.168.10.0/24"]
    port           = 6380
  }

  ingress {
    protocol       = "TCP"
    description    = "Redis bus 16379"
    v4_cidr_blocks = ["192.168.10.0/24"]
    port           = 16379
  }

  ingress {
    protocol       = "TCP"
    description    = "Redis bus 16380"
    v4_cidr_blocks = ["192.168.10.0/24"]
    port           = 16380
  }

  egress {
    protocol       = "ANY"
    description    = "Allow all outbound (через NAT)"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# ==================== CLOUD-INIT ====================

data "template_file" "user_data" {
  template = file("${path.module}/scripts/user-data.yaml")
  vars = {
    ssh_public_key     = chomp(file(var.ssh_public_key))
    vm_username        = var.vm_username
    user_password_hash = var.user_password_hash
  }
}

# ==================== ВИРТУАЛЬНЫЕ МАШИНЫ ====================

resource "yandex_compute_instance" "redis" {
  count = var.instance_count

  name                      = "redis-vm-${count.index + 1}"
  allow_stopping_for_update = true
  platform_id               = "standard-v3"
  zone                      = var.yc_zone

  resources {
    cores         = var.cores_per_instance
    memory        = var.ram_per_instance_gb
    core_fraction = var.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.disk_size_gb
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.redis-subnet.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.redis-sg.id]
  }

  metadata = {
    serial-port-enable = "1"
    user-data          = data.template_file.user_data.rendered
  }

  scheduling_policy {
    preemptible = true
  }
}