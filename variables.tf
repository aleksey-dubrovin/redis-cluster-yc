variable "yc_token" {
  type      = string
  sensitive = true
}

variable "yc_cloud_id" {
  type = string
}

variable "yc_folder_id" {
  type = string
}

variable "yc_zone" {
  type    = string
}

variable "instance_count" {
  type    = number
  default = 3
}

variable "cores_per_instance" {
  type    = number
  default = 2
}

variable "ram_per_instance_gb" {
  type    = number
  default = 4
}

variable "core_fraction" {
  type    = number
  default = 50
}

variable "disk_size_gb" {
  type    = number
  default = 20
}

variable "ssh_public_key" {
  type    = string
}

# Опционально: отключить NAT (если ВМ имеют прямой доступ)
variable "enable_nat_gateway" {
  type    = bool
  default = true
}

variable "vm_username" {
  description = "Имя пользователя на ВМ"
  type        = string
  default     = "redis"
}

variable "user_password_hash" {
  description = "Хеш пароля пользователя (можно получить командой: python3 -c 'import crypt; print(crypt.crypt(\"пароль\", crypt.mksalt(crypt.METHOD_SHA512)))')"
  type        = string
  sensitive   = true
}
