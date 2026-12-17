# BotFold — сайт

Статический сайт на GitHub Pages: **https://botfold.ru** → репозиторий `Artur-Klein-BotFold/botfold-site`, ветка `main`.

Рабочая папка на этом компьютере: `C:\(D)\BotFold` (клон репозитория вместе с историей `.git`).

## Как устроено

| Файл | Что делает |
|---|---|
| `index.html` | Главная: конструктор заказа, калькулятор, оплата СБП, формы |
| `auth.html` | Вход/регистрация, OTP, сброс пароля |
| `profile.html` | Личный кабинет: заказы, чат, аватар, роли |
| `admin.html` | Админка: заказы, чат, проекты, отзывы, баги, роли |
| `staff.html` | Панель тестировщика |
| `test.html` | Диагностика окружения |
| `internal.html` | Внутренняя страница |
| `supabase-config.js` | Публичный URL и **publishable** ключ Supabase |
| `supabase/*.sql` | Миграции базы (выполнять по порядку) |

Бэкенд — Supabase. Секретного (`service_role`) ключа в репозитории нет и быть не должно: защита данных строится на RLS.

## Деплой

GitHub Pages публикует корень ветки `main` на `botfold.ru` через файл `CNAME`.
Обычный рабочий цикл:

```bash
git pull
# правим файлы
git add .
git commit -m "..."
git push
```

После пуша GitHub Pages сам пересобирает сайт (~1 минута). Проверить можно здесь:
`https://github.com/Artur-Klein-BotFold/botfold-site/deployments`.

## Supabase: порядок миграций

 Supabase → SQL Editor → New query. Выполнять **строго по порядку**, каждый файл целиком:

1. `supabase/01-profiles-admins.sql` — профили, роли `admin`/`tester`, функции `is_admin()`/`is_staff()`, отзывы.
2. `supabase/02-projects-orders.sql` — проекты, заказы, чат, realtime, валидация заявок.
3. `supabase/03-staff-roles.sql` — баг-репорты, чек-лист тестировщика, доступ к заказам.

 Все скрипты идемпотентны — их можно запускать повторно.

### Первый админ

В миграции 01 **нет зашитого UID** (раньше был плейсхолдер, который ломал запуск).
После регистрации выполни один раз:

```sql
insert into public.admins (user_id, role)
values ('ТВОЙ_USER_UID', 'admin')
on conflict (user_id) do update set role = 'admin';
```

 UID: Supabase → Authentication → Users → открыть учётку → скопировать `User UID`.

## Локальная разработка

`supabase-config.js` уже лежит в репозитории намеренно: GitHub Pages раздаёт его как статику,
а ключ publishable — публичный по дизайну. Шаблон — `supabase-config.example.js`.
Если нужно поменять проект, скопируй example в `supabase-config.js` и закоммить.

## Известные вопросы (follow-up)

- Форма заказа делает `.insert(row).select().single()`; для анонима read-back после вставки
  может быть запрещён RLS. Надёжное решение — RPC `create_order()` с `security definer`
  и возвратом ID. Пока не применено.
- Кнопка «Я оплатил» меняет статус заказа, но у анонима нет UPDATE-политики — визуально
  подтверждение происходит, а в базе статус не меняется.
- `staff.html` проверяет наличие `favicon.ico` и `og-image.png`; в репозитории они есть.

## История версий

Исходники пришли из набора `BotFold 6/7/10`. Ранее канонические файлы расходились:
на сайте лежала админка v5 с hotfix, а локально — `admin-v7-fixed.html` с чатом и realtime.
Сейчас каноническая `admin.html` = живая версия + возможности v7 (чат, длительность, realtime).
Дубликаты SQL заменены одним набором миграций в `supabase/`.
