# terraform/locals.tf
#
# Локальные вычисляемые значения, используемые в нескольких .tf-файлах.
# Здесь собраны CIDR подсети и описание трёх ролевых ВМ для домашнего задания Ansible.

locals {
  # Адресное пространство подсети приложений.
  # Все три хоста (ClickHouse, Vector, Lighthouse) размещаются в одной подсети —
  # этого достаточно для учебного проекта и упрощает маршрутизацию.
  app_subnet_cidr = "10.30.1.0/24"

  # Описание виртуальных машин для задания «Использование Ansible».
  # Ключ map — короткое имя роли; используется в именах ресурсов и Ansible-группах.
  vms = {
    clickhouse = {
      # Человекочитаемое имя ВМ в консоли Yandex Cloud.
      description = "Хост для ClickHouse — column-oriented СУБД для аналитики."
      # Метка role попадает в labels ВМ и в Ansible inventory (группа clickhouse).
      role = "clickhouse"
    }

    vector = {
      description = "Хост для Vector — агент сбора и маршрутизации логов/метрик."
      role        = "vector"
    }

    lighthouse = {
      # Статика скачивается из https://github.com/VKCOM/lighthouse (Ansible: get_url / git archive).
      description = "Хост для LightHouse — GUI для ClickHouse (Nginx + статика из VKCOM/lighthouse)."
      role        = "lighthouse"
    }
  }

  # Соответствие роли ВМ и security group.
  # Вынесено в locals, чтобы не дублировать тернарные операторы в vm.tf.
  vm_security_group_ids = {
    clickhouse = [yandex_vpc_security_group.clickhouse.id]
    vector     = [yandex_vpc_security_group.vector.id]
    lighthouse = [yandex_vpc_security_group.lighthouse.id]
  }
}
