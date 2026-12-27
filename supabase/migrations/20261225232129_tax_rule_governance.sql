create table public.accounting_tax_rule_versions (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  rule_code text not null check (rule_code ~ '^[a-z][a-z0-9_.-]{1,79}$'),
  rule_name text not null check (length(trim(rule_name)) between 2 and 160),
  valid_from date not null,
  valid_until date,
  source_reference text not null check (length(trim(source_reference)) between 3 and 240),
  parameters jsonb not null default '{}'::jsonb check (jsonb_typeof(parameters) = 'object'),
  required_parameters text[] not null default '{}',
  status text not null default 'draft' check (status in ('draft', 'approved', 'retired')),
  approved_by uuid references public.profiles(id) on delete restrict,
  approved_at timestamptz,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (valid_until is null or valid_until >= valid_from),
  check ((status = 'approved') = (approved_by is not null and approved_at is not null)),
  unique (taxpayer_id, rule_code, valid_from)
);
create index accounting_tax_rules_scope_idx on public.accounting_tax_rule_versions(taxpayer_id, rule_code, valid_from desc);
alter table public.accounting_tax_rule_versions enable row level security;
revoke all on public.accounting_tax_rule_versions from anon, authenticated;
grant select on public.accounting_tax_rule_versions to authenticated;
create policy accounting_tax_rules_read on public.accounting_tax_rule_versions for select to authenticated
  using (exists (select 1 from public.accounting_taxpayers t where t.id = accounting_tax_rule_versions.taxpayer_id
    and public.has_permission('accounting.read', t.company_id, t.taxpayer_id)));

create function public.resolve_accounting_tax_rules(p_taxpayer uuid, p_period uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare taxpayer public.accounting_taxpayers%rowtype; period public.accounting_periods%rowtype; result jsonb;
begin
  select * into taxpayer from public.accounting_taxpayers where id = p_taxpayer and active;
  select * into period from public.accounting_periods where id = p_period and taxpayer_id = p_taxpayer;
  if taxpayer.id is null or period.id is null or not public.has_permission('accounting.read', taxpayer.company_id, taxpayer.taxpayer_id) then
    raise exception 'not authorized or invalid scope' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('code', r.rule_code, 'name', r.rule_name,
    'source', r.source_reference, 'parameters', r.parameters) order by r.rule_code), '[]'::jsonb)
    into result
    from public.accounting_tax_rule_versions r
    where r.taxpayer_id = p_taxpayer and r.status = 'approved'
      and r.valid_from <= period.ends_on and (r.valid_until is null or r.valid_until >= period.starts_on)
      and not exists (select 1 from unnest(r.required_parameters) required(key)
        where not (r.parameters ? required.key));
  if result = '[]'::jsonb or exists (
    select 1 from public.accounting_tax_rule_versions r
    where r.taxpayer_id = p_taxpayer and r.status = 'approved'
      and r.valid_from <= period.ends_on and (r.valid_until is null or r.valid_until >= period.starts_on)
      and exists (select 1 from unnest(r.required_parameters) required(key)
        where not (r.parameters ? required.key))
  ) then
    raise exception 'tax rules missing or incomplete' using errcode = '22023';
  end if;
  return result;
end;
$$;
revoke all on function public.resolve_accounting_tax_rules(uuid, uuid) from public, anon;
grant execute on function public.resolve_accounting_tax_rules(uuid, uuid) to authenticated;
