# Локальные переменные: подсеть и описание трёх виртуальных машин

locals {
  app_subnet_cidr = "10.30.1.0/24"

  vms = {
    clickhouse = {
      description = "Хост ClickHouse"
      role        = "clickhouse"
    }

    vector = {
      description = "Хост Vector"
      role        = "vector"
    }

    lighthouse = {
      description = "Хост LightHouse (Nginx + статика)"
      role        = "lighthouse"
    }
  }

  # Какая группа правил доступа назначается каждой машине
  vm_security_group_ids = {
    clickhouse = [yandex_vpc_security_group.clickhouse.id]
    vector     = [yandex_vpc_security_group.vector.id]
    lighthouse = [yandex_vpc_security_group.lighthouse.id]
  }
}
