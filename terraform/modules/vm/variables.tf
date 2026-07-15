# terraform/modules/vm/variables.tf
#
# Входные параметры модуля виртуальной машины.
# Значения передаются из root-модуля (terraform/vm.tf).

variable "vm_name" {
  type        = string
  description = "Имя виртуальной машины в Yandex Cloud Console."
}

variable "platform_id" {
  type        = string
  description = "Платформа Compute (standard-v3 — универсальный выбор для учебных ВМ)."
  default     = "standard-v3"
}

variable "zone" {
  type        = string
  description = "Зона доступности, например ru-central1-a."
}

variable "image_family" {
  type        = string
  description = "Семейство образа ОС для data source yandex_compute_image."
}

variable "cores" {
  type        = number
  description = "Количество vCPU."
  default     = 2
}

variable "memory" {
  type        = number
  description = "RAM, ГБ."
  default     = 2
}

variable "core_fraction" {
  type        = number
  description = "Гарантированная доля CPU, %."
  default     = 20
}

variable "disk_size" {
  type        = number
  description = "Размер загрузочного диска, ГБ."
  default     = 15
}

variable "subnet_id" {
  type        = string
  description = "ID подсети VPC для сетевого интерфейса ВМ."
}

variable "nat" {
  type        = bool
  description = "Назначить публичный IP через NAT (true — для доступа Ansible снаружи)."
  default     = true
}

variable "security_group_ids" {
  type        = list(string)
  description = "Список ID security groups, привязанных к сетевому интерфейсу."
  default     = []
}

variable "metadata" {
  type        = map(string)
  description = "Дополнительные metadata (например дублирование ssh-keys)."
  default     = {}
}

variable "labels" {
  type        = map(string)
  description = "Метки Yandex Cloud для фильтрации ресурсов."
  default     = {}
}

variable "vm_user" {
  type        = string
  description = "UNIX-пользователь, создаваемый cloud-init."
}

variable "ssh_public_key" {
  type        = string
  description = "Публичный SSH-ключ для authorized_keys."
  sensitive   = true
}
