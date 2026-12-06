# AVEN Finance Manager — Go-live checklist

Use this checklist before relying on the workspace for live business records.

## 1. Database activation

The existing Supabase project already contains the original finance tables. Do not rerun `supabase-setup.sql` against the live project.

In the existing project's SQL Editor, run these files in order:

1. `supabase-orders-upgrade.sql`
2. `supabase-finance-team-access.sql`

The migrations add order tracking, order-to-ledger posting, payment limits, and finance-employee read-only access. They have been committed to GitHub but have not been executed against the live Supabase database by the repository maintainer.

The current `supabase-setup.sql` no longer seeds old liabilities. However, if an earlier version of that setup was run on the live project, inspect for legacy opening-balance rows before trusting dashboard totals. The old seed used references beginning with `AVEN-OPENING-2026-12-`. Review them against current balances and later payments; do not delete or reverse them blindly.

```sql
select e.reference, e.label, c.name as contact, e.amount, e.entry_type,
       e.balance_type, e.balance_direction, e.entry_date
from public.fm_entries e
left join public.fm_contacts c on c.id = e.contact_id
where e.reference like 'AVEN-OPENING-2026-12-%'
order by e.reference;
```


## 2. Founder access

Sign in separately with each founder account:

- Atharva — `atharvakale.co@gmail.com`
- Siddhi — `siddhitijare77@gmail.com`

Confirm both can:
- View the finance overview, transactions, contacts, orders and team access.
- Create contacts and transactions.
- Create and update orders.
- Record customer receipts, supplier payments and order expenses.
- Export the ledger CSV.

## 3. Samuel's finance access

A founder must enter Samuel's actual work email in **Team access**. The employee name field defaults to Samuel.

Confirm:
- Supabase Email OTP sign-in is enabled and Auth allows new users, or Samuel's Auth user is pre-created by a founder.
- Samuel can receive and verify the email OTP.
- His role label reads **Samuel · Read only**.
- He can view financial overview, transactions, contacts, orders and order payment history.
- He cannot add contacts, add transactions, create orders, record payments, change order status, grant access or revoke access.
- Attempts to write directly through the database API are rejected by Row Level Security.
- A founder can revoke his access and Samuel loses access after his session refreshes or signs in again.

Do not guess or invent Samuel's email address.

## 4. Order and ledger test

Use a clearly marked test order only if you are comfortable creating test records in the live database; otherwise test in a separate Supabase project first.

Verify:
- Enquiry and quotation orders do not post receivables or payables.
- Confirming an order posts the customer invoice and supplier bill once.
- Recording a customer receipt reduces the receivable and increases recorded cash movement.
- Recording a supplier payment reduces the payable and decreases recorded cash movement.
- Customer receipts cannot exceed the order value.
- Supplier payments cannot exceed the recorded supplier cost.
- A confirmed order cannot be cancelled directly; a separate approved adjustment process is needed.

## 5. Financial controls and limitations

- Dashboard cash is recorded net cash movement, not a live bank balance.
- P&L is an operational estimate: company invoices and other income less supplier bills and recorded expenses. It is not audited accounting.
- Record only money actually received or paid as cash movement.
- Reconcile records against bank statements, supplier bills, invoices and payment references.
- Keep CSV exports and source documents as supporting evidence.
- Live UPI checkout and bank feeds are not connected.

## 6. Hosting

GitHub Actions deploys the static site from the repository root using `.github/workflows/static.yml`. Confirm the Pages URL opens and the Supabase Auth Site URL and Redirect URLs match it before sharing the app with Samuel.
