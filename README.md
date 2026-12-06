# AVEN Finance Manager

A private, role-based finance and order-management workspace for AVEN founders and authorised finance employees.

## Approved sign-in accounts

- Atharva: `atharvakale.co@gmail.com`
- Siddhi: `siddhitijare77@gmail.com`

These two addresses are founders with full access. Additional finance employees must be explicitly authorised by a founder using Team access and receive read-only permissions enforced by database Row Level Security.

## Technology

- HTML, CSS and JavaScript: mobile-first web application
- Supabase Auth: email OTP authentication
- Supabase Postgres + Row Level Security: shared financial records
- GitHub Pages: static website hosting

The website does not need a server-side build step. Finance employees are granted read-only access after the finance-team SQL migration is installed.

## GitHub Pages deployment

1. Open repository Settings → Pages.
2. Under Build and deployment, select Deploy from a branch.
3. Select branch `main` and folder `/ (root)`, then Save.
4. Wait for GitHub Pages to publish. The expected URL is `https://akale2715-admin.github.io/AVEN-Finance-Manager/` if GitHub Pages is available for this account/repository.
5. In Supabase Authentication → URL Configuration, set the Site URL to the published GitHub Pages URL and add that exact URL to Redirect URLs.
6. Do not delete the existing Netlify site until the GitHub Pages version has been tested with both founders.

## Supabase email OTP setup (required)

The app requests a six-digit code and verifies it using Supabase Auth. For numeric codes to arrive in email:

1. In Supabase Authentication → Providers → Email, keep Email provider enabled and set OTP length to 6 (where the setting is available).
2. In Authentication → Email Templates, make the sign-in template include the numeric token variable `{{ .Token }}`. The email must clearly show the code. A template containing only a magic-link button will not provide the code-entry experience used by this app.
3. Configure a trusted custom SMTP provider in Authentication → SMTP Settings if the default Supabase mail service rate limit is insufficient. Use a sender address on a domain you control and complete that provider's domain verification. Never put SMTP passwords or provider API secrets in this repository.
4. Use existing Auth users for the two founder accounts. The frontend uses `shouldCreateUser: false` and will not allow self-registration.
5. Test once with each founder address. Avoid repeated OTP requests because providers enforce rate limits.

The OTP is sent to the address entered for that sign-in attempt; Atharva receives his code at his account and Siddhi receives hers at her account. It does not send the same login code to both people.

## Database

The existing Supabase project is `aven-repayment-manager`:
- Project URL: `https://ifgmyqakaxjlqjdorrrs.supabase.co`

The existing tables are `fm_contacts` and `fm_entries`. The SQL file `supabase-setup.sql` documents the original schema and founder-only RLS policies. Do not rerun the opening-balance seed against a live database without checking the existing rows first. Do not create a new Supabase project or delete existing data.

## Security

- Only the Supabase publishable key is permitted in browser code.
- Never commit a service-role key, database password, SMTP password, private API key, UPI PIN or bank credentials.
- Keep Row Level Security enabled. Frontend email allow-listing is not a security boundary by itself; the database policies are essential.
- A public GitHub repository or GitHub Pages site does not make financial rows public when RLS and authentication are correctly configured, but it does expose the source code. Do not put secrets in source files.
- Test both accounts and verify that a third, unauthorised email cannot sign in or read/write data before relying on the system.

## Scope

This is a practical shared finance ledger, not audited accounting software or a bank feed. Verify balances against invoices, receipts, bank statements and lender confirmations. Back up/export records regularly.

## Order management upgrade (added 6 Dec 2026)

The order module requires the additional SQL migration in `supabase-orders-upgrade.sql`.
Run that file ONCE in the existing Supabase project SQL Editor. It creates:
- Orders and line items
- Customer receipts, supplier payments and order expenses
- Founder-only Row Level Security policies
- Automatic posting of order invoices, supplier bills and payments into the existing `fm_entries` ledger

Do not rerun `supabase-setup.sql` against an existing database. It contains legacy opening-balance seed rows. The upgrade file does not seed or overwrite any old financial records.

## Current limitations

- This is an operational order and cash ledger, not audited double-entry accounting software.
- Dashboard cash is net cash movement recorded in AVEN, not a live bank balance.
- Customer payments are entered after receipt; no live UPI/payment-gateway checkout is connected yet. Gateway activation requires AVEN's verified merchant account and private credentials configured server-side. Never paste those credentials into GitHub or ChatGPT.
- Verify all balances against bank statements, invoices, supplier confirmations and receipts.
