-- Josenga AI Command Centre: initial operational data schema
-- Apply through the Supabase SQL Editor after creating a Supabase project.
-- This migration creates the system-of-record tables and enables RLS.
-- Do not place API keys or service-role secrets in this repository.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'founder' check (role in ('founder','administrator','operator','reviewer','client')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  department_id uuid references public.departments(id) on delete set null,
  description text,
  status text not null default 'planned' check (status in ('planned','in_progress','on_hold','completed','cancelled')),
  priority text not null default 'medium' check (priority in ('low','medium','high','urgent')),
  start_date date,
  due_date date,
  owner_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.projects(id) on delete set null,
  department_id uuid references public.departments(id) on delete set null,
  title text not null,
  description text,
  status text not null default 'not_started' check (status in ('not_started','in_progress','blocked','awaiting_review','completed','cancelled')),
  priority text not null default 'medium' check (priority in ('low','medium','high','urgent')),
  assigned_to uuid references public.profiles(id) on delete set null,
  due_at timestamptz,
  completed_at timestamptz,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  entity_type text not null,
  entity_id uuid,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  source text not null default 'application',
  created_at timestamptz not null default now()
);

create table if not exists public.ai_runs (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references public.tasks(id) on delete set null,
  provider text not null,
  model text,
  purpose text not null,
  status text not null default 'queued' check (status in ('queued','running','succeeded','failed','cancelled')),
  input_summary text,
  output_summary text,
  usage jsonb not null default '{}'::jsonb,
  estimated_cost numeric(12,6),
  started_at timestamptz,
  finished_at timestamptz,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.research_sources (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.projects(id) on delete set null,
  title text not null,
  source_url text,
  publisher text,
  published_at date,
  accessed_at timestamptz not null default now(),
  notes text,
  verification_status text not null default 'unverified' check (verification_status in ('unverified','checked','rejected'))
);

create table if not exists public.qa_reviews (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references public.tasks(id) on delete set null,
  project_id uuid references public.projects(id) on delete set null,
  reviewer_id uuid references public.profiles(id) on delete set null,
  status text not null default 'pending' check (status in ('pending','passed','changes_required','rejected')),
  checklist jsonb not null default '[]'::jsonb,
  findings text,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  organisation text,
  email text,
  phone text,
  notes text,
  status text not null default 'prospect' check (status in ('prospect','active','inactive','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.opportunities (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  title text not null,
  stage text not null default 'identified' check (stage in ('identified','qualified','proposal','negotiation','won','lost')),
  estimated_value_zmw numeric(14,2),
  expected_close_date date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.quotations (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  opportunity_id uuid references public.opportunities(id) on delete set null,
  quote_number text unique,
  amount_zmw numeric(14,2) not null check (amount_zmw >= 0),
  status text not null default 'draft' check (status in ('draft','sent','accepted','rejected','expired')),
  issued_at date,
  valid_until date,
  created_at timestamptz not null default now()
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  invoice_number text not null unique,
  amount_zmw numeric(14,2) not null check (amount_zmw >= 0),
  status text not null default 'draft' check (status in ('draft','issued','partially_paid','paid','overdue','cancelled')),
  issued_at date,
  due_date date,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid references public.invoices(id) on delete set null,
  client_id uuid references public.clients(id) on delete set null,
  amount_zmw numeric(14,2) not null check (amount_zmw > 0),
  received_at timestamptz not null default now(),
  payment_method text,
  reference text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.daily_reports (
  id uuid primary key default gen_random_uuid(),
  report_date date not null unique,
  status text not null default 'draft' check (status in ('draft','reviewed','approved')),
  report_data jsonb not null default '{}'::jsonb,
  generated_at timestamptz,
  approved_by uuid references public.profiles(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.projects(id) on delete set null,
  task_id uuid references public.tasks(id) on delete set null,
  title text not null,
  storage_path text,
  document_type text,
  version text,
  approval_status text not null default 'working' check (approval_status in ('working','under_review','approved','archived')),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  event_type text not null,
  target_type text,
  target_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_tasks_status_due on public.tasks(status, due_at);
create index if not exists idx_tasks_project on public.tasks(project_id);
create index if not exists idx_projects_status on public.projects(status);
create index if not exists idx_activity_created on public.activity_logs(created_at desc);
create index if not exists idx_activity_entity on public.activity_logs(entity_type, entity_id);
create index if not exists idx_ai_runs_created on public.ai_runs(created_at desc);
create index if not exists idx_payments_received on public.payments(received_at desc);
create index if not exists idx_reports_date on public.daily_reports(report_date desc);

-- Enable row-level security on all application tables.
alter table public.profiles enable row level security;
alter table public.departments enable row level security;
alter table public.projects enable row level security;
alter table public.tasks enable row level security;
alter table public.activity_logs enable row level security;
alter table public.ai_runs enable row level security;
alter table public.research_sources enable row level security;
alter table public.qa_reviews enable row level security;
alter table public.clients enable row level security;
alter table public.opportunities enable row level security;
alter table public.quotations enable row level security;
alter table public.invoices enable row level security;
alter table public.payments enable row level security;
alter table public.daily_reports enable row level security;
alter table public.documents enable row level security;
alter table public.audit_logs enable row level security;

-- Founder-controlled initial access. Create the founder profile through the
-- Supabase SQL Editor using the authenticated user's UUID. No client-side
-- self-registration can grant the founder role.
create policy "profiles_self_read" on public.profiles
  for select to authenticated using (id = auth.uid());

-- Workspace access is granted only to a trusted founder/administrator profile.
-- Add narrower role-based policies before inviting operators or clients.
do $
declare t text;
begin
  foreach t in array array['departments','projects','tasks','activity_logs','ai_runs','research_sources','qa_reviews','clients','opportunities','quotations','invoices','payments','daily_reports','documents','audit_logs']
  loop
    execute format(
      'create policy "founder_admin_workspace_access" on public.%I for all to authenticated using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in (''founder'',''administrator''))) with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in (''founder'',''administrator'')))',
      t
    );
  end loop;
end $;

insert into public.departments (name, description) values
('AI Strategy','AI strategy, assessments and adoption'),
('Business Consultancy','Business transformation and advisory'),
('Digital Marketing','Marketing, copywriting and content'),
('Cybersecurity','SOC analysis and security reporting'),
('Research & Intelligence','Evidence and market research'),
('Publishing','Manuscript and publishing operations'),
('Josenga Studio','Faith-based video and ministry content'),
('Automation & Technology','Software, systems and automation')
on conflict (name) do nothing;
