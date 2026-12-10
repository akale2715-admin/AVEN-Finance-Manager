# AVEN Finance OS — Go-live checklist

Use this checklist before relying on the workspace for live business records.

## 1. Database activation

A dedicated Supabase project **AVEN Finance Manager** has been created:
- Project ref: `gqkvtmlvliewiirzyavg`
- URL: `https://gqkvtmlvliewiirzyavg.supabase.co`
- Region: Mumbai (ap-south-1)

The separate AVEN Production project was not modified. These migrations have been applied and verified on the new finance project, in order:

1. `supabase-setup.sql`
2. `supabase-orders-upgrade.sql`
3. `supabase-finance-team-access.sql`

All six finance tables have Row Level Security enabled. Current finance tables contain zero records; no opening balances have been seeded. Do not enter unverified historical balances.

```sql
select e.reference, e.label, c.name as contact, e.amount, e.entry_type,
       e.balance_type, e.balance_direction, e.entry_date
from public.fm_entries e
left join public.fm_contacts c on c.id = e.contact_id
where e.reference like 'AVEN-OPENING-2026-12-%'
order by e.reference;
```


## 2. Owner access

Atharva (`atharvakale.co@gmail.com`) is the sole current owner and only account with team-access administration. Siddhi is no longer an AVEN finance user and must not be re-added.

Confirm both can:
- View the finance overview, transactions, contacts, orders and team access.
- Create contacts and transactions.
- Create and update orders.
- Record customer receipts, supplier payments and order expenses.
- Export the ledger CSV.

## 3. Samuel's finance access

Samuel (`samuelvartti551@gmail.com`) is the finance lead / CFO. His active finance-CFO row is already present. He can manage finance records and orders, but cannot manage staff access or owner/security settings.

Confirm:
- Supabase Email OTP sign-in is enabled and Auth allows new users, or Samuel's Auth user is pre-created by a founder.
- Samuel can receive and verify the email OTP.
- His role label reads **Samuel · CFO**.
- He can view financial overview, transactions, contacts, orders and order payment history.
- He can add, edit and delete finance records, create and update orders, and record payments. He cannot grant/revoke access or change owner/security settings.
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

## 6. Hosting and authentication

The frontend uses the dedicated AVEN finance Supabase project and its publishable key. GitHub Actions deploys the static site from the repository root using `.github/workflows/static.yml`. The production hostname is `finance.avenbase.in`.

Confirm the Pages URL opens and set Supabase Authentication → URL Configuration:
- Site URL: `https://finance.avenbase.in`
- Redirect URL: `https://finance.avenbase.in/**`

Create/pre-authorise Auth users for both founder addresses before testing sign-in. Email OTP must be enabled and the email template must display the six-digit `{{ .Token }}` code. Add Samuel's exact email through Team access only after founders can sign in.


## 7. Custom domain activation

- GitHub Pages must have the custom domain set to `finance.avenbase.in` in repository Settings → Pages.
- At the DNS provider for `avenbase.in`, create a CNAME record: host/name `finance`, target `akale2715-admin.github.io`.
- Wait for DNS propagation, then enable GitHub Pages HTTPS after the domain verifies.
- In Supabase Authentication → URL Configuration, set Site URL to `https://finance.avenbase.in` and add `https://finance.avenbase.in/**` to Redirect URLs. Keep the GitHub Pages URL as a temporary redirect while cutover is being tested.
- Do not announce the custom address as live until DNS, Pages domain verification, HTTPS and OTP sign-in have all been tested.
