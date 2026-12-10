-- AVEN Finance OS: current sole-owner policy.
-- Mirrors the production migration that restricts owner privileges to Atharva.
-- Run after supabase-finance-operator-access.sql.

create schema if not exists private;

create or replace function private.fm_is_aven_founder()
returns boolean
language sql
stable
security definer
set search_path = public
as $function$
  select lower(coalesce(auth.jwt()->>'email','')) = 'atharvakale.co@gmail.com';
$function$;

revoke all on function private.fm_is_aven_founder() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.fm_is_aven_founder() to authenticated;

drop policy if exists "AVEN founders manage contacts" on public.fm_contacts;
create policy "AVEN founders manage contacts" on public.fm_contacts
for all to authenticated
using ((select private.fm_is_aven_founder()))
with check ((select private.fm_is_aven_founder()));

drop policy if exists "AVEN founders manage entries" on public.fm_entries;
create policy "AVEN founders manage entries" on public.fm_entries
for all to authenticated
using ((select private.fm_is_aven_founder()))
with check ((select private.fm_is_aven_founder()));

drop policy if exists "AVEN founders manage orders" on public.fm_orders;
create policy "AVEN founders manage orders" on public.fm_orders
for all to authenticated
using ((select private.fm_is_aven_founder()))
with check ((select private.fm_is_aven_founder()));

drop policy if exists "AVEN founders manage order items" on public.fm_order_items;
create policy "AVEN founders manage order items" on public.fm_order_items
for all to authenticated
using (
  exists (
    select 1 from public.fm_orders o
    where o.id = fm_order_items.order_id
      and (select private.fm_is_aven_founder())
  )
)
with check (
  exists (
    select 1 from public.fm_orders o
    where o.id = fm_order_items.order_id
      and (select private.fm_is_aven_founder())
  )
);

drop policy if exists "AVEN founders manage order payments" on public.fm_order_payments;
create policy "AVEN founders manage order payments" on public.fm_order_payments
for all to authenticated
using (
  exists (
    select 1 from public.fm_orders o
    where o.id = fm_order_payments.order_id
      and (select private.fm_is_aven_founder())
  )
)
with check (
  exists (
    select 1 from public.fm_orders o
    where o.id = fm_order_payments.order_id
      and (select private.fm_is_aven_founder())
  )
);

drop policy if exists "AVEN founders manage staff access" on public.fm_staff_access;
create policy "AVEN founders manage staff access" on public.fm_staff_access
for all to authenticated
using ((select private.fm_is_aven_founder()))
with check ((select private.fm_is_aven_founder()));
