### Hexlet tests and linter status:
[![Actions Status](https://github.com/Konstantin82off/rails-developer-project-66/actions/workflows/hexlet-check.yml/badge.svg)](https://github.com/Konstantin82off/rails-developer-project-66/actions)

### CI status:
[![CI](https://github.com/Konstantin82off/rails-developer-project-66/actions/workflows/ci.yml/badge.svg)](https://github.com/Konstantin82off/rails-developer-project-66/actions/workflows/ci.yml)

# GitHub Quality Analyzer

Автоматический анализатор качества репозиториев на GitHub

## О проекте

Сервис для автоматической проверки кода в GitHub репозиториях. Поддерживает Ruby (RuboCop) и JavaScript (ESLint).

## Деплой

**[Открыть приложение на Render](https://rails-developer-project-66.onrender.com)**

## Основные возможности

- Вход через GitHub OAuth
- Добавление репозиториев (Ruby, JavaScript)
- Асинхронная проверка кода (RuboCop для Ruby, ESLint для JavaScript)
- Автоматические проверки при push через вебхуки
- Email-уведомления о результатах проверки
- Отслеживание ошибок через Rollbar
- Пагинация списка репозиториев и проверок
- Автообновление страницы проверки (каждые 3 секунды)

## Быстрый старт

```bash
make setup
```

Или вручную:

```bash
bundle install
yarn install
rails db:create db:migrate
rails server
```

## Доступные Make команды

| Команда | Описание |
|---------|----------|
| `make setup` | Полная настройка проекта (bin/setup + .env + assets) |
| `make start` | Запуск Rails сервера на порту 3000 |
| `make test` | Запуск всех тестов |
| `make console` | Открыть Rails console |
| `make db-prepare` | Создать БД, выполнить миграции, загрузить seed |
| `make prepare-env` | Скопировать `.env.example` в `.env` (если не существует) |
| `make help` | Показать все доступные команды |

## Тесты

```bash
make test
```

## Линтеры

```bash
rubocop              # Ruby
npx eslint .         # JavaScript
```

## API

- POST /api/checks — вебхук от GitHub
- GET /repositories — список репозиториев
- POST /repositories — добавить репозиторий
- GET /repositories/:id — детали репозитория
- POST /repositories/:repository_id/checks — запустить проверку

## Переменные окружения

Создайте файл .env на основе .env.example:

```bash
GITHUB_CLIENT_ID=your_client_id
GITHUB_CLIENT_SECRET=your_client_secret
BASE_URL=http://localhost:3000
SMTP_ADDRESS=sandbox.smtp.mailtrap.io
SMTP_PORT=2525
SMTP_USERNAME=your_smtp_username
SMTP_PASSWORD=your_smtp_password
ROLLBAR_ACCESS_TOKEN=your_rollbar_token
```

Для продакшена на Render добавьте переменную:

```
BASE_URL=https://rails-developer-project-66.onrender.com
```

## Технологии

- Ruby 4.0.2 / Rails 8.0.5
- Bootstrap 5
- PostgreSQL / SQLite3
- Rollbar, Octokit, OmniAuth
- RuboCop, ESLint
- ActiveJob, AASM, Pundit, Kaminari

## Архитектура

Проект построен на асинхронной архитектуре с использованием `Dependency Injection`:

1. Пользователь добавляет репозиторий → создаётся запись с минимальными данными (github_id)
2. `UpdateRepositoryInfoJob` загружает данные из GitHub и создаёт проверку
3. `RepositoryCheckJob` только координирует выполнение:
   - Делегирует обновление `clone_url` сервису `RepositoryService`
   - Делегирует проверку сервису `RepositoryCheckService`
4. `RepositoryCheckService` выполняет проверку через `BashRunner` (обёртка над `Open3`)
5. Все внешние вызовы (Git, линтеры, файловая система) идут через `DI` контейнер
6. `LogFormatter` отвечает за парсинг `JSON` и форматирование вывода линтеров
7. Страница проверки автоматически обновляется до завершения

### Рефакторинг (выполнено)

- Бизнес-логика вынесена из джобов в сервисы
- `Open3.capture3` заменён на `BashRunner` через `DI` контейнер
- `FileUtils`, `Dir.exist?` заменены на команды через `BashRunner`
- Убраны условные проверки окружения (`if Rails.env.test?`)
- `OffenseCounter` объединён с `LogFormatter`
- Убраны избыточные модули (`CommandRunner`, `LinterCommandBuilder`)
- Убрано дублирование `github_client`
- Отправка писем централизована в `send_notification`
- Тесты используют фикстуры вместо ручного создания
- Удалены тестовые роуты (`login_as_user`)
- Убрано дублирование `allow_browser`
- Исправлены HTML-теги во вьюхах

## Деплой на Render (бесплатный тариф)

На бесплатном тарифе Render нет возможности запуска отдельного фонового воркера. Для решения этой задачи проект использует **стандартный адаптер ActiveJob**:

- Джобы выполняются асинхронно в том же процессе, что и веб-сервер
- Не требует дополнительных воркеров или платного тарифа
- Время ответа сервера сократилось до <250 мс

При необходимости масштабирования можно переключиться на `dedicated` воркер.

## Лицензия

MIT
