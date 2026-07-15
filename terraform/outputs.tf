# terraform/outputs.tf
#
# Выходные значения после terraform apply.
# IP-адреса используются для SSH, проверки сервисов и Ansible inventory.

output "network_id" {
  description = "ID VPC-сети проекта."
  value       = yandex_vpc_network.main.id
}

output "subnet_id" {
  description = "ID подсети, в которой размещены все ВМ."
  value       = yandex_vpc_subnet.app.id
}

output "clickhouse_external_ip" {
  description = "Публичный IP хоста ClickHouse (SSH, порты 8123/9000)."
  value       = module.vm["clickhouse"].external_ip
}

output "vector_external_ip" {
  description = "Публичный IP хоста Vector (SSH)."
  value       = module.vm["vector"].external_ip
}

output "lighthouse_external_ip" {
  description = "Публичный IP хоста Lighthouse (SSH, HTTP 80)."
  value       = module.vm["lighthouse"].external_ip
}

output "clickhouse_internal_ip" {
  description = "Приватный IP ClickHouse внутри VPC."
  value       = module.vm["clickhouse"].internal_ip
}

output "vector_internal_ip" {
  description = "Приватный IP Vector внутри VPC."
  value       = module.vm["vector"].internal_ip
}

output "lighthouse_internal_ip" {
  description = "Приватный IP Lighthouse внутри VPC."
  value       = module.vm["lighthouse"].internal_ip
}

output "ansible_inventory_file" {
  description = "Путь к сгенерированному Ansible inventory (prod.yml)."
  value       = abspath("${path.module}/${var.ansible_inventory_path}")
}

output "ssh_connection_hints" {
  description = "Примеры SSH-подключения к каждой ВМ после apply."
  value = {
    clickhouse = "ssh ${var.vm_user}@${module.vm["clickhouse"].external_ip}"
    vector     = "ssh ${var.vm_user}@${module.vm["vector"].external_ip}"
    lighthouse = "ssh ${var.vm_user}@${module.vm["lighthouse"].external_ip}"
  }
}

output "lighthouse_url" {
  description = "URL статики Lighthouse после настройки Nginx через Ansible."
  value       = "http://${module.vm["lighthouse"].external_ip}/"
}
