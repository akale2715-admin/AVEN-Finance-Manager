-- AVEN Finance Manager: controlled data-entry operator access.
-- Run after supabase-finance-team-access.sql. Safe to re-run.

create schema if not exists private;

alter table public.fm_staff_access drop constraint if exists fm_staff_access_role_check;
alter table public.fm_staff_access add constraint fm_staff_access_role_check
  check (role in ('finance_viewer','finance_operator','finance_cfo'));

update public.fm_staff_access
set role='finance_cfo', staff_name='Samuel', active=true, updated_at=now()
where lower(email)='samuelvartti551@gmail.com';

create or replace function private.fm_is_active_finance_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $function$
  select exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true
      and s.role in ('finance_viewer','finance_operator','finance_cfo')
  );
$function$;

create or replace function private.fm_is_active_finance_operator()
returns boolean
language sql
stable
security definer
set search_path = public
as $operator$
  select auth.uid() is not null and exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role in ('finance_operator','finance_cfo')
  );
$operator$;

revoke all on function private.fm_is_active_finance_operator() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.fm_is_active_finance_operator() to authenticated;

drop policy if exists "Finance operators add contacts" on public.fm_contacts;
create policy "Finance operators add contacts"
on public.fm_contacts for insert to authenticated
with check ((select private.fm_is_active_finance_operator()));

drop policy if exists "Finance operators add ledger entries" on public.fm_entries;
create policy "Finance operators add ledger entries"
on public.fm_entries for insert to authenticated
with check ((select private.fm_is_active_finance_operator()) and created_by = (select auth.uid()));

drop policy if exists "Finance operators create orders" on public.fm_orders;
create policy "Finance operators create orders"
on public.fm_orders for insert to authenticated
with check ((select private.fm_is_active_finance_operator()) and created_by = (select auth.uid()));

drop policy if exists "Finance operators add order items" on public.fm_order_items;
create policy "Finance operators add order items"
on public.fm_order_items for insert to authenticated
with check ((select private.fm_is_active_finance_operator()));

drop policy if exists "Finance operators record order payments" on public.fm_order_payments;
create policy "Finance operators record order payments"
on public.fm_order_payments for insert to authenticated
with check ((select private.fm_is_active_finance_operator()) and created_by = (select auth.uid()));

-- CFO receives full CRUD authority over finance records, but not staff-access administration.
create or replace function private.fm_is_active_finance_cfo()
returns boolean language sql stable security definer set search_path=public
as $cfo$
 select auth.uid() is not null and exists (
   select 1 from public.fm_staff_access s
   where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
     and s.active=true and s.role='finance_cfo'
 );
$cfo$;
revoke all on function private.fm_is_active_finance_cfo() from public, anon;
grant execute on function private.fm_is_active_finance_cfo() to authenticated;

drop policy if exists "CFO manage contacts" on public.fm_contacts;
create policy "CFO manage contacts" on public.fm_contacts for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));
drop policy if exists "CFO manage ledger entries" on public.fm_entries;
create policy "CFO manage ledger entries" on public.fm_entries for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));
drop policy if exists "CFO manage orders" on public.fm_orders;
create policy "CFO manage orders" on public.fm_orders for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));
drop policy if exists "CFO manage order items" on public.fm_order_items;
create policy "CFO manage order items" on public.fm_order_items for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));
drop policy if exists "CFO manage order payments" on public.fm_order_payments;
create policy "CFO manage order payments" on public.fm_order_payments for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));
