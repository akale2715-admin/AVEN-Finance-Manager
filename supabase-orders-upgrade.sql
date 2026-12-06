-- AVEN Finance Manager: order-management extension
-- Run once in Supabase SQL Editor AFTER the original supabase-setup.sql.
-- Does not seed opening balances and does not modify existing finance rows.

create table if not exists public.fm_orders (
  id uuid primary key default gen_random_uuid(),
  order_no text not null unique,
  customer_id uuid references public.fm_contacts(id) on delete set null,
  supplier_id uuid references public.fm_contacts(id) on delete set null,
  order_date date not null default current_date,
  delivery_date date,
  status text not null default 'enquiry' check (status in ('enquiry','quotation','confirmed','production','quality_check','dispatched','delivered','cancelled')),
  total_amount numeric(14,2) not null check (total_amount >= 0),
  supplier_cost numeric(14,2) not null default 0 check (supplier_cost >= 0),
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create index if not exists fm_orders_date_idx on public.fm_orders(order_date desc);
create index if not exists fm_orders_customer_idx on public.fm_orders(customer_id);
create table if not exists public.fm_order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.fm_orders(id) on delete cascade,
  description text not null,
  quantity numeric(12,2) not null check (quantity > 0),
  unit_price numeric(14,2) not null default 0 check (unit_price >= 0),
  unit_cost numeric(14,2) not null default 0 check (unit_cost >= 0),
  created_at timestamptz not null default now()
);
create table if not exists public.fm_order_payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.fm_orders(id) on delete cascade,
  payment_type text not null check (payment_type in ('customer_receipt','supplier_payment','order_expense')),
  amount numeric(14,2) not null check (amount > 0),
  payment_date date not null default current_date,
  method text not null default 'UPI',
  reference text,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create index if not exists fm_order_payments_order_idx on public.fm_order_payments(order_id,payment_date desc);

alter table public.fm_orders enable row level security;
alter table public.fm_order_items enable row level security;
alter table public.fm_order_payments enable row level security;

drop policy if exists "AVEN founders manage orders" on public.fm_orders;
create policy "AVEN founders manage orders" on public.fm_orders for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'))
with check (lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com'));
drop policy if exists "AVEN founders manage order items" on public.fm_order_items;
create policy "AVEN founders manage order items" on public.fm_order_items for all to authenticated
using (exists(select 1 from public.fm_orders o where o.id=order_id and lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com')))
with check (exists(select 1 from public.fm_orders o where o.id=order_id and lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com')));
drop policy if exists "AVEN founders manage order payments" on public.fm_order_payments;
create policy "AVEN founders manage order payments" on public.fm_order_payments for all to authenticated
using (exists(select 1 from public.fm_orders o where o.id=order_id and lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com')))
with check (exists(select 1 from public.fm_orders o where o.id=order_id and lower(coalesce(auth.jwt()->>'email','')) in ('atharvakale.co@gmail.com','siddhitijare77@gmail.com')));

-- Every new order creates its customer receivable and supplier payable in the permanent ledger.
create or replace function public.fm_post_new_order_to_ledger()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  if tg_op='UPDATE' and old.status in ('confirmed','production','quality_check','dispatched','delivered') and new.status='cancelled' then
    raise exception 'A confirmed order cannot be cancelled directly. Record an approved financial adjustment first.';
  end if;
  -- Enquiry and quotation records are not yet recognised sales or supplier commitments.
  if new.status in ('confirmed','production','quality_check','dispatched','delivered') then
    if new.customer_id is not null and new.total_amount > 0
       and not exists (select 1 from public.fm_entries e where e.entry_type='company_invoice' and e.reference=new.order_no) then
      insert into public.fm_entries(label,entry_type,contact_id,amount,cash_direction,balance_type,balance_direction,entry_date,due_date,reference,notes,created_by)
      values ('Order invoice · '||new.order_no,'company_invoice',new.customer_id,new.total_amount,'none','receivable','increase',new.order_date,new.delivery_date,new.order_no,'Auto-posted when order is confirmed',new.created_by);
    end if;
    if new.supplier_id is not null and new.supplier_cost > 0
       and not exists (select 1 from public.fm_entries e where e.entry_type='supplier_bill' and e.reference=new.order_no) then
      insert into public.fm_entries(label,entry_type,contact_id,amount,cash_direction,balance_type,balance_direction,entry_date,due_date,reference,notes,created_by)
      values ('Supplier cost · '||new.order_no,'supplier_bill',new.supplier_id,new.supplier_cost,'none','payable','increase',new.order_date,new.delivery_date,new.order_no,'Auto-posted when order is confirmed',new.created_by);
    end if;
  end if;
  return new;
end; $$;
drop trigger if exists fm_order_ledger_insert on public.fm_orders;
drop trigger if exists fm_order_ledger_post on public.fm_orders;
create trigger fm_order_ledger_post after insert or update of status, total_amount, supplier_cost, customer_id, supplier_id on public.fm_orders
for each row execute function public.fm_post_new_order_to_ledger();

-- Every payment is posted to the same finance ledger, so dashboard and order balances reconcile.
create or replace function public.fm_post_order_payment_to_ledger()
returns trigger language plpgsql security definer set search_path=public as $$
declare o public.fm_orders%rowtype; cid uuid; k text; lbl text; cash text; bt text; bd text;
begin
  select * into o from public.fm_orders where id=new.order_id;
  if new.payment_type='customer_receipt' then
    cid:=o.customer_id; k:='company_receipt'; lbl:='Customer payment · '||o.order_no; cash:='in'; bt:='receivable'; bd:='decrease';
  elsif new.payment_type='supplier_payment' then
    cid:=o.supplier_id; k:='supplier_pay'; lbl:='Supplier payment · '||o.order_no; cash:='out'; bt:='payable'; bd:='decrease';
  else
    cid:=null; k:='expense'; lbl:='Order expense · '||o.order_no; cash:='out'; bt:='none'; bd:='none';
  end if;
  insert into public.fm_entries(label,entry_type,contact_id,amount,cash_direction,balance_type,balance_direction,entry_date,reference,notes,created_by)
  values(lbl,k,cid,new.amount,cash,bt,bd,new.payment_date,coalesce(new.reference,'')||' / '||new.id::text,coalesce(new.notes,'')||' · Method: '||new.method,new.created_by);
  return new;
end; $$;
drop trigger if exists fm_order_payment_ledger_insert on public.fm_order_payments;
create trigger fm_order_payment_ledger_insert after insert on public.fm_order_payments
for each row execute function public.fm_post_order_payment_to_ledger();

do $$ begin
 alter publication supabase_realtime add table public.fm_orders;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$ begin
 alter publication supabase_realtime add table public.fm_order_payments;
exception when duplicate_object then null; when undefined_object then null; end $$;

-- Enforce order payment limits in the database as well as in the interface.
-- Locking the order row serializes simultaneous payment submissions.
create or replace function public.fm_post_order_payment_to_ledger()
returns trigger language plpgsql security definer set search_path=public as $$
declare o public.fm_orders%rowtype; cid uuid; k text; lbl text; cash text; bt text; bd text;
  already_paid numeric(14,2);
begin
  select * into o from public.fm_orders where id=new.order_id for update;
  if not found then raise exception 'Order not found'; end if;
  if o.status not in ('confirmed','production','quality_check','dispatched','delivered') then raise exception 'Record customer or supplier payments only after the order is confirmed'; end if;
  if new.payment_type='customer_receipt' then
    select coalesce(sum(amount),0) into already_paid from public.fm_order_payments
      where order_id=new.order_id and payment_type='customer_receipt' and id<>new.id;
    if already_paid + new.amount > o.total_amount then raise exception 'Customer receipt exceeds the remaining order balance'; end if;
    cid:=o.customer_id; k:='company_receipt'; lbl:='Customer payment · '||o.order_no; cash:='in'; bt:='receivable'; bd:='decrease';
  elsif new.payment_type='supplier_payment' then
    select coalesce(sum(amount),0) into already_paid from public.fm_order_payments
      where order_id=new.order_id and payment_type='supplier_payment' and id<>new.id;
    if already_paid + new.amount > o.supplier_cost then raise exception 'Supplier payment exceeds the remaining supplier balance'; end if;
    cid:=o.supplier_id; k:='supplier_pay'; lbl:='Supplier payment · '||o.order_no; cash:='out'; bt:='payable'; bd:='decrease';
  else
    cid:=null; k:='expense'; lbl:='Order expense · '||o.order_no; cash:='out'; bt:='none'; bd:='none';
  end if;
  insert into public.fm_entries(label,entry_type,contact_id,amount,cash_direction,balance_type,balance_direction,entry_date,reference,notes,created_by)
  values(lbl,k,cid,new.amount,cash,bt,bd,new.payment_date,coalesce(new.reference,'')||' / '||new.id::text,coalesce(new.notes,'')||' · Method: '||new.method,new.created_by);
  return new;
end; $$;
