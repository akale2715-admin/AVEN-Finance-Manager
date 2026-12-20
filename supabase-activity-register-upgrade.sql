-- AVEN Finance OS: borrowing register and business activity history
create table if not exists public.fm_activity (
  id uuid primary key default gen_random_uuid(),
  event_date date not null default current_date,
  category text not null check (category in ('borrowing','repayment','client_project','operations','other')),
  title text not null,
  counterparty text,
  amount numeric(14,2) check (amount is null or amount >= 0),
  scope text not null default 'business' check (scope in ('business','personal','unclassified')),
  status text not null default 'needs_review' check (status in ('planned','in_progress','completed','paid','outstanding','needs_review','cancelled')),
  verification_status text not null default 'unverified' check (verification_status in ('verified','provisional','unverified')),
  details text,
  reference text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.fm_activity enable row level security;
grant select, insert, update, delete on public.fm_activity to authenticated;

drop policy if exists "AVEN founders manage activity" on public.fm_activity;
create policy "AVEN founders manage activity" on public.fm_activity for all to authenticated
using ((select private.fm_is_aven_founder()))
with check ((select private.fm_is_aven_founder()));

drop policy if exists "CFO manage activity" on public.fm_activity;
create policy "CFO manage activity" on public.fm_activity for all to authenticated
using ((select private.fm_is_active_finance_cfo()))
with check ((select private.fm_is_active_finance_cfo()));

drop policy if exists "Finance operators add activity" on public.fm_activity;
create policy "Finance operators add activity" on public.fm_activity for insert to authenticated
with check ((select private.fm_is_active_finance_operator()) and created_by = (select auth.uid()));

drop policy if exists "Finance team read activity" on public.fm_activity;
create policy "Finance team read activity" on public.fm_activity for select to authenticated
using ((select private.fm_is_aven_founder()) or (select private.fm_is_active_finance_staff()));
