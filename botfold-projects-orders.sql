-- BOTFOLD · Проекты + Заказы (v2 — полная механика конструктора заказа)
-- Запускать в Supabase SQL Editor целиком. Скрипт идемпотентный:
-- можно запускать повторно — ничего не сломает и не продублирует.
--
-- Жизненный цикл заказа:
--   Ожидает оплаты → Ожидает подтверждения → Оплачен → В работе →
--   → На тесте → Домен зарегистрирован → Готов   (или Отменён)
-- Клиент видит первые 6 шагов как таймлайн в личном кабинете (profile.html),
-- Админ меняет статусы и подтверждает оплату в админке (admin.html).

-- ── 1. Проекты ────────────────────────────────────────────────────────────
create table if not exists public.projects (
  id          bigserial primary key,
  owner_email text not null,
  title       text not null,
  kind        text not null default 'site',   -- site | bot
  url         text,
  note        text,
  status      text not null default 'В работа', -- В работа | Готов | Доработка
  created_at  timestamptz not null default now()
);
alter table public.projects enable row level security;

drop policy if exists "user reads own projects" on public.projects;
create policy "user reads own projects" on public.projects
  for select to authenticated
  using (owner_email = auth.jwt() ->> 'email');

drop policy if exists "admins manage projects" on public.projects;
create policy "admins manage projects" on public.projects
  for all to authenticated
  using (exists (select 1 from public.admins a where a.user_id = auth.uid()))
  with check (exists (select 1 from public.admins a where a.user_id = auth.uid()));

-- ── 2. Заказы ─────────────────────────────────────────────────────────────
create table if not exists public.orders (
  id         bigserial primary key,
  name       text,
  contact    text,
  email      text,      -- по этой почте клиент видит заказ в личном кабинете
  phone      text,
  pkg        text,      -- Сайт-визитка | Telegram-бот | Под ключ
  kind       text,      -- site | bot | full
  options    text,      -- выбранные опции конструктора, через «; »
  task       text,
  price      int,
  days       int,
  urgent     boolean default false,
  status     text not null default 'Ожидает оплаты',
  user_id    uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.orders enable row level security;

-- если таблица была создана старым скриптом (v1) — добавляем недостающие поля
alter table public.orders add column if not exists email    text;
alter table public.orders add column if not exists phone    text;
alter table public.orders add column if not exists kind     text;
alter table public.orders add column if not exists options  text;
alter table public.orders add column if not exists price    int;
alter table public.orders add column if not exists days     int;
alter table public.orders add column if not exists urgent   boolean default false;

-- любой гость или залогиненный может ОФОРМИТЬ заказ (insert) — так работает конструктор
drop policy if exists "anyone creates order" on public.orders;
create policy "anyone creates order" on public.orders
  for insert to anon, authenticated with check (true);

-- клиент видит свои заказы: по user_id или по совпадению почты
drop policy if exists "user reads own orders" on public.orders;
create policy "user reads own orders" on public.orders
  for select to authenticated
  using (
    user_id = auth.uid()
    or lower(coalesce(email,'')) = lower(coalesce(auth.jwt() ->> 'email',''))
  );

-- админ видит, меняет статусы и удаляет мусорные заявки
drop policy if exists "admins read orders" on public.orders;
create policy "admins read orders" on public.orders
  for select to authenticated
  using (exists (select 1 from public.admins a where a.user_id = auth.uid()));

drop policy if exists "admins update orders" on public.orders;
create policy "admins update orders" on public.orders
  for update to authenticated
  using (exists (select 1 from public.admins a where a.user_id = auth.uid()))
  with check (exists (select 1 from public.admins a where a.user_id = auth.uid()));

drop policy if exists "admins delete orders" on public.orders;
create policy "admins delete orders" on public.orders
  for delete to authenticated
  using (exists (select 1 from public.admins a where a.user_id = auth.uid()));

-- ── 3. Проверка ───────────────────────────────────────────────────────────
-- Внизу в Result должны появиться все политики выше:
select tablename, policyname
from pg_policies
where schemaname = 'public' and tablename in ('orders','projects')
order by tablename, policyname;
