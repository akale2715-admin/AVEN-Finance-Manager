# AVEN Finance Manager

Private, standalone finance workspace for AVEN.

- Atharva Kale — Founder
- Siddhi Tijare — Co-founder
- Both have equal access to the shared workspace.
- Only the two founder email addresses are authorised to sign in. Other parties are contacts only.

## Current deployment setup

This repository is the standalone application source. It is separate from the AVEN public website repository.

Supabase project already configured by the founders:
- Project: aven-repayment-manager
- URL: https://ifgmyqakaxjlqjdorrrs.supabase.co

The database schema and founder accounts were already created in that project. Do not create a second Supabase project or rerun SQL unless specifically instructed. The SQL file is retained here for reproducibility and review.

## Netlify deployment

1. Import this private GitHub repository into a NEW Netlify site.
2. Branch: main
3. Build command: leave blank
4. Publish directory: . (repository root)
5. After the first deployment, copy the new Netlify URL.
6. In Supabase Authentication > URL Configuration, set the Site URL to the new Netlify URL and add the same URL to Redirect URLs.
7. Test sign-in separately with both founder accounts.

## Security

- Frontend uses only the Supabase publishable key.
- Never add a service-role key, database password, UPI PIN, or bank credentials to this repository.
- Database Row Level Security must remain enabled and restrict records to the two approved founder emails.
- Repository visibility should remain Private.

## Scope and limitations

This is a practical cash-flow and payable/receivable tracking ledger, not audited accounting software and not a bank feed. Verify all balances against invoices, receipts, bank statements and lender confirmations. Before production use, verify the RLS policies and test both accounts.
