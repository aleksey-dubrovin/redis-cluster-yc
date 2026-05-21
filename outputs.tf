output "vm_private_ips" {
  description = "Внутренние IP адреса ВМ"
  value = {
    "redis-vm-1" = yandex_compute_instance.redis[0].network_interface[0].ip_address
    "redis-vm-2" = yandex_compute_instance.redis[1].network_interface[0].ip_address
    "redis-vm-3" = yandex_compute_instance.redis[2].network_interface[0].ip_address
  }
}

output "ssh_connection_command" {
  value = "yc compute ssh --name redis-vm-1 --user ${var.vm_username}"
}

output "cluster_creation_instruction" {
  value = <<-EOT
    ===========================================
    СОЗДАНИЕ REDIS CLUSTER (ВРУЧНУЮ)
    ===========================================
    1. Получите IP адреса ВМ:
       terraform output vm_private_ips
    2. Подключитесь к ВМ1:
       yc compute ssh --name redis-vm-1 --user ${var.vm_username}
    3. Внутри ВМ1 выполните:
       VM1_IP="..."; VM2_IP="..."; VM3_IP="..."
       echo "yes" | redis-cli --cluster create \
         $VM1_IP:6379 $VM2_IP:6379 $VM3_IP:6379 \
         $VM2_IP:6380 $VM3_IP:6380 $VM1_IP:6380 \
         --cluster-replicas 1
    4. Проверка:
       redis-cli -c -h 127.0.0.1 -p 6379 CLUSTER NODES
  EOT
}