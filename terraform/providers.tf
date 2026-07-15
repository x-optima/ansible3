# terraform/providers.tf
#
# Версии Terraform и провайдера Yandex Cloud.
# Этот файл задаёт минимальные требования к окружению и подключает провайдер,
# которым создаются все ресурсы проекта: сеть, security groups и виртуальные машины.

terraform {
  # Минимальная поддерживаемая версия Terraform.
  # Зафиксирована, чтобы поведение языка и провайдеров было предсказуемым
  # при выполнении домашнего задания на разных машинах.
  required_version = ">= 1.5.0"

  required_providers {
    # Официальный провайдер Yandex Cloud для управления Compute, VPC и др.
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.130"
    }

    # Провайдер local — запись сгенерированного Ansible inventory (prod.yml) на диск.
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }

  # State хранится локально в terraform.tfstate.
  # Для командной работы можно позже подключить backend "s3"
  # (Yandex Object Storage) — см. документацию Yandex Cloud.
}

# Конфигурация провайдера Yandex Cloud.
# Все идентификаторы и путь к ключу берутся из переменных (terraform.tfvars),
# чтобы не хардкодить секреты и ID облака в коде.
provider "yandex" {
  # ID облака, в котором разворачивается инфраструктура.
  cloud_id = var.cloud_id

  # ID каталога (folder), куда Terraform создаёт ресурсы.
  folder_id = var.folder_id

  # Зона по умолчанию для зональных ресурсов, если зона не указана явно.
  zone = var.default_zone

  # JSON-ключ сервисного аккаунта, от имени которого Terraform вызывает API YC.
  # pathexpand() раскрывает ~ в домашний каталог пользователя.
  service_account_key_file = pathexpand(var.service_account_key_file)
}
