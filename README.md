# Домашнее задание к занятию 3 «Использование Ansible»

**Репозиторий LightHouse:** [VKCOM/lighthouse](https://github.com/VKCOM/lighthouse)

---

## Содержание

1. [Цели задания](#цели-задания)
2. [Архитектура](#архитектура)
3. [Структура репозитория](#структура-репозитория)
4. [Задание 1. Инфраструктура](#задание-1-инфраструктура-в-yandex-cloud)
5. [Задание 2. ClickHouse и Vector](#задание-2-playbook-clickhouse-и-vector)
6. [Задание 3. LightHouse](#задание-3-сценарий-lighthouse-nginx-и-статика)
7. [Задание 4. prod.yml](#задание-4-файл-инвентаризации-prodyml)
8. [Задание 5. Проверка](#задание-5-проверка-playbook)
9. [Описание playbook](#описание-playbook)
10. [Параметры и теги](#параметры-playbook)
11. [Чек-лист сдачи](#чек-лист-сдачи)

---

### Цели задания

1. Развернуть в Yandex Cloud три виртуальные машины: ClickHouse, Vector, LightHouse.
2. Подготовить Ansible playbook для установки и настройки сервисов.
3. Добавить сценарий установки LightHouse (Nginx и статические файлы).
4. Проверить playbook: `ansible-lint`, флаг `--check`, флаг `--diff`, идемпотентность.

------

### Чек-лист готовности

1. Зарегистрирован аккаунт в Yandex Cloud, установлен Yandex CLI (`yc`).
2. Создан сервисный аккаунт и JSON-ключ (`~/.authorized_key.json`).
3. Установлены Terraform, Ansible, настроен SSH-ключ для доступа к виртуальным машинам.
4. Заполнен файл `terraform/terraform.tfvars` (в Git не коммитится).

------

## Архитектура

Разворачиваются три виртуальные машины в одной подсети Yandex Cloud. Vector собирает логи из файла и передаёт их в ClickHouse. LightHouse — веб-интерфейс для SQL-запросов; Nginx на хосте lighthouse раздаёт статику и проксирует `/clickhouse/` на ClickHouse (обход CORS в браузере).

```text
┌─────────────┐     HTTP :8123      ┌──────────────┐
│   vector    │ ──────────────────► │  clickhouse  │
│  (агент)    │                     │    (СУБД)    │
└─────────────┘                     └──────▲───────┘
                                           │ HTTP :8123 (прокси)
                                   ┌───────┴───────┐
                                   │  lighthouse   │
                                   │ Nginx + GUI   │
                                   │  :80 /clickhouse/
                                   └───────────────┘
         ▲                                   ▲
         │ SSH :22                           │ HTTP :80
         └────────────── Ansible ────────────┘
```

| Компонент | Порты | Назначение |
|-----------|-------|------------|
| ClickHouse | 22, 8123, 9000 | Хранение данных, HTTP-интерфейс |
| Vector | 22, 8686 | Сбор и передача логов |
| LightHouse | 22, 80, 443 | Nginx, статика LightHouse, прокси `/clickhouse/` |

Последовательность развёртывания:

```text
./deploy.sh
  → terraform init + apply
  → ожидание SSH на трёх хостах
  → ansible-playbook site.yml --diff
```

------

## Структура репозитория

```text
ansible3/
├── ansible/
│   ├── site.yml              # основной playbook
│   ├── prod.yml              # инвентаризация (формируется Terraform)
│   ├── ansible.cfg
│   ├── group_vars/           # переменные по группам хостов
│   └── templates/            # шаблоны: vector.toml, nginx-lighthouse.conf, clickhouse-*.xml
├── terraform/
│   ├── network.tf            # VPC, NAT, подсеть
│   ├── security.tf           # группы безопасности
│   ├── vm.tf                 # три виртуальные машины
│   ├── inventory.tf          # генерация prod.yml
│   └── modules/vm/           # модуль виртуальной машины
├── deploy.sh                 # развёртывание
├── destroy.sh                # удаление ресурсов
├── screenshots/              # скриншоты для отчёта
└── README.md
```

### Необходимое ПО

| Инструмент | Назначение |
|------------|------------|
| Terraform | Создание инфраструктуры в Yandex Cloud |
| Ansible | Установка и настройка сервисов |
| Yandex CLI (`yc`) | Проверка ресурсов в облаке |
| pipx + ansible-lint | Проверка синтаксиса playbook |

Перед первым запуском копируем шаблон переменных:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# заполнить cloud_id, folder_id, ssh_public_key, service_account_key_file
```

### Быстрый запуск

```bash
cd ~/netology/ansible3
./deploy.sh
```

После успешного прогона IP и URL LightHouse выводятся в конце скрипта. Посмотреть их снова:

```bash
cd terraform && terraform output
# clickhouse_external_ip, vector_external_ip, lighthouse_url
```

------

## Задание 1. Инфраструктура в Yandex Cloud

Подготовить три хоста: для ClickHouse, Vector и LightHouse.

## Ответ

1) Описываем инфраструктуру в каталоге ***terraform/***: виртуальная сеть, NAT-шлюз, подсеть, группы безопасности, три виртуальные машины с Ubuntu 22.04.  
2) Задаём переменные в ***terraform.tfvars***: ***cloud_id***, ***folder_id***, ***default_zone***, ***service_account_key_file***, ***ssh_public_key***, ***vm_user***.  
3) Создаём модуль ***modules/vm***: образ по ***image_family***, начальная настройка через cloud-init (пользователь, SSH-ключ, python3 для Ansible).  
4) Разворачиваем три виртуальные машины через ***module.vm***: ***clickhouse***, ***vector***, ***lighthouse*** — у каждой отдельная группа безопасности и публичный IP-адрес.  
5) Формируем файл инвентаризации ***ansible/prod.yml*** ресурсом ***local_file*** после выполнения `terraform apply`.  
6) Запускаем из корня проекта:

```bash
cd ~/netology/ansible3
./deploy.sh

# только инфраструктура (Terraform + ожидание SSH):
SKIP_ANSIBLE=1 ./deploy.sh

# только Ansible (ВМ уже созданы):
SKIP_TF=1 ./deploy.sh
```

Файлы Terraform.

[providers.tf](terraform/providers.tf)  
[network.tf](terraform/network.tf)  
[security.tf](terraform/security.tf)  
[vm.tf](terraform/vm.tf)  
[inventory.tf](terraform/inventory.tf)  
[variables.tf](terraform/variables.tf)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr1_1 | Успешный `terraform apply`, вывод outputs |
| scr1_2 | Три виртуальные машины в консоли Yandex Cloud |
| scr1_3 | Группы безопасности и сеть |
| scr3_2 | Список ВМ: `yc compute instance list` |

![Задание 1. Скриншот 1](screenshots/scr1_1.png)  
![Задание 1. Скриншот 2](screenshots/scr1_2.png)  
![Задание 1. Скриншот 3](screenshots/scr1_3.png)  
![Задание 1. Список ВМ](screenshots/scr3_2.png)  

------

## Задание 2. Playbook ClickHouse и Vector

Настроить сбор и хранение логов: ClickHouse на одном хосте, Vector на другом.

## Ответ

1) Создаём файл ***ansible/site.yml*** со сценариями ***Install ClickHouse*** и ***Install Vector***.  
2) Выносим переменные в ***ansible/group_vars/***: ***all.yml***, ***clickhouse.yml***, ***vector.yml***.  
3) На хосте ***clickhouse***: подключаем репозиторий ClickHouse, устанавливаем пакеты модулем ***apt***, применяем шаблоны ***clickhouse-listen.xml.j2*** и ***clickhouse-user.xml.j2***, создаём базу данных ***logs*** и таблицу ***vector_logs***.  
4) На хосте ***vector***: загружаем пакет модулем ***get_url***, устанавливаем модулем ***apt***, удаляем дефолтный ***vector.yaml*** из пакета, размещаем ***vector.toml.j2***, настраиваем systemd override (***vector.service.override.j2***) — Vector 0.34 запускается с `--config /etc/vector/vector.toml`.  
5) В ***vector.toml*** transform ***for_clickhouse*** оставляет только поля ***message*** и ***timestamp*** для таблицы ClickHouse.  
6) Vector передаёт логи в ClickHouse по адресу из переменной ***clickhouse_endpoint***.

Проверка ClickHouse и Vector по SSH:

```bash
# ClickHouse (команды ниже — на ВМ после ssh)
ssh yc-user@<clickhouse-ip>
sudo systemctl status clickhouse-server
curl http://localhost:8123/
clickhouse-client -q "SELECT * FROM logs.vector_logs LIMIT 10"

# Vector (команды ниже — на ВМ после ssh)
ssh yc-user@<vector-ip>
sudo systemctl status vector
cat /etc/vector/vector.toml
echo "test $(date)" | sudo tee -a /var/log/sample/access.log
```

Или одной строкой с локальной машины:

```bash
ssh yc-user@<clickhouse-ip> clickhouse-client -q "SELECT * FROM logs.vector_logs LIMIT 10"
```

Файлы Ansible.

[site.yml](ansible/site.yml)  
[group_vars/all.yml](ansible/group_vars/all.yml)  
[group_vars/clickhouse.yml](ansible/group_vars/clickhouse.yml)  
[group_vars/vector.yml](ansible/group_vars/vector.yml)  
[templates/clickhouse-listen.xml.j2](ansible/templates/clickhouse-listen.xml.j2)  
[templates/clickhouse-user.xml.j2](ansible/templates/clickhouse-user.xml.j2)  
[templates/vector.toml.j2](ansible/templates/vector.toml.j2)  
[templates/vector.service.override.j2](ansible/templates/vector.service.override.j2)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr2_1 | Установка ClickHouse: репозиторий, пакеты, `listen 0.0.0.0` |
| scr2_2 | Пользователь netology, база `logs`, таблица `vector_logs`; начало установки Vector |
| scr2_3 | Установка Vector, каталог `/var/log/sample` и файл логов |
| scr2_4 | Конфиг `vector.toml`, systemd override, запуск Vector; начало Nginx |
| scr2_5 | PLAY RECAP (`failed=0`), вывод `deploy.sh` с IP и URL LightHouse |
| scr2_6 | ClickHouse по SSH: служба, HTTP, строка в `logs.vector_logs` |
| scr2_7 | Vector: `systemctl status vector` — active, validate OK |
| scr2_8 | Vector: `vector.toml` с transform `for_clickhouse` |
| scr2_9 | Vector: `journalctl -u vector` — file source, Healthcheck passed |

![Задание 2. Скриншот 1](screenshots/scr2_1.png)  
![Задание 2. Скриншот 2](screenshots/scr2_2.png)  
![Задание 2. Скриншот 3](screenshots/scr2_3.png)  
![Задание 2. Скриншот 4](screenshots/scr2_4.png)  
![Задание 2. Скриншот 5](screenshots/scr2_5.png)  
![Задание 2. Скриншот 6](screenshots/scr2_6.png)  
![Задание 2. Скриншот 7](screenshots/scr2_7.png)  
![Задание 2. Скриншот 8](screenshots/scr2_8.png)  
![Задание 2. Скриншот 9](screenshots/scr2_9.png)  



------

## Задание 3. Сценарий LightHouse (Nginx и статика)

Дописать playbook: установить и настроить LightHouse на отдельном хосте.

## Ответ

1) Добавляем сценарий ***Install Nginx*** — устанавливаем веб-сервер модулем ***apt*** (тег ***nginx***).  
2) Добавляем сценарий ***Install LightHouse*** (тег ***lighthouse***):  
   - загружаем архив статики с GitHub модулем ***get_url***;  
   - распаковываем в каталог ***/var/www/html/*** модулем ***unarchive***;  
   - настраиваем Nginx по шаблону ***nginx-lighthouse.conf.j2*** (статика + прокси ***`/clickhouse/`*** на ClickHouse);  
   - включаем сайт и запускаем службу ***nginx***.  
3) Переменные в ***ansible/group_vars/lighthouse.yml***: архив, каталог ***lighthouse-master***, адрес ClickHouse для прокси ***clickhouse_proxy_url***.  
4) Проверка Nginx на хосте lighthouse: `sudo nginx -t`, `curl http://localhost/`.  
5) В браузере открываем LightHouse: `terraform output lighthouse_url`. В поле **Host**:

```text
http://<lighthouse-ip>/clickhouse/
```

Логин ***netology***, пароль ***netology***. Запрос:

```sql
SELECT * FROM logs.vector_logs LIMIT 10
```

Файлы.

[group_vars/lighthouse.yml](ansible/group_vars/lighthouse.yml)  
[templates/nginx-lighthouse.conf.j2](ansible/templates/nginx-lighthouse.conf.j2)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr2_4 | Прогон playbook: Vector, systemd override, Nginx |
| scr2_5 | PLAY RECAP и IP хостов в выводе `deploy.sh` |
| scr3_3 | `curl http://<lighthouse-ip>/` — страница LightHouse |
| scr3_4 | `sudo nginx -t` на хосте lighthouse |
| scr3_5 | LightHouse: `SELECT * FROM logs.vector_logs LIMIT 10`, Result rows: 1, Host `/clickhouse/` |

![Задание 3. Прогон Ansible](screenshots/scr2_4.png)  
![Задание 3. PLAY RECAP](screenshots/scr2_5.png)  
![Задание 3. curl LightHouse](screenshots/scr3_3.png)  
![Задание 3. nginx -t](screenshots/scr3_4.png)  
![Задание 3. Запрос в LightHouse](screenshots/scr3_5.png)  

------

## Задание 4. Файл инвентаризации prod.yml

Подготовить inventory-файл для продуктивного окружения.

## Ответ

1) Файл ***ansible/prod.yml*** формируется Terraform из шаблона ***terraform/templates/prod.yml.tftpl***.  
2) Группы хостов: ***clickhouse***, ***vector***, ***lighthouse*** — по одной виртуальной машине в каждой.  
3) IP-адреса подставляются автоматически после `terraform apply`.  
4) Посмотреть содержимое: `cat ansible/prod.yml` или `terraform output`.

Файлы.

[prod.yml.tftpl](terraform/templates/prod.yml.tftpl)  
[prod.yml](ansible/prod.yml)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr2_5 | IP хостов и путь к `prod.yml` в выводе `deploy.sh` |
| scr3_2 | Три ВМ с внешними IP: `yc compute instance list` |

![Задание 4. IP в выводе deploy](screenshots/scr2_5.png)  
![Задание 4. Список ВМ](screenshots/scr3_2.png)  

------

## Задание 5. Проверка playbook

Выполнить проверку синтаксиса, пробный запуск и контроль идемпотентности.

## Ответ

1) Проверяем синтаксис:

```bash
cd ~/netology/ansible3/ansible
export ANSIBLE_CONFIG=ansible.cfg
pipx run --spec ansible-lint ansible-lint site.yml
```

2) Пробный запуск без внесения изменений:

```bash
cd ~/netology/ansible3/ansible
export ANSIBLE_CONFIG=ansible.cfg
ansible-playbook -i prod.yml site.yml --check --diff
```

3) Первое применение конфигурации:

```bash
export ANSIBLE_CONFIG=ansible.cfg
ansible-playbook -i prod.yml site.yml --diff
```

4) Повторный запуск — для **Vector** ожидается `changed=0`; у ClickHouse и LightHouse могут оставаться `changed` из‑за `CREATE DATABASE` и скачивания архива:

```bash
ansible-playbook -i prod.yml site.yml --diff
```

Пример PLAY RECAP после повторного прогона:

```text
clickhouse-01  : ok=11  changed=2  failed=0
lighthouse-01  : ok=11  changed=2  failed=0  skipped=1
vector-01      : ok=10  changed=0  failed=0
```

5) Проверяем доступность сервисов:

```bash
cd ~/netology/ansible3/terraform && terraform output lighthouse_url
curl http://158.160.42.48/
curl http://158.160.42.48/clickhouse/
curl 'http://158.160.51.6:8123/?user=netology&password=netology' \
  --data 'SELECT count() FROM logs.vector_logs'
```

Скриншоты.

| № | Содержание |
|---|------------|
| scr5_1 | `ansible-lint site.yml` — Passed, 0 failure(s) |
| scr5_2 | `ansible-playbook --check --diff` — ClickHouse: ok, CREATE skipped |
| scr5_3 | `ansible-playbook --check --diff` — PLAY RECAP, vector `changed=0` |
| scr5_4 | Первый `--diff` — ClickHouse: CREATE DATABASE/TABLE changed |
| scr5_5 | Первый `--diff` — PLAY RECAP: vector `changed=0`, failed=0 |
| scr5_6 | Повторный `--diff` — ClickHouse: CREATE DATABASE changed |
| scr5_7 | Повторный `--diff` — PLAY RECAP: vector `changed=0`, failed=0 |

![Задание 5. ansible-lint](screenshots/scr5_1.png)  
![Задание 5. --check --diff (ClickHouse)](screenshots/scr5_2.png)  
![Задание 5. --check --diff (PLAY RECAP)](screenshots/scr5_3.png)  
![Задание 5. Первый --diff (ClickHouse)](screenshots/scr5_4.png)  
![Задание 5. Первый --diff (PLAY RECAP)](screenshots/scr5_5.png)  
![Задание 5. Повторный --diff (ClickHouse)](screenshots/scr5_6.png)  
![Задание 5. Повторный --diff (PLAY RECAP)](screenshots/scr5_7.png)  


------

## Описание playbook

Файл ***ansible/site.yml*** устанавливает и настраивает **ClickHouse**, **Vector** и **LightHouse**:

| Сценарий | Группа хостов | Назначение |
|----------|---------------|------------|
| Install ClickHouse | clickhouse | СУБД, база logs, таблица vector_logs |
| Install Vector | vector | Сбор логов, systemd override, отправка в ClickHouse |
| Install Nginx | lighthouse | Веб-сервер |
| Install LightHouse | lighthouse | Статика VKCOM/lighthouse, Nginx, прокси `/clickhouse/` |

Полное развёртывание:

```bash
cd ~/netology/ansible3
./deploy.sh
```

Удаление ресурсов:

```bash
./destroy.sh        # с подтверждением
./destroy.sh -y     # без подтверждения
```

Переменные окружения для `deploy.sh`:

| Переменная | Значение по умолчанию | Назначение |
|------------|----------------------|------------|
| `SKIP_TF` | `0` | Пропустить Terraform |
| `SKIP_ANSIBLE` | `0` | Пропустить Ansible |
| `ANSIBLE_CHECK` | `0` | Пробный запуск с `--check` |
| `SSH_KEY` | `~/.ssh/id_ed25519` | Приватный ключ |
| `SSH_USER` | `yc-user` | Пользователь на ВМ |

------

## Параметры playbook

### Общие — `ansible/group_vars/all.yml`

| Переменная | Значение | Описание |
|------------|----------|----------|
| `clickhouse_user` | `netology` | Пользователь ClickHouse |
| `clickhouse_password` | `netology` | Пароль |
| `clickhouse_database` | `logs` | Имя базы данных |
| `clickhouse_table` | `vector_logs` | Таблица для логов Vector |
| `clickhouse_endpoint` | `http://<clickhouse-ip>:8123` | Адрес ClickHouse для Vector |

### ClickHouse — `ansible/group_vars/clickhouse.yml`

| Переменная | Описание |
|------------|----------|
| `clickhouse_packages` | Пакеты: client, server, common-static |
| `clickhouse_repo_key_url` | Адрес GPG-ключа репозитория |
| `clickhouse_repo_line` | Строка репозитория APT |

### Vector — `ansible/group_vars/vector.yml`

| Переменная | Значение | Описание |
|------------|----------|----------|
| `vector_version` | `0.34.1` | Версия Vector |
| `vector_config_path` | `/etc/vector/vector.toml` | Файл конфигурации |
| `vector_log_file` | `/var/log/sample/access.log` | Источник логов |

Шаблон ***vector.service.override.j2*** — override для systemd: `vector validate /etc/vector/vector.toml` и `vector --config /etc/vector/vector.toml`.

### LightHouse — `ansible/group_vars/lighthouse.yml`

| Переменная | Описание |
|------------|----------|
| `lighthouse_archive_url` | Адрес архива на GitHub |
| `lighthouse_web_root` | `/var/www/html/lighthouse-master` |
| `clickhouse_proxy_url` | Upstream для Nginx (`http://<clickhouse-ip>:8123`) |

Подключение LightHouse в браузере: Host = `http://<lighthouse-ip>/clickhouse/`.

------

## Теги

| Тег | Сценарий |
|-----|----------|
| `clickhouse` | Установка ClickHouse |
| `vector` | Установка Vector |
| `lighthouse` | Nginx и LightHouse |
| `nginx` | Только Nginx |

```bash
cd ~/netology/ansible3/ansible
export ANSIBLE_CONFIG=ansible.cfg
ansible-playbook -i prod.yml site.yml --tags lighthouse --diff
```

------

## Модули Ansible

Применяются модули ***get_url***, ***template***, ***apt***.  
В задании также указан модуль ***yum*** — на хостах Ubuntu используются ***apt*** и пакеты формата DEB.

------

## Секреты и Git

В репозиторий **не** включаются:

- `terraform/terraform.tfvars`
- `ansible/prod.yml`
- `*.tfstate`
- `LONGRID.md` (личные заметки, только локально)

В Git остаётся шаблон `terraform/terraform.tfvars.example`.

------

## Чек-лист сдачи

- [ ] Три виртуальные машины созданы в Yandex Cloud
- [ ] Playbook `ansible/site.yml` содержит сценарии ClickHouse, Vector, LightHouse
- [ ] Файл `ansible/prod.yml` формируется Terraform
- [ ] `ansible-lint site.yml` выполнен без ошибок (из каталога `ansible/`)
- [ ] Пробный запуск `--check --diff` прошёл успешно
- [ ] Первый и повторный `--diff` выполнены; для Vector — `changed=0`
- [ ] Скриншоты в `screenshots/`: scr1_1…scr1_3, scr2_1…scr2_9, scr3_2…scr3_5, scr5_1…scr5_7
- [ ] README.md описывает playbook, параметры и теги
- [ ] Коммит помечен тегом `08-ansible-03-yandex`

------

## Тег Git

`08-ansible-03-yandex`

------

## Ссылки

**Задание:** [READMEDZ.md](READMEDZ.md)

**Yandex Cloud:** [Compute](https://yandex.cloud/ru/docs/compute/) · [VPC](https://yandex.cloud/ru/docs/vpc/)

**Ansible:** [Документация](https://docs.ansible.com/) · [ansible-lint](https://ansible-lint.readthedocs.io/)

**Компоненты:** [ClickHouse](https://clickhouse.com/docs) · [Vector](https://vector.dev/docs/) · [LightHouse](https://github.com/VKCOM/lighthouse)
