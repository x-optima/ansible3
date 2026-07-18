# Три виртуальные машины через общий модуль

module "vm" {
  source   = "./modules/vm"
  for_each = local.vms

  vm_name = "${var.project_name}-${each.key}"

  vm_user        = var.vm_user
  ssh_public_key = var.ssh_public_key
  zone           = var.default_zone
  image_family   = var.vm_image_family
  subnet_id      = yandex_vpc_subnet.app.id

  nat = true

  cores         = var.vm_cores
  memory        = var.vm_memory
  core_fraction = var.vm_core_fraction
  disk_size     = var.vm_disk_size

  security_group_ids = local.vm_security_group_ids[each.key]

  labels = {
    role       = each.value.role
    project    = var.project_name
    managed_by = "terraform"
  }

  metadata = {
    ssh-keys = "${var.vm_user}:${var.ssh_public_key}"
  }
}
