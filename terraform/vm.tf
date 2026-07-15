# terraform/vm.tf
#
# Три виртуальные машины для домашнего задания Ansible.
# Каждая ВМ создаётся через переиспользуемый модуль ./modules/vm
# с собственной security group и меткой role.

module "vm" {
  source   = "./modules/vm"
  for_each = local.vms

  # Имя ВМ в Yandex Cloud: netology-ansible-clickhouse, -vector, -lighthouse.
  vm_name = "${var.project_name}-${each.key}"

  vm_user        = var.vm_user
  ssh_public_key = var.ssh_public_key
  zone           = var.default_zone
  image_family   = var.vm_image_family
  subnet_id      = yandex_vpc_subnet.app.id

  # Публичный IP нужен для подключения Ansible с вашей рабочей машины.
  nat = true

  cores         = var.vm_cores
  memory        = var.vm_memory
  core_fraction = var.vm_core_fraction
  disk_size     = var.vm_disk_size

  # Security group выбирается по роли хоста (см. locals.vm_security_group_ids).
  security_group_ids = local.vm_security_group_ids[each.key]

  # Labels в YC: только короткие значения без пробелов (ограничение API).
  labels = {
    role       = each.value.role
    project    = var.project_name
    managed_by = "terraform"
  }

  # Дублируем ssh-keys в metadata — на некоторых образах YC это повышает
  # совместимость входа по ключу до завершения cloud-init.
  metadata = {
    ssh-keys = "${var.vm_user}:${var.ssh_public_key}"
  }
}
