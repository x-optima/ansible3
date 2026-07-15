# terraform/modules/vm/main.tf
#
# Переиспользуемый модуль одной виртуальной машины Yandex Compute Cloud.
# Создаёт instance с cloud-init: пользователь, SSH-ключ, python3 для Ansible.

terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

# Получаем актуальный образ по семейству (ubuntu-2204-lts и т.д.).
# Не привязываемся к конкретному image_id — YC обновляет образы внутри family.
data "yandex_compute_image" "image" {
  family = var.image_family
}

resource "yandex_compute_instance" "vm" {
  name        = var.vm_name
  platform_id = var.platform_id
  zone        = var.zone

  # hostname внутри ОС — удобно при чтении логов и в Ansible facts.
  hostname = var.vm_name

  resources {
    cores         = var.cores
    memory        = var.memory
    core_fraction = var.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.image.id
      size     = var.disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = var.subnet_id
    nat                = var.nat
    security_group_ids = var.security_group_ids
  }

  # Metadata: ssh-keys снаружи + user-data cloud-init из шаблона.
  metadata = merge(
    var.metadata,
    {
      # Serial console помогает отладить cloud-init, если SSH не поднимается.
      serial-port-enable = "1"

      user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
        vm_user        = var.vm_user
        ssh_public_key = var.ssh_public_key
      })
    }
  )

  labels = var.labels
}
