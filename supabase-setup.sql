-- AVEN Finance Manager: separate tables, separate from the repayment tracker.
create extension if not exists pgcrypto;
create table if not exists public.fm_contacts (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 kind text not null default 'Person',
 contact_info text,
 notes text,
 created_at timestamptz not null default now()
);
create unique index if not exists fm_contacts_name_unique_idx on public.fm_contacts (lower(name));
create table if not exists public.fm_entries (
 id uuid primary key default gen_random_uuid(),
 label text not null,
 entry_type text not null check (entry_type in ('borrow','loan_repay','supplier_bill','supplier_pay','company_invoice','company_receipt','income','expense','opening_due','opening_receivable')),
 contact_id uuid references public.fm_contacts(id) on delete set null,
 amount numeric(14,2) not null check (amount > 0),
 cash_direction text not null check (cash_direction in ('in','out','none')),
 balance_type text not null check (balance_type in ('payable','receivable','none')),
 balance_direction text not null check (balance_direction in ('increase','decrease','none')),
 entry_date date not null default current_date,
 due_date date,
 reference text,
 notes text,
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create index if not exists fm_entries_date_idx on public.fm_entries(entry_date desc);
create index if not exists fm_entries_contact_idx on public.fm_entries(contact_id);
alter table public.fm_contacts enable row level security;
alter table public.fm_entries enable row level security;
drop policy if exists "AVEN founders manage contacts" on public.fm_contacts;
create policy "AVEN founders manage contacts" on public.fm_contacts for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'))
with check (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'));
drop policy if exists "AVEN founders manage entries" on public.fm_entries;
create policy "AVEN founders manage entries" on public.fm_entries for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'))
with check (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'));
-- Opening liabilities from the existing repayment list. Idempotent via fixed reference values.
insert into public.fm_contacts(name,kind) values
 ('Santosh','Person'),('Grunesh Bhai','Person'),('Om','Person'),('Shashank','Person'),
 ('Sumit (Box Office)','Person'),('Mukund Gupta','Person'),('Salesh','Person'),('Kapil','Person')
on conflict do nothing;
insert into public.fm_entries(label,entry_type,contact_id,amount,cash_direction,balance_type,balance_direction,entry_date,reference,notes)
select 'Opening outstanding payable','opening_due',c.id,v.amount,'none','payable','increase',current_date,'AVEN-OPENING-2026-12-'||v.ref,'Initial outstanding amount transferred from AVEN repayment list'
from (values
 ('Santosh',6000::numeric,'01'),('Grunesh Bhai',2000::numeric,'02'),('Om',1000::numeric,'03'),('Shashank',1000::numeric,'04'),
 ('Sumit (Box Office)',350::numeric,'05'),('Mukund Gupta',1200::numeric,'06'),('Salesh',1400::numeric,'07'),('Kapil',3000::numeric,'08')
) as v(name,amount,ref)
join public.fm_contacts c on c.name=v.name
where not exists (select 1 from public.fm_entries e where e.reference='AVEN-OPENING-2026-12-'||v.ref);

-- Enable realtime updates for the shared founders' workspace.
do $$ begin
  alter publication supabase_realtime add table public.fm_entries;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
do $$ begin
  alter publication supabase_realtime add table public.fm_contacts;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
