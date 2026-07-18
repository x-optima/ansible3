# Сеть, шлюз в интернет и подсеть для виртуальных машин

resource "yandex_vpc_network" "main" {
  name        = "${var.project_name}-network"
  description = "VPC для ClickHouse, Vector, Lighthouse."
}

resource "yandex_vpc_gateway" "nat" {
  name = "${var.project_name}-nat"

  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "app" {
  name       = "${var.project_name}-app-rt"
  network_id = yandex_vpc_network.main.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}

resource "yandex_vpc_subnet" "app" {
  name           = "${var.project_name}-app-${var.default_zone}"
  description    = "Подсеть для ВМ ClickHouse, Vector и Lighthouse."
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [local.app_subnet_cidr]
  route_table_id = yandex_vpc_route_table.app.id
}
