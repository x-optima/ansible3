# IP-адреса и другие данные после terraform apply

output "network_id" {
  description = "ID сети."
  value       = yandex_vpc_network.main.id
}

output "subnet_id" {
  description = "ID подсети."
  value       = yandex_vpc_subnet.app.id
}

output "clickhouse_external_ip" {
  description = "Публичный IP ClickHouse."
  value       = module.vm["clickhouse"].external_ip
}

output "vector_external_ip" {
  description = "Публичный IP Vector."
  value       = module.vm["vector"].external_ip
}

output "lighthouse_external_ip" {
  description = "Публичный IP LightHouse."
  value       = module.vm["lighthouse"].external_ip
}

output "clickhouse_internal_ip" {
  description = "Внутренний IP ClickHouse."
  value       = module.vm["clickhouse"].internal_ip
}

output "vector_internal_ip" {
  description = "Внутренний IP Vector."
  value       = module.vm["vector"].internal_ip
}

output "lighthouse_internal_ip" {
  description = "Внутренний IP LightHouse."
  value       = module.vm["lighthouse"].internal_ip
}

output "ansible_inventory_file" {
  description = "Путь к prod.yml."
  value       = abspath("${path.module}/${var.ansible_inventory_path}")
}

output "ssh_connection_hints" {
  description = "Примеры команды ssh."
  value = {
    clickhouse = "ssh ${var.vm_user}@${module.vm["clickhouse"].external_ip}"
    vector     = "ssh ${var.vm_user}@${module.vm["vector"].external_ip}"
    lighthouse = "ssh ${var.vm_user}@${module.vm["lighthouse"].external_ip}"
  }
}

output "lighthouse_url" {
  description = "Адрес LightHouse в браузере."
  value       = "http://${module.vm["lighthouse"].external_ip}/"
}
