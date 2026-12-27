create function public.create_accounting_taxpayer(p_company uuid, p_ruc text, p_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  new_id uuid;
  internal_ruc boolean;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2'
    or not public.has_permission('identity.manage', p_company)
    or not public.has_permission('accounting.write', p_company) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  select coalesce(ruc = trim(p_ruc), false) into internal_ruc
    from public.companies where id = p_company and status = 'active';
  if not found then raise exception 'company unavailable' using errcode = '22023'; end if;

  insert into public.accounting_taxpayers(company_id, taxpayer_id, legal_name, is_internal)
    values (p_company, trim(p_ruc), trim(p_name), internal_ruc) returning id into new_id;
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id)
    values (actor, 'accounting.taxpayer.created', 'accounting_taxpayer', new_id::text, p_company);
  return new_id;
end;
$$;

create function public.configure_accounting(p_taxpayer uuid, p_kind text, p_data jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  taxpayer public.accounting_taxpayers%rowtype;
  new_id uuid;
  chart_id uuid;
  from_date date;
  to_date date;
  account_ids uuid[];
  category_id uuid;
  event_type text;
  asset_cost numeric;
  residual numeric;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select * into taxpayer from public.accounting_taxpayers where id = p_taxpayer and active;
  if not found or not public.has_permission('accounting.write', taxpayer.company_id, taxpayer.taxpayer_id) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  -- Serialize configuration writes within this taxpayer, including overlap checks.
  perform 1 from public.accounting_taxpayers where id = taxpayer.id for update;
  case p_kind
    when 'period', 'chart' then
      from_date := (p_data->>'starts_on')::date;
      to_date := (p_data->>'ends_on')::date;
      if from_date is null or to_date is null or not isfinite(from_date) or not isfinite(to_date) or to_date < from_date then
        raise exception 'invalid dates' using errcode = '22023';
      end if;
      if p_kind = 'period' then
        if exists(select 1 from public.accounting_periods p
          where p.taxpayer_id = taxpayer.id and p.starts_on <= to_date and p.ends_on >= from_date) then
          raise exception 'overlapping period' using errcode = '23505';
        end if;
        insert into public.accounting_periods(taxpayer_id, starts_on, ends_on)
          values(taxpayer.id, from_date, to_date) returning id into new_id;
      else
        if coalesce(length(trim(p_data->>'source_reference')),0) not between 2 and 180 then
          raise exception 'source required' using errcode = '22023';
        end if;
        if exists(select 1 from public.accounting_chart_versions c where c.taxpayer_id = taxpayer.id and c.status = 'active'
          and c.valid_from <= to_date and coalesce(c.valid_until, 'infinity'::date) >= from_date) then
          raise exception 'overlapping chart' using errcode = '23505';
        end if;
        insert into public.accounting_chart_versions(taxpayer_id, version, source_reference, valid_from, valid_until, status)
          values(taxpayer.id, trim(p_data->>'version'), trim(p_data->>'source_reference'), from_date, to_date, 'active')
          returning id into new_id;
      end if;
    when 'account' then
      chart_id := (p_data->>'chart_id')::uuid;
      if not exists(select 1 from public.accounting_chart_versions c where c.id = chart_id and c.taxpayer_id = taxpayer.id) then
        raise exception 'chart unavailable' using errcode = '22023';
      end if;
      insert into public.accounting_accounts(chart_version_id, code, name, account_type)
        values(chart_id, trim(p_data->>'code'), trim(p_data->>'name'), p_data->>'account_type') returning id into new_id;
    when 'mapping', 'asset' then
      chart_id := (p_data->>'chart_id')::uuid;
      account_ids := array[(p_data->>'account_a')::uuid, (p_data->>'account_b')::uuid];
      if p_kind = 'asset' then account_ids := array_append(account_ids, (p_data->>'account_c')::uuid); end if;
      if (select count(*) from public.accounting_accounts a join public.accounting_chart_versions c on c.id = a.chart_version_id
        where a.id = any(account_ids) and a.chart_version_id = chart_id and c.taxpayer_id = taxpayer.id
          and c.status = 'active' and a.active and a.allows_posting) <> cardinality(account_ids) then
        raise exception 'accounts unavailable' using errcode = '22023';
      end if;

      if p_kind = 'mapping' then
        category_id := (p_data->>'category_id')::uuid;
        event_type := p_data->>'event_type';
        if not taxpayer.is_internal or not exists(select 1 from public.finance_categories fc
          where fc.id = category_id and fc.company_id = taxpayer.company_id and fc.active
            and fc.flow_type in (split_part(event_type,'.',2), 'both')) then
          raise exception 'category unavailable' using errcode = '22023';
        end if;
        insert into public.accounting_event_mappings(taxpayer_id, event_type, category_id, counterpart_account_id, category_account_id)
          values(taxpayer.id, event_type, category_id, account_ids[1], account_ids[2]) returning id into new_id;
      else
        asset_cost := (p_data->>'cost')::numeric;
        residual := (p_data->>'residual_value')::numeric;
        if asset_cost is null or residual is null or asset_cost <= 0 or residual < 0 or residual >= asset_cost
          or asset_cost <> round(asset_cost,2) or residual <> round(residual,2)
          or not exists(select 1 from public.accounting_accounts where id = account_ids[1] and account_type = 'asset')
          or not exists(select 1 from public.accounting_accounts where id = account_ids[2] and account_type = 'expense')
          or not exists(select 1 from public.accounting_accounts where id = account_ids[3] and account_type = 'asset') then
          raise exception 'invalid asset' using errcode = '22023';
        end if;
        insert into public.accounting_fixed_assets(taxpayer_id, name, acquired_on, placed_in_service_on, cost,
          residual_value, useful_life_months, asset_account_id, expense_account_id, accumulated_account_id)
          values(taxpayer.id, trim(p_data->>'name'), (p_data->>'acquired_on')::date, (p_data->>'placed_in_service_on')::date,
            asset_cost, residual, (p_data->>'life_months')::int, account_ids[1], account_ids[2], account_ids[3])
          returning id into new_id;
      end if;
    else
      raise exception 'invalid configuration type' using errcode = '22023';
  end case;

  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
    values(actor, 'accounting.configuration.created', 'accounting_' || p_kind, new_id::text,
      taxpayer.company_id, jsonb_build_object('taxpayer_id', taxpayer.id));
  return new_id;
end;
$$;

revoke all on function public.create_accounting_taxpayer(uuid,text,text), public.configure_accounting(uuid,text,jsonb) from public, anon;
grant execute on function public.create_accounting_taxpayer(uuid,text,text), public.configure_accounting(uuid,text,jsonb) to authenticated;

create function public.check_accounting_entry_scope()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.source_type = 'opening_balance' and (new.source_id <> new.period_id::text or not exists(
    select 1 from public.accounting_periods p where p.id = new.period_id
      and p.taxpayer_id = new.taxpayer_id and p.starts_on = new.entry_date
  )) then
    raise exception 'invalid opening balance' using errcode = '22023';
  end if;
  if new.source_type = 'finance_operation' and not exists(
    select 1 from public.accounting_taxpayers t where t.id = new.taxpayer_id and t.is_internal
  ) then
    raise exception 'treasury unavailable for this taxpayer' using errcode = '22023';
  end if;
  return new;
end;
$$;

create trigger accounting_entry_scope before insert on public.accounting_journal_entries
  for each row execute function public.check_accounting_entry_scope();

create function public.check_accounting_line_scope()
returns trigger language plpgsql set search_path = '' as $$
begin
  if not exists(
    select 1 from public.accounting_journal_entries e
    join public.accounting_accounts a on a.id = new.account_id
    join public.accounting_chart_versions c on c.id = a.chart_version_id and c.taxpayer_id = e.taxpayer_id
    where e.id = new.journal_entry_id
      and (e.source_type = 'reversal' or (a.active and a.allows_posting and c.status = 'active'
        and e.entry_date between c.valid_from and coalesce(c.valid_until, 'infinity'::date)))
      and (e.source_type <> 'opening_balance' or a.account_type in ('asset', 'liability', 'equity'))
  ) then
    raise exception 'journal account outside scope' using errcode = '23503';
  end if;
  return new;
end;
$$;

create trigger accounting_line_scope before insert on public.accounting_journal_lines
  for each row execute function public.check_accounting_line_scope();

revoke all on function public.check_accounting_entry_scope(), public.check_accounting_line_scope() from public, anon, authenticated;
