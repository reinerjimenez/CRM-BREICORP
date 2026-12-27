create table public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  ruc text unique,
  currency_code text not null default 'PEN' check (currency_code ~ '^[A-Z]{3}$'),
  status text not null default 'active' check (status in ('active', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.departments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  name text not null,
  status text not null default 'active' check (status in ('active', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, name)
);

create index departments_company_id_idx on public.departments (company_id);

alter table public.companies enable row level security;
alter table public.departments enable row level security;

revoke all on public.companies, public.departments from anon, authenticated;
