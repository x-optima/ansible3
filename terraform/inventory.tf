# Запись списка хостов Ansible в ansible/prod.yml

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/${var.ansible_inventory_path}"

  content = templatefile("${path.module}/templates/prod.yml.tftpl", {
    ansible_user                 = var.vm_user
    ansible_ssh_private_key_file = var.ansible_ssh_private_key_file
    clickhouse_host              = module.vm["clickhouse"].external_ip
    vector_host                  = module.vm["vector"].external_ip
    lighthouse_host              = module.vm["lighthouse"].external_ip
    project_name                 = var.project_name
  })

  lifecycle {
    create_before_destroy = true
  }
}
