# AVEN Finance OS — Product Architecture

## Product direction

Build an original, integrated financial operating system for AVEN, combining the strongest product principles of:
- Ramp: spend controls, payables, receivables, approvals, automation and role-based access.
- Mercury: clear cash and banking views, polished interaction design and intuitive money movement.
- Stripe: precise transaction data, payment lifecycle visibility, reporting and developer-friendly integrations.
- Oracle NetSuite: accounting depth, chart of accounts, general ledger, period close, auditability and scalable controls.
- Xero: practical small-business bookkeeping, bank reconciliation, invoicing, bills and approachable reports.

Do not copy any brand's interface or assets. Create a distinctive AVEN design system.

## Design principles

- Premium, modern, editorial finance aesthetic; dark graphite foundation with restrained AVEN lime accents and excellent light/dark accessibility.
- Clear information hierarchy, excellent typography, generous spacing, compact data-dense tables where useful.
- Responsive desktop, tablet and mobile experiences.
- Fast global search, filters, saved views, contextual actions, keyboard accessibility and useful empty/loading/error states.
- Never fabricate balances, bank connectivity, automation results or financial health indicators.

## Product modules

1. Executive overview: cash position, available cash (only when verified), receivables, payables, net movement, revenue, expenses, gross margin, net profit, overdue items, upcoming obligations and cash runway/forecast.
2. General ledger: double-entry journal, chart of accounts, journal entries, account balances, trial balance, period locks and corrections/reversals.
3. Banking and cash: multiple bank/cash accounts, statement imports, transaction matching, reconciliation status and transfer records. Live feeds only through supported, authorised bank integrations.
4. Accounts receivable: customer directory, estimates/quotations, invoices, credit notes, payment allocation, ageing, reminders and collection history.
5. Accounts payable: supplier directory, bills, due dates, partial payments, payment batches, approvals and ageing.
6. Expense management: expense capture, receipt/document attachments, categories, tax treatment, reimbursements, recurring expenses and policy flags.
7. Order/project profitability: customer order lifecycle, supplier costs, production/printing/shipping/other costs, deposits, milestones, delivery and realised vs estimated margin. AVEN is primarily made-to-order; do not assume inventory unless enabled later.
8. Borrowings and obligations: lender register, principal, interest, dates, instalments, repayments, outstanding principal and liability classification. Borrowed money is never revenue.
9. Budgets and forecasting: monthly budgets, actual-vs-budget, committed spend, expected collections, scenario planning and cash forecast with clearly stated assumptions.
10. Tax and compliance: configurable India-first GST/TDS fields and reports, invoice metadata, tax-period exports and accountant review. Do not present generated estimates as filed returns or tax advice.
11. Reporting and close: P&L, balance sheet, cash-flow statement, trial balance, receivable/payable ageing, order profitability, tax summaries, period close checklist and CSV/PDF exports.
12. Team, approvals and audit: role-based access, maker/checker workflows for sensitive payments, immutable audit trail, session/access controls and data export.

## Roles and governance

- Founder/owner (Atharva): full access, including team access, security settings and role assignment.
- CFO (Samuel): full create/read/update/delete and operational control over finance data, transactions, contacts, orders, bills, invoices, payments, reconciliation, budgets and reports. CFO must not be able to grant/revoke staff access, change owner privileges or bypass audit controls.
- Future finance staff: configurable least-privilege roles, such as data entry, AP/AR clerk, approver, accountant and read-only auditor.
- Record actor, timestamp, old/new values, reason and source reference for every material change. Prefer reversal/adjustment over destructive deletion once a transaction is posted.

## Financial correctness and security requirements

- Use a proper double-entry accounting model before describing the platform as full accounting software.
- Use decimal/numeric money types, not floating-point arithmetic, and store currency explicitly (INR default; support additional currencies only with exchange-rate and base-currency treatment).
- Separate cash movement from accrual recognition; distinguish invoice value, payment received, balance due, and bank-confirmed balance.
- Prevent duplicate postings with idempotency keys and unique source references.
- Validate payment allocations and prevent overpayment unless explicitly recorded as an advance/credit.
- Use database constraints, transactions, Row Level Security and server-side authorization. UI hiding is not security.
- Preserve audit evidence and soft-delete/void posted records with linked reversals.
- Back up data and test migrations, RLS, calculations and workflows before production release.
- Never expose service-role keys or banking credentials in browser code or repository files.

## Delivery roadmap

### Phase 0 — Baseline and controls
Audit existing schema, policies, authentication, data, workflows and deployment. Confirm founder and CFO access against the live database. Preserve existing verified records; do not seed assumed opening balances.

### Phase 1 — Product shell and experience
Create responsive navigation, dashboard shell, design system, global search, notifications, user menu, consistent forms/tables, mobile layouts and clear role-aware actions.

### Phase 2 — Reliable accounting core
Implement chart of accounts, journal headers/lines, balanced posting engine, source-document links, audit log, opening-balance workflow and core financial statements. Migrate existing operational ledger carefully with reconciliation.

### Phase 3 — Finance operations
Build customer invoicing/collections, supplier bills/payments, expense capture, receipts, order/project costing, borrowings and payment allocations.

### Phase 4 — Controls and intelligence
Add approvals, budgets, cash forecasting, ageing, alerts, recurring entries, reconciliation assistance and CFO reporting.

### Phase 5 — Integrations and scale
Add authorised bank/payment integrations, GST/TDS exports, accounting integrations, multi-currency and multi-entity support when AVEN's needs and eligibility justify them.

## Release gates

Do not call a module complete until:
- Its end-to-end workflow works on desktop and mobile.
- Database permissions are tested for founder, CFO and unauthorised users.
- Calculations reconcile against test fixtures and manual checks.
- Audit history is verified.
- Error, empty, loading and retry states work.
- A migration/rollback and backup plan exists.
- Deployment succeeds and the live URL is smoke-tested.

## Current implementation status (baseline note)

The existing AVEN Finance Manager is an early operational ledger/order application, not yet a full double-entry accounting or enterprise ERP system. The current frontend redesign is a visual foundation only. Existing data tables and workflows must be audited and extended incrementally; the roadmap above describes target scope, not already-delivered features.
