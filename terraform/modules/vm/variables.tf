# Параметры модуля виртуальной машины

variable "vm_name" {
  type        = string
  description = "Имя виртуальной машины."
}

variable "platform_id" {
  type        = string
  description = "Платформа Compute."
  default     = "standard-v3"
}

variable "zone" {
  type        = string
  description = "Зона, например ru-central1-a."
}

variable "image_family" {
  type        = string
  description = "Семейство образа ОС."
}

variable "cores" {
  type        = number
  description = "Количество ядер CPU."
  default     = 2
}

variable "memory" {
  type        = number
  description = "RAM, ГБ."
  default     = 2
}

variable "core_fraction" {
  type        = number
  description = "Доля CPU, %."
  default     = 20
}

variable "disk_size" {
  type        = number
  description = "Размер диска, ГБ."
  default     = 15
}

variable "subnet_id" {
  type        = string
  description = "ID подсети."
}

variable "nat" {
  type        = bool
  description = "Назначить публичный IP."
  default     = true
}

variable "security_group_ids" {
  type        = list(string)
  description = "Группы правил доступа."
  default     = []
}

variable "metadata" {
  type        = map(string)
  description = "Дополнительные metadata."
  default     = {}
}

variable "labels" {
  type        = map(string)
  description = "Метки в консоли Yandex Cloud."
  default     = {}
}

variable "vm_user" {
  type        = string
  description = "Пользователь на ВМ."
}

variable "ssh_public_key" {
  type        = string
  description = "Публичный SSH-ключ."
  sensitive   = true
}
