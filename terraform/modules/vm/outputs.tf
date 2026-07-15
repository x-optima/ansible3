# terraform/modules/vm/outputs.tf
#
# Значения, возвращаемые модулем в root-модуль (outputs, inventory).

output "vm_id" {
  description = "ID виртуальной машины в Yandex Cloud."
  value       = yandex_compute_instance.vm.id
}

output "external_ip" {
  description = "Публичный IP (NAT) — для Ansible и SSH."
  value       = yandex_compute_instance.vm.network_interface[0].nat_ip_address
}

output "internal_ip" {
  description = "Приватный IP в подсети VPC."
  value       = yandex_compute_instance.vm.network_interface[0].ip_address
}

output "fqdn" {
  description = "FQDN instance в Yandex Cloud (если назначен)."
  value       = yandex_compute_instance.vm.fqdn
}
