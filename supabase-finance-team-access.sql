-- AVEN Finance Manager: controlled finance-team access
-- Run AFTER supabase-orders-upgrade.sql. Safe to run more than once.

create table if not exists public.fm_staff_access (
  email text primary key,
  staff_name text not null default 'Finance employee',
  role text not null default 'finance_viewer' check (role in ('finance_viewer','finance_operator','finance_cfo')),
  active boolean not null default true,
  added_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
 );
alter table public.fm_staff_access add column if not exists staff_name text not null default 'Finance employee';
alter table public.fm_staff_access enable row level security;

create or replace function public.fm_is_aven_founder()
returns boolean language sql stable security definer set search_path=public as $$
 select lower(coalesce(auth.jwt()->>'email','')) = 'atharvakale.co@gmail.com';
$$;

create or replace function public.fm_is_active_finance_staff()
returns boolean language sql stable security definer set search_path=public as $$
 select exists (
   select 1 from public.fm_staff_access s
   where lower(s.email)=lower(coalesce(auth.jwt()->>'email',''))
     and s.active=true and s.role in ('finance_viewer','finance_operator','finance_cfo')
 );
$$;

drop policy if exists "AVEN founders manage staff access" on public.fm_staff_access;
create policy "AVEN founders manage staff access" on public.fm_staff_access
for all to authenticated
using (public.fm_is_aven_founder())
with check (public.fm_is_aven_founder());

drop policy if exists "Staff can view own access record" on public.fm_staff_access;
create policy "Staff can view own access record" on public.fm_staff_access
for select to authenticated
using (lower(email)=lower(coalesce(auth.jwt()->>'email','')));

-- Finance staff can read financial and operational information; write access is granted by role-specific policies.
drop policy if exists "Finance team read contacts" on public.fm_contacts;
create policy "Finance team read contacts" on public.fm_contacts
for select to authenticated
using (public.fm_is_aven_founder() or public.fm_is_active_finance_staff());

drop policy if exists "Finance team read ledger" on public.fm_entries;
create policy "Finance team read ledger" on public.fm_entries
for select to authenticated
using (public.fm_is_aven_founder() or public.fm_is_active_finance_staff());

drop policy if exists "Finance team read orders" on public.fm_orders;
create policy "Finance team read orders" on public.fm_orders
for select to authenticated
using (public.fm_is_aven_founder() or public.fm_is_active_finance_staff());

drop policy if exists "Finance team read order items" on public.fm_order_items;
create policy "Finance team read order items" on public.fm_order_items
for select to authenticated
using (public.fm_is_aven_founder() or public.fm_is_active_finance_staff());

drop policy if exists "Finance team read order payments" on public.fm_order_payments;
create policy "Finance team read order payments" on public.fm_order_payments
for select to authenticated
using (public.fm_is_aven_founder() or public.fm_is_active_finance_staff());

-- Table grants let authenticated users reach these tables; RLS remains the permission boundary.
-- Role-specific write policies are added by the finance-operator / CFO migration.
grant select, insert, update, delete on
  public.fm_staff_access,
  public.fm_contacts,
  public.fm_entries,
  public.fm_orders,
  public.fm_order_items,
  public.fm_order_payments
to authenticated;

-- Existing founder-only ALL policies remain in force. This migration adds SELECT only.
