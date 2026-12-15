# IaC-курсова: автоматичне розгортання сервісу «Бібліотека»

Курсова робота з предмета «Бази даних»: впровадження принципу Infrastructure as Code
для автоматизованого розгортання сервісів.

Сервіс — REST API (FastAPI) + PostgreSQL 16. Три способи запуску:
Docker Compose, Terraform, Ansible.

## Вимоги

Docker (у Windows — Docker Desktop з WSL2-інтеграцією), Terraform ≥ 1.x,
Ansible, git. Для CI достатньо репозиторію на GitHub.

## Структура репозиторію

| Шлях | Призначення |
|---|---|
| `app/` | Застосунок FastAPI: `main.py` (ендпоїнти), `models.py` (моделі SQLAlchemy), `db.py` (підключення), `Dockerfile`, `requirements.txt` |
| `app/migrations/`, `app/alembic.ini` | Міграції Alembic (створення таблиць) |
| `docker-compose.yml` | Запуск БД + API однією командою |
| `terraform/local/` | Terraform-конфігурація (провайдер Docker): `main.tf`, `variables.tf`, `terraform.tfvars.example`, `.terraform.lock.hcl` |
| `ansible/` | Playbook `site.yml`, `inventory.ini`, шаблон `templates/docker-compose.yml.j2`, зашифровані секрети `vars/secrets.yml` (Ansible Vault) |
| `scripts/backup.sh`, `scripts/restore.sh` | Резервне копіювання та відновлення БД |
| `.github/workflows/ci.yml` | CI: перевірка Terraform (fmt, init, validate) і збірка Docker-образу |

## Запуск 1: Docker Compose

```bash
docker compose up -d --build
curl http://localhost:8000/health
```

API: http://localhost:8000, документація Swagger: http://localhost:8000/docs.
Зупинка: `docker compose down` (дані зберігаються в томі `pgdata`).

## Запуск 2: Terraform

```bash
cd terraform/local
cp terraform.tfvars.example terraform.tfvars   # впиши свій пароль БД
terraform init
terraform plan
terraform apply
curl http://localhost:8000/health
```

База доступна на порту 5433, API — на 8000. Повторний `terraform plan` має показати
`No changes`. Видалення інфраструктури: `terraform destroy`.
Файл `terraform.tfvars` і `*.tfstate` у Git не потрапляють.

## Запуск 3: Ansible

Секрети лежать у `ansible/vars/secrets.yml`, зашифрованому Ansible Vault.
Щоб запустити з власними секретами:

```bash
cd ansible
echo "ВАШ_ПАРОЛЬ_VAULT" > ~/.vault_pass && chmod 600 ~/.vault_pass
ansible-vault create vars/secrets.yml --vault-password-file ~/.vault_pass         # у файлі: db_password: "пароль БД"
ansible-playbook -i inventory.ini site.yml --vault-password-file ~/.vault_pass
```

Playbook копіює застосунок і шаблонізований `docker-compose.yml` до каталогу
`~/library-deploy` та піднімає стек. Повторний запуск має завершитись із `changed=0`
(ідемпотентність).

## Резервні копії

```bash
./scripts/backup.sh                         # зберігає backups/mydb_РРРРММДД_ГГММСС.sql
./scripts/restore.sh backups/<файл>.sql     # відновлення в контейнер library-db
```

Другий аргумент обох скриптів — ім'я контейнера (за замовчуванням `library-db`).
Каталог `backups/` додано до `.gitignore`.

## CI

GitHub Actions (`.github/workflows/ci.yml`) на кожен push у `main` і pull request:
перевірка форматування та валідності Terraform і збірка Docker-образу API.

## Безпека

У репозиторії немає паролів, токенів та tfstate: `terraform.tfvars`, `.env`,
`*.tfstate` ігноруються, секрети Ansible зберігаються лише в зашифрованому вигляді.
