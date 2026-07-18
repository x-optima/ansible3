# Выходные данные модуля

output "vm_id" {
  description = "ID виртуальной машины."
  value       = yandex_compute_instance.vm.id
}

output "external_ip" {
  description = "Публичный IP."
  value       = yandex_compute_instance.vm.network_interface[0].nat_ip_address
}

output "internal_ip" {
  description = "Внутренний IP."
  value       = yandex_compute_instance.vm.network_interface[0].ip_address
}

output "fqdn" {
  description = "FQDN машины."
  value       = yandex_compute_instance.vm.fqdn
}
