# terraform/variables.tf
#
# Входные переменные root-модуля.
# Реальные значения задаются в terraform.tfvars (файл в .gitignore, не коммитится).
# Шаблон без секретов: terraform.tfvars.example.

# --- Параметры доступа Terraform к Yandex Cloud ---

variable "cloud_id" {
  type        = string
  description = "ID облака Yandex Cloud, в котором создаются ресурсы проекта."
}

variable "folder_id" {
  type        = string
  description = "ID каталога (folder) внутри облака — область, где Terraform создаёт VPC и ВМ."
}

variable "default_zone" {
  type        = string
  description = "Зона доступности по умолчанию (например ru-central1-a) для подсети и виртуальных машин."
}

variable "service_account_key_file" {
  type        = string
  description = "Путь к JSON-файлу авторизованного ключа сервисного аккаунта для провайдера yandex."
}

variable "project_name" {
  type        = string
  description = "Префикс имён ресурсов (VPC, подсети, SG, ВМ). Помогает отличать ресурсы этого проекта в консоли YC."
}

# --- Параметры виртуальных машин ---

variable "ssh_public_key" {
  type        = string
  description = "Публичный SSH-ключ, который cloud-init добавит пользователю на каждой ВМ для доступа Ansible и администрирования."
  sensitive   = true
}

variable "vm_user" {
  type        = string
  description = "Имя UNIX-пользователя, создаваемого на ВМ через cloud-init (используется также в Ansible inventory)."
  default     = "yc-user"
}

variable "vm_image_family" {
  type        = string
  description = "Семейство образа ОС в Yandex Cloud (например ubuntu-2204-lts). Образ выбирается автоматически по family."
  default     = "ubuntu-2204-lts"
}

# --- Вычислительные ресурсы ВМ (общие для всех трёх хостов) ---

variable "vm_cores" {
  type        = number
  description = "Количество vCPU на каждой виртуальной машине."
  default     = 2
}

variable "vm_memory" {
  type        = number
  description = "Объём RAM на каждой виртуальной машине, ГБ."
  default     = 2
}

variable "vm_core_fraction" {
  type        = number
  description = "Гарантированная доля CPU в процентах (20 — типовой минимальный профиль в YC)."
  default     = 20
}

variable "vm_disk_size" {
  type        = number
  description = "Размер загрузочного диска каждой ВМ, ГБ."
  default     = 15
}

# --- Генерация Ansible inventory ---

variable "ansible_inventory_path" {
  type        = string
  description = "Путь к файлу prod.yml, который Terraform сгенерирует после apply (для запуска Ansible playbook)."
  default     = "../ansible/prod.yml"
}

variable "ansible_ssh_private_key_file" {
  type        = string
  description = "Путь к приватному SSH-ключу в inventory (должен соответствовать паре к ssh_public_key)."
  default     = "~/.ssh/id_ed25519"
}
