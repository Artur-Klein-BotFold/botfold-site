-- =============================================================
-- BotFold · одноразовая очистка диагностических заявок
-- =============================================================
-- Во время проверки RLS в декабре 2026 в таблицу orders были
-- добавлены тестовые строки. Увидеть их анонимно нельзя (RLS),
-- поэтому удаляет их админ в SQL Editor.
--
-- Сначала выполни БЛОК 1 и посмотри, что попадётся.
-- Потом — БЛОК 2. Если блок 1 пустой, блок 2 выполнять не нужно.
-- =============================================================

-- БЛОК 1: предпросмотр
select id, name, email, task, created_at
from public.orders
where lower(coalesce(email, '')) like 'diag%@botfold.ru'
   or name = 'Opencode diagnostic'
   or coalesce(task, '') in ('diagnostic', 'cleanup')
   or (name is null and email is null and contact is null and task is null)
order by id desc;

-- БЛОК 2: удаление (только после проверки блока 1!)
-- delete from public.orders
-- where lower(coalesce(email, '')) like 'diag%@botfold.ru'
--    or name = 'Opencode diagnostic'
--    or coalesce(task, '') in ('diagnostic', 'cleanup')
--    or (name is null and email is null and contact is null and task is null);
-- =============================================================
