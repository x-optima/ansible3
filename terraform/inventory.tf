# terraform/inventory.tf
#
# Автоматическая генерация Ansible inventory prod.yml после terraform apply.
# Файл создаётся на основе шаблона templates/prod.yml.tftpl и IP-адресов ВМ.
# Так не нужно вручную копировать IP из консоли Yandex Cloud.

resource "local_file" "ansible_inventory" {
  # Провайдер local встроен в Terraform; отдельный блок required_providers не обязателен
  # для базового использования local_file в современных версиях Terraform.

  filename = "${path.module}/${var.ansible_inventory_path}"

  content = templatefile("${path.module}/templates/prod.yml.tftpl", {
    ansible_user                 = var.vm_user
    ansible_ssh_private_key_file = var.ansible_ssh_private_key_file
    clickhouse_host              = module.vm["clickhouse"].external_ip
    vector_host                  = module.vm["vector"].external_ip
    lighthouse_host              = module.vm["lighthouse"].external_ip
    project_name                 = var.project_name
  })

  # Пересоздавать inventory при изменении IP или переменных подключения.
  lifecycle {
    create_before_destroy = true
  }
}
