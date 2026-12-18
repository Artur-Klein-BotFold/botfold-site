-- =============================================================
-- BotFold · миграция 01: аккаунты, роли и отзывы
-- =============================================================
-- Куда запускать: Supabase → SQL Editor → New query → Run.
-- Повторный запуск безопасен (всё через if not exists / drop policy if exists).
-- ПОРЯДОК ВАЖЕН: 01 → 02 → 03.
-- =============================================================

-- ── 0. Базовые права на схему ──────────────────────────────────
grant usage on schema public to anon, authenticated;

-- ── 1. Профили ─────────────────────────────────────────────────
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  email       text,
  first_name  text,
  last_name   text,
  phone       text,
  avatar_url  text,
  created_at  timestamptz not null default now()
);
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles enable row level security;

-- ── 2. Админы и роли ───────────────────────────────────────────
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role    text not null default 'admin' check (role in ('admin', 'tester')),
  created_at timestamptz not null default now()
);
alter table public.admins add column if not exists role text not null default 'admin';
alter table public.admins add column if not exists created_at timestamptz not null default now();
update public.admins set role = 'admin' where role is null or role = '';
alter table public.admins enable row level security;

-- ── 3. Служебные функции (security definer → нет рекурсии в RLS) ──
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.admins
    where user_id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.admins
    where user_id = auth.uid() and role in ('admin', 'tester')
  );
$$;

grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.is_staff() to anon, authenticated;

-- ── 4. Автосоздание профиля при регистрации ────────────────────
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, first_name, last_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'first_name', ''),
    coalesce(new.raw_user_meta_data->>'last_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_user_created on auth.users;
create trigger on_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Бекфилл для пользователей, зарегистрировавшихся до этого скрипта
insert into public.profiles (id, email, first_name, last_name)
select u.id, u.email,
       coalesce(u.raw_user_meta_data->>'first_name', ''),
       coalesce(u.raw_user_meta_data->>'last_name', '')
from auth.users u
on conflict (id) do nothing;

-- ── 5. Политики профилей ───────────────────────────────────────
drop policy if exists "user reads own profile" on public.profiles;
create policy "user reads own profile" on public.profiles
  for select to authenticated using (id = auth.uid());

drop policy if exists "admin reads all profiles" on public.profiles;
create policy "admin reads all profiles" on public.profiles
  for select to authenticated using (public.is_admin());

-- profile.html делает upsert — нужны свои insert/update
drop policy if exists "user inserts own profile" on public.profiles;
create policy "user inserts own profile" on public.profiles
  for insert to authenticated with check (id = auth.uid());

drop policy if exists "user updates own profile" on public.profiles;
create policy "user updates own profile" on public.profiles
  for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- ── 6. Политики admins ─────────────────────────────────────────
drop policy if exists "admins readable by admins" on public.admins;
drop policy if exists "staff read admins" on public.admins;
create policy "staff read admins" on public.admins
  for select to authenticated using (public.is_staff());

drop policy if exists "admin insert admins" on public.admins;
create policy "admin insert admins" on public.admins
  for insert to authenticated with check (public.is_admin());

drop policy if exists "admin update admins" on public.admins;
create policy "admin update admins" on public.admins
  for update to authenticated using (public.is_admin());

drop policy if exists "admin delete admins" on public.admins;
create policy "admin delete admins" on public.admins
  for delete to authenticated using (public.is_admin());

-- ── 7. Отзывы ──────────────────────────────────────────────────
create table if not exists public.reviews (
  id          bigserial primary key,
  user_id     uuid references auth.users(id) on delete set null,
  author_name text not null,
  author_role text,
  stars       int not null default 5 check (stars between 1 and 5),
  body        text not null,
  published   boolean not null default false,
  created_at  timestamptz not null default now()
);
alter table public.reviews add column if not exists user_id uuid references auth.users(id) on delete set null;
alter table public.reviews enable row level security;

drop policy if exists "published reviews readable" on public.reviews;
create policy "published reviews readable" on public.reviews
  for select to authenticated, anon
  using (published = true or public.is_admin());

-- Клиент может отправить отзыв на модерацию (published=false). Публикует только админ.
drop policy if exists "user submits review" on public.reviews;
create policy "user submits review" on public.reviews
  for insert to authenticated
  with check (
    published = false
    and (user_id is null or user_id = auth.uid())
    and length(btrim(coalesce(author_name, ''))) between 2 and 80
    and length(btrim(coalesce(body, ''))) between 5 and 2000
  );

drop policy if exists "admins manage reviews" on public.reviews;
create policy "admins manage reviews" on public.reviews
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ── 8.Как выдать себе роль admin ───────────────────────────────
-- Supabase → Authentication → Users → скопируй User UID своей учётки
-- и выполни ОДИН раз отдельным запросом (UID подставь свой):
--
--   insert into public.admins (user_id, role)
--   values ('ТВОЙ_USER_UID', 'admin')
--   on conflict (user_id) do update set role = 'admin';
--
-- В репозитории нет зашитого UID — это намеренно.
-- =============================================================
