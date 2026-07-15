# terraform/security.tf
#
# Security Groups — правила межсетевого экрана на уровне Yandex Cloud.
# Для каждой роли своя SG с минимально необходимыми входящими портами.
# Исходящий трафик разрешён полностью (установка пакетов, apt, curl, get_url в Ansible).

# --- ClickHouse ---
# Порты: 22 (SSH), 8123 (HTTP-интерфейс), 9000 (native TCP протокол ClickHouse).
resource "yandex_vpc_security_group" "clickhouse" {
  name        = "${var.project_name}-clickhouse-sg"
  description = "SSH и порты ClickHouse для хоста clickhouse."
  network_id  = yandex_vpc_network.main.id
  folder_id   = var.folder_id

  ingress {
    description    = "SSH — доступ Ansible и администрирование"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  ingress {
    description    = "ClickHouse HTTP API"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 8123
  }

  ingress {
    description    = "ClickHouse native protocol"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 9000
  }

  egress {
    description    = "Исходящий трафик (пакеты, репозитории, обновления)"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

# --- Vector ---
# Для агента Vector достаточно SSH; данные обычно уходят наружу (egress).
resource "yandex_vpc_security_group" "vector" {
  name        = "${var.project_name}-vector-sg"
  description = "SSH для хоста vector."
  network_id  = yandex_vpc_network.main.id
  folder_id   = var.folder_id

  ingress {
    description    = "SSH — доступ Ansible и администрирование"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  # Опционально: API Vector для отладки (можно закрыть в production).
  ingress {
    description    = "Vector API (отладка)"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 8686
  }

  egress {
    description    = "Исходящий трафик"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}

# --- Lighthouse ---
# Nginx отдаёт статику Lighthouse на портах 80/443.
resource "yandex_vpc_security_group" "lighthouse" {
  name        = "${var.project_name}-lighthouse-sg"
  description = "SSH и HTTP/HTTPS для хоста lighthouse."
  network_id  = yandex_vpc_network.main.id
  folder_id   = var.folder_id

  ingress {
    description    = "SSH — доступ Ansible и администрирование"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  ingress {
    description    = "HTTP — веб-сервер со статикой Lighthouse"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }

  ingress {
    description    = "HTTPS — на случай TLS или reverse proxy"
    protocol       = "TCP"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 443
  }

  egress {
    description    = "Исходящий трафик (apt, get_url для статики Lighthouse)"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }
}
