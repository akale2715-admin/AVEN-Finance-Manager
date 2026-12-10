-- AVEN Finance OS: separate TDS and forecast-only receipt support.
-- Safe to apply to the existing finance database more than once.

alter table public.fm_entries
  add column if not exists tds_amount numeric(14,2) not null default 0
  check (tds_amount >= 0);

alter table public.fm_entries
  drop constraint if exists fm_entries_entry_type_check;

alter table public.fm_entries
  add constraint fm_entries_entry_type_check
  check (entry_type in (
    'borrow',
    'loan_repay',
    'supplier_bill',
    'supplier_pay',
    'company_invoice',
    'company_receipt',
    'unallocated_receipt',
    'expected_receipt',
    'income',
    'expense',
    'opening_due',
    'opening_receivable'
  ));
