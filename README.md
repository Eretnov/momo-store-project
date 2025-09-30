# Momo Store aka Пельменная №2

<img width="900" alt="image" src="https://user-images.githubusercontent.com/9394918/167876466-2c530828-d658-4efe-9064-825626cc6db5.png">

Этот проект предназначен для развертывания инфраструктуры в Yandex Cloud с использованием Terraform и публикации приложения посредством Helm-чарта.

## Репозиторий 

Код хранится в едином репозитории [momo-store](https://gitlab.praktikum-services.ru/std-040-31/momo-store)
1. backend - исходный код backend
2. frontend - исходный код frontend
3. kubernetes - манифесты kuberntetes и helm-чарт
4. terraform - конфигурация необходимой инфраструктуры в Yandex Cloud

- Развертывание приложения осуществляется с использованием Downstream pipeline
- При изменениях в соответствующих директориях, запускаются pipeline для backend, frontend и kubernetes/momo-chart
- backend и frontend проходят этапы сборки (Dockerfile), тестирования (SonarQube/SAST), релиза ([GitLab Container Registry](https://gitlab.praktikum-services.ru/std-040-31/momo-store/container_registry))
- momo-chart проходит этап релиза в [Nexus](https://nexus.praktikum-services.tech/#browse/browse:momo-store-helm-std-040-31)
- Этап деплоя осуществляется в manual режиме (при изменениях backend/frontend/momo-chart)

## Инфраструктура 

Для развертывания необходимой инфраструктуры в Yandex Cloud в проекте описаны 3 конфигурации Terraform, которые следует применить последовательно:

1. **terraform-bootstrap**:
- Создает bucket для хранения состояния terraform-cluster
- Наполняет статическими ресурсами, необходимымми для работы приложения
- Создает облачный сервисный аккаунт для работы с хранилещем S3

### Переменные

| Имя переменной  | Описание                           | Тип    | Обязательно | Значение по умолчанию     |
|:----------------|:-----------------------------------|:-------|:------------|:--------------------------|
| token           | token доступа к Yandex Cloud       | string | да          | -                         |
| cloud_id        | Идентификатор облака Yandex.Cloud  | string | да          | -                         |
| folder_id       | Идентификатор каталога Yandex.Cloud| string | да          | -                         |
| zone            | Зона размещения ресурсов           | string | нет         | ru-central1-a             |
| bucket_max_size | Размер бакета в байтах             | number | нет         | 1073741824                |
| bucket_storage_class | Тип хранилища                 | string | нет         | STANDARD                  |

### Описание выходных данных

| Имя переменной  | Описание                                                    |
|-----------------|-------------------------------------------------------------|
| `access_key`    | Идентификатор статического ключа сервисного аккаунта.       |
| `secret_key`    | Секретный ключ сервисного аккаунта.                         |
    
Переменные sensitive, для извлечения выполнить:
```sh
terraform output access_key
terraform output secret_key
```
Сохранить значения в файл backend.tfvars, необходимы для доступа к bucket бэкендом для хранения состояний.

2. **terraform-cluster**:
- Создает кластер Managed Service for Kubernetes
- Создает сетевую инфраструктуру (VPC и подсеть)
- Создает группу worker-нод с заданными параметрами
- Создает облачный сервисный аккаунт для работы с кластером
- Устанавливает компоненты для production-окружения (Ingress контроллер nginx/Cert-manager)
- Создает namespace и сервисный аккаунт kubernetes для GitLab CI/CD
- Создает namespace для публикации приложения
- Сохраняет состояние Terraform в S3

### Переменные

| Имя переменной        | Описание                            | Тип    | Обязательно | Значение по умолчанию   |
|:----------------------|:------------------------------------|:-------|:------------|:------------------------|
| token                 | token доступа к Yandex Cloud        | string | да          | -                       |
| cloud_id              | Идентификатор облака Yandex.Cloud   | string | да          | -                       |
| folder_id             | Идентификатор каталога Yandex.Cloud | string | да          | -                       |
| zone                  | Зона размещения ресурсов            | string | нет         | ru-central1-a           |
| cluster_name          | Имя k8s кластера                    | string | нет         | ae-cluster-k8s          |
| v4_cidr_blocks        | Список IPv4-адресов                 | string | нет         | 192.168.0.0/16          |
| platform_id           | Идентификатор платформы             | string | нет         | standard-v3             |
| node_memory           | RAM                                 | number | нет         | 8                       |
| node_cores            | CPU                                 | number | нет         | 4                       |
| node_core_fraction    | Уровень производительности CPU      | number | нет         | 20                      |
| boot_disk_type        | Идентификатор типа диска            | string | нет         | network-hdd             |
| boot_disk_size        | Размер HDD                          | number | нет         | 64                      |
| nodes_count           | Количество worker нод               | number | нет         | 2                       |
| k8s_version           | Версия Kubernetes                   | string | нет         | 1.32                    |
| cert_manager_version  | Версия Cert-manager                 | string | нет         | v1.18.2                 |
| ingress_nginx_version | Версия Ingress nginx                | string | нет         | v4.2.5                  |

### Описание выходных данных

| Имя переменной         | Описание                                                  |
|------------------------|-----------------------------------------------------------|
| `kubeconfig`           | Конфигурационный файл для доступа к кластеру (без CLI).   |
| `kubeconfig_base64`    | Конфигурационный файл для доступа к кластеру (base64).    |
| `cert_manager_status`  | Статус деплоя Cert-manager в кластер.                     |
| `ingress_nginx_status` | Статус деплоя Ingress Nginx в кластер.                    |
| `load_balancer_ip`     | Внешний IP адрес Load Balancer.                           |

Переменные kubeconfig - sensitive, для извлечения выполнить:
```sh
terraform output kubeconfig
terraform output kubeconfig_base64
```

kubeconfig - конфигурация для локального доступа к кластеру
kubeconfig_base64 - конфигурация для доступа к кластеру из GitLab CI 
load_balancer_ip следует использовать для конфигурации terraform-dns (переменная public_ip)

3. **terraform-dns**:
- Создает публичную DNS зону
- Создает A-записи в созданной зоне для доступа к приложению

### Переменные

| Имя переменной  | Описание                           | Тип    | Обязательно | Значение по умолчанию     |
|:----------------|:-----------------------------------|:-------|:------------|:--------------------------|
| token           | token доступа к Yandex Cloud       | string | да          | -                         |
| cloud_id        | Идентификатор облака Yandex.Cloud  | string | да          | -                         |
| folder_id       | Идентификатор каталога Yandex.Cloud| string | да          | -                         |
| public_ip       | Внешний IP адрес Load Balancer     | string | да          | -                         |
| dns_zone_name   | Имя зоны DNS                       | string | нет         | ae-public-dns             |
| domain_name     | Доменная зона                      | string | нет         | aeretnov.store.           |

## Требования

- Terraform >= 1.5.7
- Провайдер Yandex Cloud >= 0.87.0
- Провайдер Helm ~> 2.0

## Использование

1. **Инициализация:**
    ```sh
    terraform init
    ```
    Для terraform-cluster:
    ```sh
    terraform init -backend-config=backend.tfvars
    ```

2. **Планирование изменений:**
    ```sh
    terraform plan
    ```

3. **Применение конфигурации:**
    ```sh
    terraform apply
    ```

4. **Удаление инфраструктуры:**
    ```sh
    terraform destroy
    ```

## Установка приложения

Деплой осуществляется через GitLab CI.

Для локальной установки:

```sh
kubectl apply -f kubernetes/manifests/backend/secrets.yaml 
helm repo add nexus-helm https://nexus.praktikum-services.tech/repository/momo-store-helm-std-040-31/ \
--username <REPO_USER> \
--password <REPO_PASS>
helm repo update
helm upgrade --install momo-store nexus-helm/momo-store --atomic \
--dependency-update \
--set backend.image.tag=<BACKEND_VERSION> \
--set frontend.image.tag=<FRONTEND_VERSION> 
```

<big>Приложение доступно по адресу <https://momo.aeretnov.store/></big>

## Мониторинг

Grafana/Prometheus/Loki-stack включены зависимостями в Helm-чарт приложения.
Для доступа добавлены ingress ресурсы, в DNS зоне созданы А-записи:
- [Grafana](https://grafana.aeretnov.store/)
- [Prometheus](https://prometheus.aeretnov.store/targets)
