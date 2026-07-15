# terraform/network.tf
#
# Сетевая инфраструктура проекта:
# - VPC (виртуальная частная сеть)
# - NAT Gateway (исходящий интернет для установки пакетов Ansible)
# - подсеть для трёх виртуальных машин

# Основная VPC-сеть проекта.
# Все ресурсы (подсеть, security groups, ВМ) привязаны к этой сети.
resource "yandex_vpc_network" "main" {
  name        = "${var.project_name}-network"
  description = "VPC для домашнего задания Ansible: ClickHouse, Vector, Lighthouse."
}

# NAT Gateway — шлюз для исходящего трафика в интернет.
# Нужен ВМ для apt/yum, скачивания статики Lighthouse и обновлений пакетов.
resource "yandex_vpc_gateway" "nat" {
  name = "${var.project_name}-nat"

  # shared_egress_gateway — managed NAT от Yandex Cloud без отдельной ВМ.
  shared_egress_gateway {}
}

# Таблица маршрутизации подсети приложений.
# Весь исходящий трафик (0.0.0.0/0) направляется через NAT Gateway.
resource "yandex_vpc_route_table" "app" {
  name       = "${var.project_name}-app-rt"
  network_id = yandex_vpc_network.main.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}

# Подсеть, в которой размещаются все три виртуальные машины.
resource "yandex_vpc_subnet" "app" {
  name           = "${var.project_name}-app-${var.default_zone}"
  description    = "Подсеть для ВМ ClickHouse, Vector и Lighthouse."
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [local.app_subnet_cidr]
  route_table_id = yandex_vpc_route_table.app.id
}
