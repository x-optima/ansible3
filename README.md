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
11. [Если что-то пошло не так](#если-что-то-пошло-не-так)
12. [Чек-лист сдачи](#чек-лист-сдачи)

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

### Внимание

На проверку предоставляется **ссылка на этот README.md** в репозитории GitHub.  
Фиксирующий коммит помечается тегом **`08-ansible-03-yandex`**.

------

## Архитектура

Разворачиваются три виртуальные машины в одной подсети Yandex Cloud. Vector собирает логи из файла и передаёт их в ClickHouse. LightHouse — веб-интерфейс для работы с ClickHouse через браузер.

```text
┌─────────────┐     HTTP :8123      ┌──────────────┐
│   vector    │ ──────────────────► │  clickhouse  │
│  (агент)    │                     │    (СУБД)    │
└─────────────┘                     └──────────────┘
                                            ▲
                                            │ HTTP :8123
                                    ┌───────┴──────┐
                                    │  lighthouse  │
                                    │ Nginx + GUI  │
                                    └──────────────┘
         ▲                                    ▲
         │ SSH :22                            │ HTTP :80
         └────────────── Ansible ─────────────┘
```

| Компонент | Порты | Назначение |
|-----------|-------|------------|
| ClickHouse | 22, 8123, 9000 | Хранение данных, HTTP-интерфейс |
| Vector | 22, 8686 | Сбор и передача логов |
| LightHouse | 22, 80, 443 | Веб-сервер и статика интерфейса |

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
│   └── templates/            # шаблоны конфигурации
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
# заполнить cloud_id, folder_id, ssh_public_key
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
# только инфраструктура:
SKIP_ANSIBLE=1 ./deploy.sh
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

![Задание 1. Скриншот 1](screenshots/scr1_1.png)  
![Задание 1. Скриншот 2](screenshots/scr1_2.png)  
![Задание 1. Скриншот 3](screenshots/scr1_3.png)  

------

## Задание 2. Playbook ClickHouse и Vector

Настроить сбор и хранение логов: ClickHouse на одном хосте, Vector на другом.

## Ответ

1) Создаём файл ***ansible/site.yml*** со сценариями ***Install ClickHouse*** и ***Install Vector***.  
2) Выносим переменные в ***ansible/group_vars/***: ***all.yml***, ***clickhouse.yml***, ***vector.yml***.  
3) На хосте ***clickhouse***: подключаем репозиторий ClickHouse, устанавливаем пакеты модулем ***apt***, применяем шаблоны ***clickhouse-listen.xml.j2*** и ***clickhouse-user.xml.j2***, создаём базу данных ***logs*** и таблицу ***vector_logs***.  
4) На хосте ***vector***: загружаем пакет модулем ***get_url***, устанавливаем модулем ***apt***, размещаем конфигурацию из шаблона ***vector.toml.j2***, запускаем службу systemd.  
5) Vector передаёт логи в ClickHouse по адресу из переменной ***clickhouse_endpoint***.

Файлы Ansible.

[site.yml](ansible/site.yml)  
[group_vars/all.yml](ansible/group_vars/all.yml)  
[group_vars/clickhouse.yml](ansible/group_vars/clickhouse.yml)  
[group_vars/vector.yml](ansible/group_vars/vector.yml)  
[templates/clickhouse-listen.xml.j2](ansible/templates/clickhouse-listen.xml.j2)  
[templates/clickhouse-user.xml.j2](ansible/templates/clickhouse-user.xml.j2)  
[templates/vector.toml.j2](ansible/templates/vector.toml.j2)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr2_1 | Выполнение сценариев ClickHouse и Vector, PLAY RECAP |
| scr2_2 | Проверка службы ClickHouse / Vector по SSH |

![Задание 2. Скриншот 1](screenshots/scr2_1.png)  
![Задание 2. Скриншот 2](screenshots/scr2_2.png)  

------

## Задание 3. Сценарий LightHouse (Nginx и статика)

Дописать playbook: установить и настроить LightHouse на отдельном хосте.

## Ответ

1) Добавляем сценарий ***Install Nginx*** — устанавливаем веб-сервер модулем ***apt*** (тег ***nginx***).  
2) Добавляем сценарий ***Install LightHouse*** (тег ***lighthouse***):  
   - загружаем архив статики с GitHub модулем ***get_url***;  
   - распаковываем в каталог ***/var/www/html/*** модулем ***unarchive***;  
   - настраиваем Nginx по шаблону ***nginx-lighthouse.conf.j2*** модулем ***template***;  
   - включаем сайт и запускаем службу ***nginx***.  
3) Переменные задаём в ***ansible/group_vars/lighthouse.yml***: адрес архива и каталог статики ***lighthouse-master***.

Файлы.

[group_vars/lighthouse.yml](ansible/group_vars/lighthouse.yml)  
[templates/nginx-lighthouse.conf.j2](ansible/templates/nginx-lighthouse.conf.j2)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr3_1 | Установка Nginx и распаковка статики LightHouse |
| scr3_2 | LightHouse в браузере по внешнему IP |
| scr3_3 | Конфигурация Nginx (`sites-enabled/lighthouse`) |

![Задание 3. Скриншот 1](screenshots/scr3_1.png)  
![Задание 3. Скриншот 2](screenshots/scr3_2.png)  
![Задание 3. Скриншот 3](screenshots/scr3_3.png)  

------

## Задание 4. Файл инвентаризации prod.yml

Подготовить inventory-файл для продуктивного окружения.

## Ответ

1) Файл ***ansible/prod.yml*** формируется Terraform из шаблона ***terraform/templates/prod.yml.tftpl***.  
2) Группы хостов: ***clickhouse***, ***vector***, ***lighthouse*** — по одной виртуальной машине в каждой.  
3) IP-адреса подставляются автоматически после `terraform apply`.

Файлы.

[prod.yml.tftpl](terraform/templates/prod.yml.tftpl)  
[prod.yml](ansible/prod.yml)  

Скриншоты.

| № | Содержание |
|---|------------|
| scr4_1 | Содержимое файла `ansible/prod.yml` с IP-адресами |

![Задание 4. Скриншот 1](screenshots/scr4_1.png)  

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
ansible-playbook -i prod.yml site.yml --check --diff
```

3) Первое применение конфигурации:

```bash
ansible-playbook -i prod.yml site.yml --diff
```

4) Повторный запуск — в отчёте ***changed=0*** (идемпотентность):

```bash
ansible-playbook -i prod.yml site.yml --diff
```

5) Проверяем доступность сервисов:

```bash
curl http://<lighthouse-ip>/
curl http://<clickhouse-ip>:8123/
```

Скриншоты.

| № | Содержание |
|---|------------|
| scr5_1 | Результат `ansible-lint site.yml` |
| scr5_2 | Пробный запуск `--check --diff` |
| scr5_3 | Первый прогон `--diff` (есть changed) |
| scr5_4 | Повторный прогон `--diff` (changed=0) |
| scr5_5 | Ответ `curl` / LightHouse в браузере |

![Задание 5. Скриншот 1](screenshots/scr5_1.png)  
![Задание 5. Скриншот 2](screenshots/scr5_2.png)  
![Задание 5. Скриншот 3](screenshots/scr5_3.png)  
![Задание 5. Скриншот 4](screenshots/scr5_4.png)  
![Задание 5. Скриншот 5](screenshots/scr5_5.png)  

------

## Описание playbook

Файл ***ansible/site.yml*** устанавливает и настраивает **ClickHouse**, **Vector** и **LightHouse**:

| Сценарий | Группа хостов | Назначение |
|----------|---------------|------------|
| Install ClickHouse | clickhouse | СУБД, база logs, таблица vector_logs |
| Install Vector | vector | Сбор логов и передача в ClickHouse |
| Install Nginx | lighthouse | Веб-сервер |
| Install LightHouse | lighthouse | Статические файлы VKCOM/lighthouse |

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

### LightHouse — `ansible/group_vars/lighthouse.yml`

| Переменная | Описание |
|------------|----------|
| `lighthouse_archive_url` | Адрес архива на GitHub |
| `lighthouse_web_root` | `/var/www/html/lighthouse-master` |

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

## Если что-то пошло не так

| Симптом | Решение |
|---------|---------|
| `AlreadyExists` при создании ВМ | В облаке остались старые машины — удалить через консоль YC или импортировать в state: `terraform import 'module.vm["clickhouse"].yandex_compute_instance.vm' <id>` |
| SSH не отвечает после apply | Подождать 2–3 минуты (cloud-init), проверить ключ и группу безопасности (порт 22) |
| Ошибка GPG при установке ClickHouse | Убедиться, что task использует модуль `command`, а не `shell` с `pipefail` |
| `prod.yml` не найден | Выполнить `terraform apply` или `./deploy.sh` без `SKIP_TF` |
| LightHouse не открывается | Проверить Nginx: `sudo nginx -t`, каталог `/var/www/html/lighthouse-master` |
| Повторный `--diff` показывает changed | Проверить задачи без фиксированного состояния (команды без `changed_when`) |

Проверка ресурсов в облаке:

```bash
yc compute instance list --folder-id <folder_id>
cd terraform && terraform output
```

------

## Секреты и Git

В репозиторий **не** включаются:

- `terraform/terraform.tfvars`
- `ansible/prod.yml`
- `*.tfstate`

В Git остаётся шаблон `terraform/terraform.tfvars.example`.

------

## Чек-лист сдачи

- [ ] Три виртуальные машины созданы в Yandex Cloud
- [ ] Playbook `ansible/site.yml` содержит сценарии ClickHouse, Vector, LightHouse
- [ ] Файл `ansible/prod.yml` формируется Terraform
- [ ] `ansible-lint site.yml` выполнен без ошибок
- [ ] Пробный запуск `--check` прошёл успешно
- [ ] Первый и повторный `--diff` выполнены, идемпотентность подтверждена
- [ ] Скриншоты добавлены в каталог `screenshots/`
- [ ] README.md описывает playbook, параметры и теги
- [ ] Коммит помечен тегом `08-ansible-03-yandex`

------

## Тег Git

`08-ansible-03-yandex`

------

## Ссылки

**Yandex Cloud:** [Compute](https://yandex.cloud/ru/docs/compute/) · [VPC](https://yandex.cloud/ru/docs/vpc/)

**Ansible:** [Документация](https://docs.ansible.com/) · [ansible-lint](https://ansible-lint.readthedocs.io/)

**Компоненты:** [ClickHouse](https://clickhouse.com/docs) · [Vector](https://vector.dev/docs/) · [LightHouse](https://github.com/VKCOM/lighthouse)
