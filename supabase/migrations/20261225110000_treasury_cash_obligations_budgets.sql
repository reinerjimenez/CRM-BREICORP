create table public.finance_accounts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  name text not null,
  account_type text not null check (account_type in ('cash', 'bank')),
  currency_code text not null default 'PEN' check (currency_code ~ '^[A-Z]{3}$'),
  opening_balance numeric(18,2) not null default 0 check (opening_balance >= 0),
  current_balance numeric(18,2) not null default 0 check (current_balance >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(company_id, name)
);

create table public.finance_categories (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  name text not null,
  flow_type text not null check (flow_type in ('income', 'expense', 'both')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(company_id, name)
);

create table public.finance_operations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  idempotency_key uuid not null,
  operation_type text not null check (operation_type in ('income', 'expense', 'transfer')),
  account_id uuid not null references public.finance_accounts(id) on delete restrict,
  destination_account_id uuid references public.finance_accounts(id) on delete restrict,
  category_id uuid references public.finance_categories(id) on delete restrict,
  amount numeric(18,2) not null check (amount > 0),
  external_reference text,
  occurred_at timestamptz not null default now(),
  actor_id uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(company_id, idempotency_key),
  check ((operation_type = 'transfer') = (destination_account_id is not null)),
  check ((operation_type = 'transfer') = (category_id is null))
);
create index finance_operations_company_date_idx on public.finance_operations(company_id, occurred_at desc, id desc);

create table public.financial_movements (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  operation_id uuid not null references public.finance_operations(id) on delete restrict,
  account_id uuid not null references public.finance_accounts(id) on delete restrict,
  category_id uuid references public.finance_categories(id) on delete restrict,
  movement_type text not null check (movement_type in ('income', 'expense', 'transfer')),
  amount_signed numeric(18,2) not null check (amount_signed <> 0),
  created_at timestamptz not null default now()
);
create unique index financial_movement_operation_account_uq on public.financial_movements(operation_id, account_id);

create table public.finance_obligations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  obligation_type text not null check (obligation_type in ('receivable', 'payable')),
  description text not null check (length(trim(description)) between 2 and 180),
  counterparty text not null check (length(trim(counterparty)) between 2 and 180),
  total_amount numeric(18,2) not null check (total_amount > 0),
  due_date date,
  source_type text,
  source_id uuid,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check ((source_type is null) = (source_id is null))
);

create table public.obligation_allocations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  obligation_id uuid not null references public.finance_obligations(id) on delete restrict,
  operation_id uuid not null references public.finance_operations(id) on delete restrict,
  amount numeric(18,2) not null check (amount > 0),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(obligation_id, operation_id)
);

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  name text not null,
  version integer not null check (version > 0),
  starts_on date not null,
  ends_on date not null,
  status text not null default 'draft' check (status in ('draft', 'active', 'closed')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (ends_on >= starts_on),
  unique(company_id, name, version)
);

create table public.budget_lines (
  id uuid primary key default gen_random_uuid(),
  budget_id uuid not null references public.budgets(id) on delete restrict,
  company_id uuid not null references public.companies(id) on delete restrict,
  category_id uuid not null references public.finance_categories(id) on delete restrict,
  planned_amount numeric(18,2) not null check (planned_amount >= 0),
  unique(budget_id, category_id)
);

create function public.record_finance_operation(p_idempotency_key uuid, p_company_id uuid, p_account_id uuid, p_operation_type text, p_amount numeric, p_category_id uuid default null, p_destination_account_id uuid default null, p_external_reference text default null, p_occurred_at timestamptz default now())
returns uuid language plpgsql security definer set search_path = '' as $$
declare current_actor uuid := (select auth.uid()); operation_id uuid; existing public.finance_operations%rowtype;
  account_row public.finance_accounts%rowtype; destination_row public.finance_accounts%rowtype; delta numeric(18,2);
begin
  if current_actor is null or not public.has_permission('finance.write', p_company_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount, 2) or p_operation_type not in ('income', 'expense', 'transfer') then raise exception 'invalid operation' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_company_id::text || p_idempotency_key::text, 0));
  select * into existing from public.finance_operations where company_id = p_company_id and idempotency_key = p_idempotency_key;
  if found then
    if existing.account_id <> p_account_id or existing.operation_type <> p_operation_type or existing.amount <> p_amount or existing.category_id is distinct from p_category_id or existing.destination_account_id is distinct from p_destination_account_id then raise exception 'idempotency conflict' using errcode = '23505'; end if;
    return existing.id;
  end if;
  if p_operation_type = 'transfer' then
    perform 1 from public.finance_accounts where id in (p_account_id, p_destination_account_id) order by id for update;
  end if;
  select * into account_row from public.finance_accounts where id = p_account_id and company_id = p_company_id and active for update;
  if not found then raise exception 'account unavailable' using errcode = '23503'; end if;
  if p_operation_type = 'transfer' then
    select * into destination_row from public.finance_accounts where id = p_destination_account_id and company_id = p_company_id and active and currency_code = account_row.currency_code for update;
    if not found or p_destination_account_id = p_account_id or p_category_id is not null then raise exception 'invalid transfer' using errcode = '23503'; end if;
  else
    if p_destination_account_id is not null or p_category_id is null or not exists (select 1 from public.finance_categories c where c.id = p_category_id and c.company_id = p_company_id and c.active and c.flow_type in (p_operation_type, 'both')) then raise exception 'invalid category' using errcode = '23503'; end if;
  end if;
  delta := case when p_operation_type = 'income' then p_amount else -p_amount end;
  if p_operation_type <> 'income' and account_row.current_balance < p_amount then raise exception 'insufficient funds' using errcode = '22003'; end if;
  insert into public.finance_operations(company_id, idempotency_key, operation_type, account_id, destination_account_id, category_id, amount, external_reference, occurred_at, actor_id)
  values (p_company_id, p_idempotency_key, p_operation_type, p_account_id, p_destination_account_id, p_category_id, p_amount, nullif(trim(p_external_reference), ''), p_occurred_at, current_actor)
  on conflict (company_id, idempotency_key) do nothing returning id into operation_id;
  if operation_id is null then
    select * into existing from public.finance_operations where company_id = p_company_id and idempotency_key = p_idempotency_key;
    if existing.account_id <> p_account_id or existing.operation_type <> p_operation_type or existing.amount <> p_amount or existing.category_id is distinct from p_category_id or existing.destination_account_id is distinct from p_destination_account_id then raise exception 'idempotency conflict' using errcode = '23505'; end if;
    return existing.id;
  end if;
  update public.finance_accounts set current_balance = current_balance + delta where id = p_account_id;
  insert into public.financial_movements(company_id, operation_id, account_id, category_id, movement_type, amount_signed)
  values (p_company_id, operation_id, p_account_id, p_category_id, p_operation_type, delta);
  if p_operation_type = 'transfer' then
    update public.finance_accounts set current_balance = current_balance + p_amount where id = destination_row.id;
    insert into public.financial_movements(company_id, operation_id, account_id, movement_type, amount_signed)
    values (p_company_id, operation_id, destination_row.id, 'transfer', p_amount);
  end if;
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values (current_actor, 'finance.operation.posted', 'finance_operation', operation_id::text, p_company_id, jsonb_build_object('type', p_operation_type, 'amount', p_amount));
  return operation_id;
end;
$$;
revoke all on function public.record_finance_operation(uuid, uuid, uuid, text, numeric, uuid, uuid, text, timestamptz) from public, anon;
grant execute on function public.record_finance_operation(uuid, uuid, uuid, text, numeric, uuid, uuid, text, timestamptz) to authenticated;

create function public.allocate_obligation(p_obligation_id uuid, p_operation_id uuid, p_amount numeric)
returns uuid language plpgsql security definer set search_path = '' as $$
declare current_actor uuid := (select auth.uid()); obligation public.finance_obligations%rowtype; operation public.finance_operations%rowtype; already_allocated numeric(18,2); operation_allocated numeric(18,2); allocation_id uuid;
begin
  select * into obligation from public.finance_obligations where id = p_obligation_id for update;
  select * into operation from public.finance_operations where id = p_operation_id;
  if current_actor is null or not found or operation.company_id <> obligation.company_id or not public.has_permission('finance.write', obligation.company_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if (obligation.obligation_type = 'receivable' and operation.operation_type <> 'income') or (obligation.obligation_type = 'payable' and operation.operation_type <> 'expense') then raise exception 'movement type mismatch' using errcode = '22023'; end if;
  select coalesce(sum(amount), 0) into already_allocated from public.obligation_allocations where obligation_id = p_obligation_id;
  select coalesce(sum(amount), 0) into operation_allocated from public.obligation_allocations where operation_id = p_operation_id;
  if p_amount <= 0 or already_allocated + p_amount > obligation.total_amount or operation_allocated + p_amount > operation.amount then raise exception 'allocation exceeds available amount' using errcode = '22003'; end if;
  insert into public.obligation_allocations(company_id, obligation_id, operation_id, amount, created_by)
  values (obligation.company_id, p_obligation_id, p_operation_id, p_amount, current_actor) returning id into allocation_id;
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values (current_actor, 'finance.obligation.allocated', 'obligation', p_obligation_id::text, obligation.company_id, jsonb_build_object('amount', p_amount, 'operation_id', p_operation_id));
  return allocation_id;
end;
$$;
revoke all on function public.allocate_obligation(uuid, uuid, numeric) from public, anon;
grant execute on function public.allocate_obligation(uuid, uuid, numeric) to authenticated;

alter table public.finance_accounts enable row level security;
alter table public.finance_categories enable row level security;
alter table public.finance_operations enable row level security;
alter table public.financial_movements enable row level security;
alter table public.finance_obligations enable row level security;
alter table public.obligation_allocations enable row level security;
alter table public.budgets enable row level security;
alter table public.budget_lines enable row level security;
revoke all on public.finance_accounts, public.finance_categories, public.finance_operations, public.financial_movements, public.finance_obligations, public.obligation_allocations, public.budgets, public.budget_lines from anon, authenticated;
grant select on public.finance_accounts, public.finance_categories, public.finance_operations, public.financial_movements, public.finance_obligations, public.obligation_allocations, public.budgets, public.budget_lines to authenticated;
create policy finance_accounts_read on public.finance_accounts for select to authenticated using (public.has_permission('finance.read', company_id));
create policy finance_categories_read on public.finance_categories for select to authenticated using (public.has_permission('finance.read', company_id));
create policy finance_operations_read on public.finance_operations for select to authenticated using (public.has_permission('finance.read', company_id));
create policy financial_movements_read on public.financial_movements for select to authenticated using (public.has_permission('finance.read', company_id));
create policy finance_obligations_read on public.finance_obligations for select to authenticated using (public.has_permission('finance.read', company_id));
create policy obligation_allocations_read on public.obligation_allocations for select to authenticated using (public.has_permission('finance.read', company_id));
create policy budgets_read on public.budgets for select to authenticated using (public.has_permission('finance.read', company_id));
create policy budget_lines_read on public.budget_lines for select to authenticated using (public.has_permission('finance.read', company_id));
