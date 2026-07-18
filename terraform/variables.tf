# Переменные проекта

variable "cloud_id" {
  type        = string
  description = "ID облака Yandex Cloud."
}

variable "folder_id" {
  type        = string
  description = "ID каталога в облаке."
}

variable "default_zone" {
  type        = string
  description = "Зона, например ru-central1-a."
}

variable "service_account_key_file" {
  type        = string
  description = "Путь к JSON-ключу сервисного аккаунта."
}

variable "project_name" {
  type        = string
  description = "Префикс имён ресурсов."
}

variable "ssh_public_key" {
  type        = string
  description = "Публичный SSH-ключ для доступа к ВМ."
  sensitive   = true
}

variable "vm_user" {
  type        = string
  description = "Имя пользователя на ВМ."
  default     = "yc-user"
}

variable "vm_image_family" {
  type        = string
  description = "Образ ОС, например ubuntu-2204-lts."
  default     = "ubuntu-2204-lts"
}

variable "vm_cores" {
  type        = number
  description = "Количество ядер CPU."
  default     = 2
}

variable "vm_memory" {
  type        = number
  description = "Объём RAM, ГБ."
  default     = 2
}

variable "vm_core_fraction" {
  type        = number
  description = "Доля CPU в процентах."
  default     = 20
}

variable "vm_disk_size" {
  type        = number
  description = "Размер диска, ГБ."
  default     = 15
}

variable "ansible_inventory_path" {
  type        = string
  description = "Путь к файлу prod.yml для Ansible."
  default     = "../ansible/prod.yml"
}

variable "ansible_ssh_private_key_file" {
  type        = string
  description = "Путь к приватному SSH-ключу."
  default     = "~/.ssh/id_ed25519"
}
