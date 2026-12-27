create or replace function public.configure_accounting(p_taxpayer uuid, p_kind text, p_data jsonb)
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
    when 'dimension' then
      if coalesce(length(trim(p_data->>'code')),0) not between 1 and 40 then
        raise exception 'invalid dimension code' using errcode = '22023';
      end if;
      insert into public.accounting_dimensions(taxpayer_id,code,name,dimension_type)
        values(taxpayer.id,upper(trim(p_data->>'code')),trim(p_data->>'name'),p_data->>'dimension_type')
        returning id into new_id;
    when 'dimension_value' then
      if coalesce(length(trim(p_data->>'code')),0) not between 1 and 40 then
        raise exception 'invalid dimension value code' using errcode = '22023';
      end if;
      insert into public.accounting_dimension_values(dimension_id,code,name)
        select id,upper(trim(p_data->>'code')),trim(p_data->>'name')
        from public.accounting_dimensions where id=(p_data->>'dimension_id')::uuid
          and taxpayer_id=taxpayer.id and active
        returning id into new_id;
      if not found then raise exception 'dimension unavailable' using errcode = '22023'; end if;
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

create or replace function public.reverse_accounting_entry(p_entry uuid,p_period uuid,p_entry_date date,p_idempotency_key uuid,p_reason text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); original public.accounting_journal_entries%rowtype; t public.accounting_taxpayers%rowtype;
  period public.accounting_periods%rowtype; reversal uuid; line record; depreciation numeric;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into original from public.accounting_journal_entries where id=p_entry for update;
  if not found then raise exception 'entry unavailable' using errcode = '23503'; end if;
  select * into t from public.accounting_taxpayers where id=original.taxpayer_id and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if original.status <> 'posted' or original.source_type = 'reversal'
    or p_reason is null or length(trim(p_reason)) not between 3 and 231 then raise exception 'entry cannot be reversed' using errcode = '22023'; end if;
  select * into period from public.accounting_periods where id=p_period and taxpayer_id=t.id for update;
  if not found or period.status <> 'open' or p_entry_date is null or p_entry_date < original.entry_date or p_entry_date not between period.starts_on and period.ends_on then raise exception 'period closed or date outside period' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(t.id::text || ':reversal:' || original.id::text,0));
  select id into reversal from public.accounting_journal_entries where taxpayer_id=t.id and source_type='reversal' and source_id=original.id::text;
  if reversal is not null then return reversal; end if;
  if original.source_type = 'fixed_asset_depreciation' then
    select sum(debit) into depreciation from public.accounting_journal_lines where journal_entry_id=original.id;
    update public.accounting_fixed_assets
      set accumulated_depreciation=accumulated_depreciation-depreciation
      where id=split_part(original.source_id,':',1)::uuid and taxpayer_id=t.id
        and depreciation > 0 and accumulated_depreciation >= depreciation;
    if not found then raise exception 'asset depreciation cannot be reversed' using errcode = '22003'; end if;
  end if;
  insert into public.accounting_journal_entries(taxpayer_id,period_id,entry_date,memo,status,source_type,source_id,idempotency_key,created_by,posted_at)
  values(t.id,period.id,p_entry_date,'Reverso: '||trim(p_reason),'posted','reversal',original.id::text,p_idempotency_key,actor,now()) returning id into reversal;
  for line in select * from public.accounting_journal_lines where journal_entry_id=original.id loop
    insert into public.accounting_journal_lines(journal_entry_id,account_id,description,debit,credit,dimension_value_id)
    values(reversal,line.account_id,left('Reverso · '||line.description,180),line.credit,line.debit,line.dimension_value_id);
  end loop;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.entry.reversed','journal_entry',original.id::text,t.company_id,jsonb_build_object('reversal_entry_id',reversal,'reason',trim(p_reason),'taxpayer_id',t.taxpayer_id));
  return reversal;
end;
$$;

create or replace function public.prepare_accounting_document_entry(
  p_document uuid, p_period uuid, p_base_account uuid, p_counterpart_account uuid, p_tax_account uuid, p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  doc record;
  entry uuid;
  lines jsonb;
  memo text;
  purchase boolean;
  base_pen numeric;
  tax_pen numeric;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select d.*, t.company_id into doc
    from public.accounting_source_documents d
    join public.accounting_taxpayers t on t.id = d.taxpayer_id and t.active
    where d.id = p_document and public.has_permission('accounting.write',t.company_id,t.taxpayer_id)
    for update of d;
  if not found then raise exception 'not authorized' using errcode = '42501'; end if;
  tax_pen := round(doc.tax_amount * doc.exchange_rate, 2);
  base_pen := doc.total_amount - tax_pen;
  if doc.status <> 'accepted' or doc.document_kind not in ('purchase','sale')
    or base_pen <= 0 or (doc.tax_amount > 0 and tax_pen = 0)
    or p_base_account is null or p_counterpart_account is null or p_base_account = p_counterpart_account
    or ((doc.tax_amount > 0) <> (p_tax_account is not null))
    or p_tax_account in (p_base_account, p_counterpart_account) then
    raise exception 'invalid document posting' using errcode = '22023';
  end if;
  if doc.journal_entry_id is not null then
    if not exists(select 1 from public.accounting_journal_entries e
       where e.id = doc.journal_entry_id and e.period_id = p_period)
      or not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_base_account
          and greatest(l.debit,l.credit) = base_pen and (l.debit > 0) = (doc.document_kind = 'purchase'))
      or not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_counterpart_account
          and greatest(l.debit,l.credit) = doc.total_amount and (l.credit > 0) = (doc.document_kind = 'purchase'))
      or (p_tax_account is not null and not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_tax_account
          and greatest(l.debit,l.credit) = tax_pen and l.description = 'Tributo declarado')) then
      raise exception 'document posting conflict' using errcode = '23505';
    end if;
    return doc.journal_entry_id;
  end if;

  purchase := doc.document_kind = 'purchase';
  memo := concat(case when purchase then 'Compra' else 'Venta' end, ' ', doc.series, '-', doc.number);
  lines := jsonb_build_array(
    jsonb_build_object('account_id',p_base_account,'description','Base declarada',
      'debit',case when purchase then base_pen else 0 end,'credit',case when purchase then 0 else base_pen end),
    jsonb_build_object('account_id',p_counterpart_account,'description','Contrapartida del comprobante',
      'debit',case when purchase then 0 else doc.total_amount end,'credit',case when purchase then doc.total_amount else 0 end));
  if p_tax_account is not null then
    lines := lines || jsonb_build_array(jsonb_build_object('account_id',p_tax_account,'description','Tributo declarado',
      'debit',case when purchase then tax_pen else 0 end,'credit',case when purchase then 0 else tax_pen end));
  end if;
  entry := public.prepare_accounting_journal_core(doc.taxpayer_id,p_period,doc.issue_date,memo,doc.document_kind,
    doc.id::text,p_idempotency_key,lines);
  update public.accounting_source_documents set journal_entry_id=entry where id=doc.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.document.linked','accounting_source_document',doc.id::text,doc.company_id,
      jsonb_build_object('entry_id',entry));
  return entry;
end;
$$;

-- Append the dimension columns to preserve consumers of the existing view.
create or replace view public.accounting_general_ledger with (security_invoker=true) as
select e.taxpayer_id,e.period_id,e.entry_date,e.id as journal_entry_id,e.memo,a.id as account_id,a.code as account_code,a.name as account_name,
       l.id as line_id,l.description,l.dimension_value_id,l.debit,l.credit,(l.debit-l.credit) as net_amount,
       d.name as dimension_name,v.name as dimension_value_name
from public.accounting_journal_entries e
join public.accounting_journal_lines l on l.journal_entry_id=e.id
join public.accounting_accounts a on a.id=l.account_id
left join public.accounting_dimension_values v on v.id=l.dimension_value_id
left join public.accounting_dimensions d on d.id=v.dimension_id
where e.status='posted';

-- Sales use the issuing taxpayer; purchases include the supplier in the fiscal identity.
alter table public.accounting_source_documents
  drop constraint accounting_source_documents_taxpayer_id_document_type_serie_key;

create unique index accounting_source_documents_fiscal_identity
  on public.accounting_source_documents (
    taxpayer_id, document_kind, upper(trim(document_type)), upper(trim(series)), upper(trim(number)),
    (case when document_kind = 'purchase' then coalesce(counterparty_tax_id,'') else '' end)
  );

create or replace function public.register_accounting_document(
  p_id uuid,p_taxpayer uuid,p_kind text,p_type text,p_series text,p_number text,p_issue_date date,
  p_counterparty text,p_counterparty_tax_id text,p_currency text,p_exchange_rate numeric,
  p_base numeric,p_tax numeric,p_total numeric,p_condition text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  taxpayer public.accounting_taxpayers%rowtype;
  saved public.accounting_source_documents%rowtype;
  doc_type text := upper(trim(p_type));
  doc_series text := upper(trim(p_series));
  doc_number text := upper(trim(p_number));
  party_id text := nullif(trim(p_counterparty_tax_id),'');
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select * into taxpayer from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',taxpayer.company_id,taxpayer.taxpayer_id) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_id is null or p_issue_date is null or not isfinite(p_issue_date)
    or p_kind is null or p_kind not in ('purchase','sale','payroll','inventory','provision','opening','adjustment')
    or coalesce(length(doc_type),0) not between 1 and 40 or coalesce(length(doc_series),0) not between 1 and 30
    or coalesce(length(doc_number),0) not between 1 and 40
    or (p_kind = 'purchase' and party_id is null)
    or (party_id is not null and party_id !~ '^[0-9]{8,15}$')
    or p_currency is null or p_currency !~ '^[A-Z]{3}$'
    or p_exchange_rate is null or p_exchange_rate <= 0 or p_exchange_rate <> round(p_exchange_rate,8)
    or (p_currency = 'PEN' and p_exchange_rate <> 1)
    or p_base is null or p_base <= 0 or p_base <> round(p_base,2)
    or p_tax is null or p_tax < 0 or p_tax <> round(p_tax,2)
    or p_total is null or p_total <= 0 or p_total <> round((p_base+p_tax)*p_exchange_rate,2) then
    raise exception 'invalid source document' using errcode = '22023';
  end if;

  insert into public.accounting_source_documents(id,taxpayer_id,document_kind,document_type,series,number,issue_date,
    counterparty_name,counterparty_tax_id,currency_code,exchange_rate,taxable_base,tax_amount,total_amount,payment_condition,created_by)
  values(p_id,taxpayer.id,p_kind,doc_type,doc_series,doc_number,p_issue_date,trim(p_counterparty),party_id,
    p_currency,p_exchange_rate,p_base,p_tax,p_total,p_condition,actor)
  on conflict do nothing returning * into saved;
  if found then
    insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.document.received','accounting_source_document',saved.id::text,taxpayer.company_id,
      jsonb_build_object('taxpayer_id',taxpayer.taxpayer_id,'kind',p_kind,'status','received'));
    return saved.id;
  end if;

  select * into saved from public.accounting_source_documents d
    where d.taxpayer_id=taxpayer.id and d.document_kind=p_kind
      and upper(trim(d.document_type))=doc_type and upper(trim(d.series))=doc_series
      and upper(trim(d.number))=doc_number
      and (p_kind <> 'purchase' or d.counterparty_tax_id=party_id);
  if not found or row(saved.issue_date,saved.counterparty_name,saved.counterparty_tax_id,saved.currency_code,
      saved.exchange_rate,saved.taxable_base,saved.tax_amount,saved.total_amount,saved.payment_condition)
    is distinct from row(p_issue_date,trim(p_counterparty),party_id,p_currency,
      p_exchange_rate,p_base,p_tax,p_total,p_condition) then
    raise exception 'document duplicate conflict' using errcode = '23505';
  end if;
  return saved.id;
end;
$$;
