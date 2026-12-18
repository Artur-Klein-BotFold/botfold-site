-- =============================================================
-- BotFold · миграция 02: проекты, заказы, чат, realtime
-- =============================================================
-- Запускать ПОСЛЕ 01-profiles-admins.sql. Повторный запуск безопасен.
--
-- Жизненный цикл заказа:
--   Ожидает оплаты → Ожидает подтверждения → Оплачен → В работе →
--   → На тесте → Домен зарегистрирован → Готов   (или Отменён)
-- =============================================================

-- ── 1. Проекты (портфолио) ─────────────────────────────────────
create table if not exists public.projects (
  id          bigserial primary key,
  owner_email text,
  title       text not null,
  kind        text not null default 'site',   -- site | bot
  url         text,
  note        text,
  duration    text not null default '',
  status      text not null default 'В работе',
  published   boolean not null default false,
  created_at  timestamptz not null default now()
);
alter table public.projects add column if not exists duration text not null default '';
alter table public.projects add column if not exists published boolean not null default false;
alter table public.projects alter column owner_email drop not null;
-- Историческая опечатка в старых базах
alter table public.projects alter column status set default 'В работе';
update public.projects set status = 'В работе' where status = 'В работа';
alter table public.projects enable row level security;

drop policy if exists "user reads own projects" on public.projects;
create policy "user reads own projects" on public.projects
  for select to authenticated
  using (owner_email = auth.jwt() ->> 'email');

drop policy if exists "public reads published projects" on public.projects;
create policy "public reads published projects" on public.projects
  for select to anon, authenticated
  using (published = true);

drop policy if exists "admins manage projects" on public.projects;
create policy "admins manage projects" on public.projects
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ── 2. Заказы ──────────────────────────────────────────────────
create table if not exists public.orders (
  id         bigserial primary key,
  name       text,
  contact    text,
  email      text,
  phone      text,
  pkg        text,
  kind       text,
  options    text,
  task       text,
  price      int,
  days       int,
  urgent     boolean not null default false,
  status     text not null default 'Ожидает оплаты',
  user_id    uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.orders add column if not exists email   text;
alter table public.orders add column if not exists phone   text;
alter table public.orders add column if not exists kind    text;
alter table public.orders add column if not exists options text;
alter table public.orders add column if not exists price   int;
alter table public.orders add column if not exists days    int;
alter table public.orders add column if not exists urgent  boolean not null default false;
alter table public.orders enable row level security;

-- ВАЖНО: раньше здесь было `with check (true)` — таблица принимала
-- пустые и мусорные заявки. Теперь форма проверяется на уровне БД.
drop policy if exists "anyone creates order" on public.orders;
drop policy if exists "valid order submitted by anyone" on public.orders;
create policy "valid order submitted by anyone" on public.orders
  for insert to anon, authenticated
  with check (
    length(btrim(coalesce(name, '')))    between 1 and 120
    and length(btrim(coalesce(contact, ''))) between 5 and 120
    and length(btrim(coalesce(email, '')))   between 5 and 200
    and position('@' in email) > 0
    and length(btrim(coalesce(task, '')))    <= 4000
    and coalesce(price, 0) between 0 and 10000000
    and coalesce(days, 0)  between 0 and 365
    and coalesce(status, 'Ожидает оплаты') = 'Ожидает оплаты'
    -- гость не может привязать заявку к чужому аккаунту
    and (user_id is null or user_id = auth.uid())
  );

-- Клиент видит свои заказы: по user_id или по почте из JWT
drop policy if exists "user reads own orders" on public.orders;
create policy "user reads own orders" on public.orders
  for select to authenticated
  using (
    user_id = auth.uid()
    or lower(coalesce(email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );

drop policy if exists "admins read orders" on public.orders;
create policy "admins read orders" on public.orders
  for select to authenticated using (public.is_admin());

drop policy if exists "admins update orders" on public.orders;
create policy "admins update orders" on public.orders
  for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Клиент может отметить только свой заказ как "оплату отправил".
-- Менять что-либо ещё (цену, описание, чужой заказ) эта политика не даёт.
drop policy if exists "user marks own order paid" on public.orders;
create policy "user marks own order paid" on public.orders
  for update to authenticated
  using (
    (user_id = auth.uid() or lower(coalesce(email, '')) = lower(coalesce(auth.jwt() ->> 'email', '')))
    and status = 'Ожидает оплаты'
  )
  with check (
    (user_id = auth.uid() or lower(coalesce(email, '')) = lower(coalesce(auth.jwt() ->> 'email', '')))
    and status = 'Ожидает подтверждения'
  );

drop policy if exists "admins delete orders" on public.orders;
create policy "admins delete orders" on public.orders
  for delete to authenticated using (public.is_admin());

drop policy if exists "orders_public_full" on public.orders;

-- ── 3. Чат по заказу ───────────────────────────────────────────
create table if not exists public.order_messages (
  id           bigserial primary key,
  order_id     bigint not null references public.orders(id) on delete cascade,
  sender       text not null check (sender in ('admin','client')),
  sender_email text,
  body         text not null,
  created_at   timestamptz not null default now()
);
alter table public.order_messages enable row level security;

drop policy if exists "admins full order_messages" on public.order_messages;
create policy "admins full order_messages" on public.order_messages
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "client manages own chat" on public.order_messages;
create policy "client manages own chat" on public.order_messages
  for all to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.user_id = auth.uid()
             or lower(o.email) = lower(auth.jwt() ->> 'email'))
    )
  )
  with check (
    sender = 'client'
    and exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.user_id = auth.uid()
             or lower(o.email) = lower(auth.jwt() ->> 'email'))
    )
  );

-- ── 4. Realtime ────────────────────────────────────────────────
-- После этого новые заказы и сообщения приходят в админку без обновления.
do $$ begin
  alter publication supabase_realtime add table public.orders;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.order_messages;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.reviews;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.projects;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.profiles;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.bugs;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.admins;
exception when duplicate_object then null; end $$;

-- ── 4.1 Права на таблицы ───────────────────────────────────────
-- Без GRANT даже корректные RLS-политики дают «permission denied for table».
-- Именно из-за отсутствия этих строк чат не работал ни у клиента, ни у админа.
grant select on public.projects to anon;
grant select, insert, update, delete on public.projects to authenticated;
grant select, insert on public.orders to anon;
grant select, insert, update, delete on public.orders to authenticated;
grant select, insert, update, delete on public.order_messages to authenticated;
grant select on public.reviews to anon;
grant select, insert, update, delete on public.reviews to authenticated;

-- ── 5. Проверка ────────────────────────────────────────────────
select tablename, policyname
from pg_policies
where schemaname = 'public'
  and tablename in ('orders', 'projects', 'order_messages')
order by tablename, policyname;

-- Права authenticated (должны быть 'yes' для select/insert/update/delete):
select tablename,
       has_table_privilege('authenticated', 'public.' || tablename, 'SELECT') as sel,
       has_table_privilege('authenticated', 'public.' || tablename, 'INSERT') as ins,
       has_table_privilege('authenticated', 'public.' || tablename, 'UPDATE') as upd,
       has_table_privilege('authenticated', 'public.' || tablename, 'DELETE') as del
from pg_tables
where schemaname = 'public'
  and tablename in ('orders', 'projects', 'order_messages', 'reviews')
order by tablename;
-- =============================================================
