create table public.accounting_taxpayers (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  taxpayer_id text not null check (taxpayer_id ~ '^[0-9]{11}$'),
  legal_name text not null check (length(trim(legal_name)) between 2 and 180),
  is_internal boolean not null default true,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (company_id, taxpayer_id),
  unique (id, company_id, taxpayer_id)
);

create table public.accounting_chart_versions (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  version text not null check (length(trim(version)) between 1 and 40),
  source_reference text not null,
  valid_from date not null,
  valid_until date,
  status text not null default 'draft' check (status in ('draft','active','retired')),
  created_at timestamptz not null default now(),
  check (valid_until is null or valid_until >= valid_from),
  unique (taxpayer_id, version)
);

create table public.accounting_accounts (
  id uuid primary key default gen_random_uuid(),
  chart_version_id uuid not null references public.accounting_chart_versions(id) on delete restrict,
  code text not null check (code ~ '^[0-9]{2,10}$'),
  name text not null check (length(trim(name)) between 2 and 180),
  account_type text not null check (account_type in ('asset','liability','equity','income','expense')),
  allows_posting boolean not null default true,
  active boolean not null default true,
  unique (chart_version_id, code)
);

create table public.accounting_periods (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  starts_on date not null,
  ends_on date not null,
  status text not null default 'open' check (status in ('open','closed')),
  closed_at timestamptz,
  closed_by uuid references public.profiles(id) on delete restrict,
  check (ends_on >= starts_on),
  check ((status = 'closed') = (closed_at is not null)),
  unique (taxpayer_id, starts_on, ends_on)
);

create table public.accounting_journal_entries (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  period_id uuid not null references public.accounting_periods(id) on delete restrict,
  entry_date date not null,
  memo text not null check (length(trim(memo)) between 2 and 240),
  status text not null default 'draft' check (status in ('draft','posted','reversed')),
  source_type text not null,
  source_id text not null,
  idempotency_key uuid not null,
  created_by uuid not null references public.profiles(id) on delete restrict,
  posted_at timestamptz,
  created_at timestamptz not null default now(),
  unique (taxpayer_id, source_type, source_id),
  unique (taxpayer_id, idempotency_key)
);
create index accounting_journal_period_date_idx on public.accounting_journal_entries(period_id, entry_date, id);

create table public.accounting_journal_lines (
  id uuid primary key default gen_random_uuid(),
  journal_entry_id uuid not null references public.accounting_journal_entries(id) on delete restrict,
  account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  description text not null check (length(trim(description)) between 2 and 180),
  debit numeric(18,2) not null default 0 check (debit >= 0),
  credit numeric(18,2) not null default 0 check (credit >= 0),
  check ((debit > 0) <> (credit > 0))
);
create index accounting_journal_lines_entry_idx on public.accounting_journal_lines(journal_entry_id);

create table public.accounting_event_mappings (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  event_type text not null check (event_type in ('finance.income','finance.expense')),
  category_id uuid references public.finance_categories(id) on delete restrict,
  counterpart_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  category_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (taxpayer_id, event_type, category_id)
);

create table public.accounting_fixed_assets (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  name text not null check (length(trim(name)) between 2 and 180),
  acquired_on date not null,
  placed_in_service_on date not null,
  cost numeric(18,2) not null check (cost > 0),
  residual_value numeric(18,2) not null default 0 check (residual_value >= 0 and residual_value <= cost),
  useful_life_months integer not null check (useful_life_months between 1 and 1200),
  accumulated_depreciation numeric(18,2) not null default 0 check (accumulated_depreciation >= 0),
  asset_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  expense_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  accumulated_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  check (placed_in_service_on >= acquired_on),
  check (accumulated_depreciation <= cost - residual_value)
);

create function public.post_finance_operation(p_taxpayer uuid, p_operation uuid, p_period uuid, p_idempotency_key uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); op public.finance_operations%rowtype; taxpayer public.accounting_taxpayers%rowtype;
  period public.accounting_periods%rowtype; mapping public.accounting_event_mappings%rowtype; chart uuid;
  entry uuid; event_name text; total_debit numeric(18,2); total_credit numeric(18,2);
begin
  if actor is null then raise exception 'not authorized' using errcode = '42501'; end if;
  if coalesce((select auth.jwt() ->> 'aal'), 'aal1') <> 'aal2' then raise exception 'MFA required' using errcode = '42501'; end if;
  select * into taxpayer from public.accounting_taxpayers where id = p_taxpayer and active;
  if not found or not public.has_permission('accounting.write', taxpayer.company_id, taxpayer.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into op from public.finance_operations where id = p_operation and company_id = taxpayer.company_id;
  if not found or op.operation_type not in ('income','expense') then raise exception 'operation unavailable' using errcode = '22023'; end if;
  select * into period from public.accounting_periods where id = p_period and taxpayer_id = taxpayer.id for update;
  if not found or period.status <> 'open' or op.occurred_at::date not between period.starts_on and period.ends_on then raise exception 'period closed or date outside period' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_taxpayer::text || ':finance_operation:' || p_operation::text, 0));
  select id into chart from public.accounting_chart_versions where taxpayer_id = taxpayer.id and status = 'active' and op.occurred_at::date between valid_from and coalesce(valid_until, 'infinity'::date) order by valid_from desc limit 1;
  if chart is null then raise exception 'active chart missing' using errcode = '23503'; end if;
  event_name := 'finance.' || op.operation_type;
  select * into mapping from public.accounting_event_mappings where taxpayer_id = taxpayer.id and event_type = event_name and active and (category_id = op.category_id or category_id is null) order by (category_id is not null) desc limit 1;
  if not found then raise exception 'accounting mapping missing' using errcode = '23503'; end if;
  if not exists (select 1 from public.accounting_accounts where id in (mapping.counterpart_account_id, mapping.category_account_id) and chart_version_id = chart and active and allows_posting) then raise exception 'mapped account unavailable' using errcode = '23503'; end if;
  select id into entry from public.accounting_journal_entries where taxpayer_id = taxpayer.id and source_type = 'finance_operation' and source_id = op.id::text;
  if entry is not null then return entry; end if;
  insert into public.accounting_journal_entries(taxpayer_id, period_id, entry_date, memo, status, source_type, source_id, idempotency_key, created_by, posted_at)
  values (taxpayer.id, period.id, op.occurred_at::date, 'Operación de tesorería ' || op.operation_type, 'posted', 'finance_operation', op.id::text, p_idempotency_key, actor, now()) returning id into entry;
  if op.operation_type = 'expense' then
    insert into public.accounting_journal_lines(journal_entry_id, account_id, description, debit, credit) values
      (entry, mapping.category_account_id, 'Gasto contabilizado', op.amount, 0), (entry, mapping.counterpart_account_id, 'Salida de fondos', 0, op.amount);
  else
    insert into public.accounting_journal_lines(journal_entry_id, account_id, description, debit, credit) values
      (entry, mapping.counterpart_account_id, 'Ingreso recibido', op.amount, 0), (entry, mapping.category_account_id, 'Ingreso contabilizado', 0, op.amount);
  end if;
  select coalesce(sum(debit),0), coalesce(sum(credit),0) into total_debit, total_credit from public.accounting_journal_lines where journal_entry_id = entry;
  if total_debit <> total_credit then raise exception 'unbalanced journal' using errcode = '23514'; end if;
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values (actor, 'accounting.entry.posted', 'journal_entry', entry::text, taxpayer.company_id, jsonb_build_object('taxpayer_id', taxpayer.taxpayer_id, 'source_type', 'finance_operation', 'source_id', op.id));
  return entry;
end;
$$;
revoke all on function public.post_finance_operation(uuid, uuid, uuid, uuid) from public, anon;
grant execute on function public.post_finance_operation(uuid, uuid, uuid, uuid) to authenticated;

create function public.prepare_fixed_asset_depreciation(p_taxpayer uuid, p_asset uuid, p_period uuid, p_idempotency_key uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); taxpayer public.accounting_taxpayers%rowtype; asset public.accounting_fixed_assets%rowtype;
  period public.accounting_periods%rowtype; entry uuid; dep_amount numeric(18,2); months_elapsed integer;
begin
  if actor is null then raise exception 'not authorized' using errcode = '42501'; end if;
  if coalesce((select auth.jwt() ->> 'aal'), 'aal1') <> 'aal2' then raise exception 'MFA required' using errcode = '42501'; end if;
  select * into taxpayer from public.accounting_taxpayers where id = p_taxpayer and active;
  if not found or not public.has_permission('accounting.write', taxpayer.company_id, taxpayer.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into asset from public.accounting_fixed_assets where id = p_asset and taxpayer_id = taxpayer.id and active;
  if not found then raise exception 'asset unavailable' using errcode = '23503'; end if;
  select * into period from public.accounting_periods where id = p_period and taxpayer_id = taxpayer.id for update;
  if not found or period.status <> 'open' then raise exception 'period closed' using errcode = '22023'; end if;
  if period.starts_on < asset.placed_in_service_on then raise exception 'asset not in service' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_taxpayer::text || ':fixed_asset_depreciation:' || p_asset::text || ':' || period.starts_on::text, 0));
  select id into entry from public.accounting_journal_entries where taxpayer_id = taxpayer.id and source_type = 'fixed_asset_depreciation' and source_id = asset.id::text || ':' || period.starts_on::text;
  if entry is not null then return entry; end if;
  months_elapsed := ((extract(year from age(period.ends_on, asset.placed_in_service_on))::integer * 12) + extract(month from age(period.ends_on, asset.placed_in_service_on))::integer) + 1;
  dep_amount := least(round((asset.cost - asset.residual_value) / asset.useful_life_months, 2), asset.cost - asset.residual_value - asset.accumulated_depreciation);
  if months_elapsed < 1 or dep_amount <= 0 then raise exception 'no depreciation due' using errcode = '22023'; end if;
  insert into public.accounting_journal_entries(taxpayer_id, period_id, entry_date, memo, status, source_type, source_id, idempotency_key, created_by)
  values (taxpayer.id, period.id, period.ends_on, 'Depreciación: ' || asset.name, 'draft', 'fixed_asset_depreciation', asset.id::text || ':' || period.starts_on::text, p_idempotency_key, actor) returning id into entry;
  insert into public.accounting_journal_lines(journal_entry_id, account_id, description, debit, credit) values
    (entry, asset.expense_account_id, 'Gasto por depreciación del periodo', dep_amount, 0),
    (entry, asset.accumulated_account_id, 'Depreciación acumulada', 0, dep_amount);
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values (actor, 'accounting.depreciation.prepared', 'journal_entry', entry::text, taxpayer.company_id, jsonb_build_object('taxpayer_id', taxpayer.taxpayer_id, 'asset_id', asset.id, 'amount', dep_amount, 'status', 'draft'));
  return entry;
end;
$$;
revoke all on function public.prepare_fixed_asset_depreciation(uuid, uuid, uuid, uuid) from public, anon;
grant execute on function public.prepare_fixed_asset_depreciation(uuid, uuid, uuid, uuid) to authenticated;

alter table public.accounting_taxpayers enable row level security;
alter table public.accounting_chart_versions enable row level security;
alter table public.accounting_accounts enable row level security;
alter table public.accounting_periods enable row level security;
alter table public.accounting_journal_entries enable row level security;
alter table public.accounting_journal_lines enable row level security;
alter table public.accounting_event_mappings enable row level security;
alter table public.accounting_fixed_assets enable row level security;
revoke all on public.accounting_taxpayers, public.accounting_chart_versions, public.accounting_accounts, public.accounting_periods, public.accounting_journal_entries, public.accounting_journal_lines, public.accounting_event_mappings, public.accounting_fixed_assets from anon, authenticated;
grant select on public.accounting_taxpayers, public.accounting_chart_versions, public.accounting_accounts, public.accounting_periods, public.accounting_journal_entries, public.accounting_journal_lines, public.accounting_event_mappings, public.accounting_fixed_assets to authenticated;
create policy accounting_taxpayers_read on public.accounting_taxpayers for select to authenticated using (public.has_permission('accounting.read', company_id, taxpayer_id));
create policy accounting_charts_read on public.accounting_chart_versions for select to authenticated using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_chart_versions.taxpayer_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_accounts_read on public.accounting_accounts for select to authenticated using (exists (select 1 from public.accounting_chart_versions c join public.accounting_taxpayers t on t.id = c.taxpayer_id where c.id = accounting_accounts.chart_version_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_periods_read on public.accounting_periods for select to authenticated using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_periods.taxpayer_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_entries_read on public.accounting_journal_entries for select to authenticated using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_journal_entries.taxpayer_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_lines_read on public.accounting_journal_lines for select to authenticated using (exists (select 1 from public.accounting_journal_entries e join public.accounting_taxpayers t on t.id = e.taxpayer_id where e.id = accounting_journal_lines.journal_entry_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_mappings_read on public.accounting_event_mappings for select to authenticated using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_event_mappings.taxpayer_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
create policy accounting_assets_read on public.accounting_fixed_assets for select to authenticated using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_fixed_assets.taxpayer_id and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));
