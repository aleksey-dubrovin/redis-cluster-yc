# Redis Cluster в Yandex Cloud (Terraform)

Данный проект разворачивает **Redis Cluster** из 6 узлов (3 мастера + 3 реплики) на трёх виртуальных машинах в Yandex Cloud.  
Топология соответствует заданию:

| ВМ | Роль 1            | Роль 2                |
|----|-------------------|-----------------------|
| ВМ1 | мастер шарда 1    | реплика шарда 2       |
| ВМ2 | мастер шарда 2    | реплика шарда 3       |
| ВМ3 | мастер шарда 3    | реплика шарда 1       |

- ВМ находятся в **замкнутой сети** (без публичных IP), доступ только через серийную консоль Yandex Cloud (`yc compute connect-to-serial-port`).
- NAT Gateway обеспечивает выход в интернет для установки пакетов.
- Cloud-init автоматически устанавливает и настраивает два экземпляра Redis (порты 6379 и 6380) на каждой ВМ.
- Создание кластера выполняется **одной ручной командой** после успешного развёртывания.

## 🧰 Требования

- [Terraform](https://www.terraform.io/downloads) ≥ 1.0
- [Yandex Cloud CLI](https://cloud.yandex.ru/docs/cli/quickstart)
- Учётная запись в Yandex Cloud с оплаченным аккаунтом
- SSH-ключ (публичный и приватный)

## 📁 Структура проекта

```
redis-cluster-yc/
├── main.tf                 # основная конфигурация (сеть, ВМ, security groups)
├── variables.tf            # входные переменные
├── outputs.tf              # выходные данные (IP, инструкции)
├── scripts/
│   └── user-data.yaml      # cloud-init сценарий (установка Redis)
├── create-cluster.sh       # скрипт для ручного создания кластера
├── terraform.tfvars.example # пример файла с переменными
├── .gitignore
└── README.md
```

## 🔧 Настройка переменных

Скопируйте `terraform.tfvars.example` в `terraform.tfvars` и заполните своими данными:

```hcl
yc_token       = "ваш_токен"
yc_cloud_id    = "ваш_cloud_id"
yc_folder_id   = "ваш_folder_id"
yc_zone        = "ru-central1-d"
instance_count = 3
ssh_public_key = "/home/user/.ssh/id_rsa.pub"
vm_username    = "redis"
user_password_hash = "$6$..."   # хеш пароля
```

> **Генерация хеша пароля:**
> ```bash
> python3 -c 'import crypt; print(crypt.crypt("ваш_пароль", crypt.mksalt(crypt.METHOD_SHA512)))'
> ```

## 🚀 Развёртывание

1. **Инициализация Terraform**
   ```bash
   terraform init
   ```

2. **Просмотр плана изменений**
   ```bash
   terraform plan
   ```

3. **Применение конфигурации**
   ```bash
   terraform apply -auto-approve
   ```

   Процесс займёт около 2–3 минут. После завершения будут выведены внутренние IP-адреса ВМ и инструкция по созданию кластера.

4. **Создание Redis Cluster**

   - Получите IP-адреса ВМ:
     ```bash
     terraform output vm_private_ips
     ```
   - Подключитесь к любой ВМ (например, `redis-vm-1`):
     ```bash
     yc compute ssh --name redis-vm-1 --user admin
     ```
   - Внутри ВМ выполните (заменив IP на реальные):
     ```bash
     VM1_IP="192.168.10.10"
     VM2_IP="192.168.10.11"
     VM3_IP="192.168.10.12"
     echo "yes" | redis-cli --cluster create \
       $VM1_IP:6379 $VM2_IP:6379 $VM3_IP:6379 \
       $VM2_IP:6380 $VM3_IP:6380 $VM1_IP:6380 \
       --cluster-replicas 1
     ```

5. **Проверка кластера**
   ```bash
   redis-cli -c -h 127.0.0.1 -p 6379 CLUSTER NODES
   redis-cli -c -h 127.0.0.1 -p 6379 CLUSTER INFO
   ```

## 🧪 Тестирование

- **Проверка шардирования**:
  ```bash
  redis-cli -c -h 127.0.0.1 -p 6379 set foo bar
  redis-cli -c -h 127.0.0.1 -p 6379 get foo
  ```

- **Симуляция отказа мастера** (на ВМ2):
  ```bash
  sudo systemctl stop redis@6379
  # Через ~15 секунд реплика на ВМ3:6380 станет мастером
  redis-cli -c -h 127.0.0.1 -p 6379 CLUSTER NODES
  ```

- **Запуск встроенного бенчмарка**:
  ```bash
  redis-benchmark -c -h 127.0.0.1 -p 6379 -n 10000 -t set,get -q
  ```

## 🧹 Удаление инфраструктуры

```bash
terraform destroy -auto-approve
```

## 📌 Примечания

- ВМ создаются **прерываемыми** (`preemptible = true`), что удешевляет развёртывание, но они могут быть остановлены Yandex Cloud в любой момент (максимум 24 часа). Для продакшена рекомендуется выставить `false`.
- Security groups разрешают трафик только внутри подсети `192.168.10.0/24`.
- Cloud-init не создаёт кластер автоматически – это оставлено для ручного выполнения, чтобы избежать проблем с определением динамических IP.
- Скрипт `create-cluster.sh` в корне проекта – удобная обёртка для ручного создания (запускать на ВМ, передав три IP).

## 📄 Лицензия

MIT
