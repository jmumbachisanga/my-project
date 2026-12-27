# JOSENGA One-Company OS

AI-powered operating system for a one-person company: Command Center, Leads & Sales, Clients, Jobs, Invoices & Cash, Marketing, and AI Business Advisor.

## Revenue model
- Starter: $99/month
- Growth: $299/month
- Business: $999–$2,000/month
- Pilot implementation target: $1,500 setup + $500/month

## Core flow
Lead → Quote → Job → Invoice → Payment → Reconcile → Profit

## AI operating rule
AI prepares and verifies. Owner approves sensitive actions. The system records the decision and result.

## Current release
Static-first MVP with browser-local data storage and a ChatGPT handoff workflow. No API keys are stored in the client.


## Josenga Command Centre implementation

### Stage 1 — system activity data
The initial PostgreSQL schema is in `supabase/migrations/001_initial_schema.sql`. It defines departments, projects, tasks, activity history, AI execution logs, research sources, QA reviews, clients, opportunities, quotations, invoices, payments, daily reports, documents and audit logs.

**Provisioning is still required:** create a Supabase project, run the migration in its SQL Editor, create the founder's Auth account, then insert a matching profile row from the SQL Editor. The migration has not been executed against a live Supabase instance from this repository.

Example founder profile setup (replace the UUID with the founder Auth user's actual UUID):
```sql
insert into public.profiles (id, display_name, role)
values ('YOUR-AUTH-USER-UUID', 'Josenga Founder', 'founder');
```

### Security and access
- Row-level security is enabled.
- Only users with a trusted founder/administrator profile receive workspace access under the initial policies.
- Do not add team/client accounts until role-specific policies are designed and tested.
- Keep all service-role keys and provider API keys in deployment secrets, never in Git or browser code.

### Stage 2 — AI integrations
After the database is provisioned and verified, implement server-side provider adapters. OpenAI is the first provider; additional providers are added through the same adapter contract. Record provider, model, purpose, status, usage and estimated cost in `ai_runs`.

### Stage 3 — automated reporting
After live data and AI execution logging are verified, implement scheduled daily, weekly and monthly reports from database records. Generated reports remain drafts until human approval.

### Required deployment secrets
See `.env.example`. Values must be configured in the hosting provider's secret manager, not committed to this repository.
