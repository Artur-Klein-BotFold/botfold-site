-- =============================================================
-- BotFold · миграция 03: баг-репорты и чек-лист тестировщика
-- =============================================================
-- Запускать ПОСЛЕ 01 и 02. Повторный запуск безопасен.
-- Все проверки ролей идут через is_admin() / is_staff() из миграции 01 —
-- больше нет трёх разных версий одной и той же функции.
-- =============================================================

grant select, insert, update, delete on public.bugs to authenticated;
grant select, insert, update, delete on public.test_checks to authenticated;

-- ── 1. Баг-репорты ─────────────────────────────────────────────
create table if not exists public.bugs (
  id         bigint generated always as identity primary key,
  created_by uuid not null default auth.uid() references auth.users(id) on delete cascade,
  email      text,
  page       text,
  title      text not null,
  steps      text,
  severity   text not null default 'Мелочь',
  status     text not null default 'Новый',
  created_at timestamptz not null default now()
);
alter table public.bugs enable row level security;

-- убираем политики из старых скриптов, чтобы не было конфликтов
drop policy if exists "tester manages own bugs" on public.bugs;
drop policy if exists "admins manage all bugs" on public.bugs;
drop policy if exists "bugs_select_staff" on public.bugs;
drop policy if exists "bugs_insert_staff" on public.bugs;
drop policy if exists "bugs_update_staff" on public.bugs;
drop policy if exists "staff insert bugs" on public.bugs;
drop policy if exists "staff read bugs" on public.bugs;
drop policy if exists "admin update bugs" on public.bugs;
drop policy if exists "admin delete bugs" on public.bugs;

drop policy if exists "bugs read" on public.bugs;
create policy "bugs read" on public.bugs
  for select to authenticated
  using (public.is_staff() or created_by = auth.uid());

drop policy if exists "bugs insert" on public.bugs;
create policy "bugs insert" on public.bugs
  for insert to authenticated
  with check (public.is_staff() and (created_by is null or created_by = auth.uid()));

drop policy if exists "bugs update admin" on public.bugs;
create policy "bugs update admin" on public.bugs
  for update to authenticated
  using (public.is_admin());

drop policy if exists "bugs delete admin" on public.bugs;
create policy "bugs delete admin" on public.bugs
  for delete to authenticated
  using (public.is_admin());

-- ── 2. Чек-лист тестировщика ───────────────────────────────────
create table if not exists public.test_checks (
  user_id    uuid not null references auth.users(id) on delete cascade,
  item_key   text not null,
  done       boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, item_key)
);
alter table public.test_checks enable row level security;

drop policy if exists "tester manages own checks" on public.test_checks;
drop policy if exists "own read checks" on public.test_checks;
drop policy if exists "own write checks" on public.test_checks;
drop policy if exists "own update checks" on public.test_checks;
drop policy if exists "checks_select_staff" on public.test_checks;
drop policy if exists "checks_insert_staff" on public.test_checks;
drop policy if exists "checks_update_staff" on public.test_checks;

drop policy if exists "checks read" on public.test_checks;
create policy "checks read" on public.test_checks
  for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

drop policy if exists "checks insert" on public.test_checks;
create policy "checks insert" on public.test_checks
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists "checks update" on public.test_checks;
create policy "checks update" on public.test_checks
  for update to authenticated
  using (user_id = auth.uid());

-- ── 3. Тестировщики видят заказы (только чтение) ───────────────
drop policy if exists "staff read orders" on public.orders;
create policy "staff read orders" on public.orders
  for select to authenticated using (public.is_staff());

-- ── 4. Проверка ────────────────────────────────────────────────
select tablename, policyname
from pg_policies
where schemaname = 'public'
  and tablename in ('bugs', 'test_checks', 'admins', 'profiles')
order by tablename, policyname;
-- =============================================================
