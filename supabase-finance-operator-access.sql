-- AVEN Finance Manager: controlled data-entry operator access.
-- Run after supabase-finance-team-access.sql. Safe to re-run.

create schema if not exists private;

alter table public.fm_staff_access drop constraint if exists fm_staff_access_role_check;
alter table public.fm_staff_access add constraint fm_staff_access_role_check
  check (role in ('finance_viewer','finance_operator'));

update public.fm_staff_access
set role='finance_operator', staff_name='Samuel', active=true, updated_at=now()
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
      and s.role in ('finance_viewer','finance_operator')
  );
$function$;

drop policy if exists "Finance operators add contacts" on public.fm_contacts;
create policy "Finance operators add contacts"
on public.fm_contacts for insert to authenticated
with check (
  exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role='finance_operator'
  )
);

drop policy if exists "Finance operators add ledger entries" on public.fm_entries;
create policy "Finance operators add ledger entries"
on public.fm_entries for insert to authenticated
with check (
  exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role='finance_operator'
  )
  and created_by = (select auth.uid())
);

drop policy if exists "Finance operators create orders" on public.fm_orders;
create policy "Finance operators create orders"
on public.fm_orders for insert to authenticated
with check (
  exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role='finance_operator'
  )
  and created_by = (select auth.uid())
);

drop policy if exists "Finance operators add order items" on public.fm_order_items;
create policy "Finance operators add order items"
on public.fm_order_items for insert to authenticated
with check (
  exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role='finance_operator'
  )
);

drop policy if exists "Finance operators record order payments" on public.fm_order_payments;
create policy "Finance operators record order payments"
on public.fm_order_payments for insert to authenticated
with check (
  exists (
    select 1 from public.fm_staff_access s
    where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
      and s.active=true and s.role='finance_operator'
  )
  and created_by = (select auth.uid())
);
