create table public.accounting_period_snapshots (
  id uuid primary key default gen_random_uuid(),
  period_id uuid not null references public.accounting_periods(id) on delete restrict,
  closed_at timestamptz not null,
  closed_by uuid references public.profiles(id) on delete restrict,
  balance jsonb not null check (jsonb_typeof(balance) = 'array'),
  debit_total text not null,
  credit_total text not null,
  entry_count bigint not null,
  unique(period_id, closed_at)
);
alter table public.accounting_period_snapshots enable row level security;
revoke all on public.accounting_period_snapshots from public, anon, authenticated;
grant select on public.accounting_period_snapshots to authenticated;
create policy accounting_period_snapshots_read on public.accounting_period_snapshots for select to authenticated
  using (exists(select 1 from public.accounting_periods p where p.id=period_id));

create function public.save_accounting_period_snapshot(p public.accounting_periods)
returns void language sql set search_path='' as $$
  insert into public.accounting_period_snapshots(period_id,closed_at,closed_by,balance,debit_total,credit_total,entry_count)
  select p.id,p.closed_at,p.closed_by,
    coalesce(jsonb_agg(jsonb_build_object(
        'code',b.code,'name',b.name,'debit',b.debit::text,'credit',b.credit::text,'balance',b.balance::text
      ) order by b.code,b.account_id),'[]'::jsonb),
    coalesce(sum(b.debit),0)::text,coalesce(sum(b.credit),0)::text,
    (select count(*) from public.accounting_journal_entries e where e.period_id=p.id and e.status='posted')
  from public.accounting_trial_balance b where b.period_id=p.id
  on conflict(period_id,closed_at) do nothing;
$$;

create function public.capture_accounting_period_close()
returns trigger language plpgsql set search_path='' as $$
begin
  perform public.save_accounting_period_snapshot(new);
  return new;
end;
$$;
create trigger accounting_period_capture_close after update of status on public.accounting_periods
  for each row when (old.status='open' and new.status='closed')
  execute function public.capture_accounting_period_close();

create function public.reopen_accounting_period(p_taxpayer uuid, p_period uuid, p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare
  actor uuid := (select auth.uid());
  t public.accounting_taxpayers%rowtype;
  period public.accounting_periods%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode='42501';
  end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('identity.manage',t.company_id,t.taxpayer_id)
    or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then
    raise exception 'not authorized' using errcode='42501';
  end if;
  if coalesce(length(trim(p_reason)),0) not between 3 and 240 then
    raise exception 'reason required' using errcode='22023';
  end if;
  select * into period from public.accounting_periods where id=p_period and taxpayer_id=t.id for update;
  if not found or period.status <> 'closed' then
    raise exception 'period not closed' using errcode='22023';
  end if;
  -- Preserve periods closed before this migration, too.
  perform public.save_accounting_period_snapshot(period);
  update public.accounting_periods set status='open',closed_at=null,closed_by=null where id=period.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.period.reopened','accounting_period',period.id::text,t.company_id,
      jsonb_build_object('reason',trim(p_reason),'previous_closed_at',period.closed_at));
end;
$$;

revoke all on function public.save_accounting_period_snapshot(public.accounting_periods),
  public.capture_accounting_period_close() from public, anon, authenticated;
revoke all on function public.reopen_accounting_period(uuid,uuid,text) from public, anon;
grant execute on function public.reopen_accounting_period(uuid,uuid,text) to authenticated;

create or replace function public.close_accounting_period(p_taxpayer uuid,p_period uuid,p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; period public.accounting_periods%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into period from public.accounting_periods where id=p_period and taxpayer_id=t.id for update;
  if not found or period.status <> 'open' or coalesce(length(trim(p_reason)),0) not between 3 and 240 then raise exception 'period cannot be closed' using errcode = '22023'; end if;
  if exists(select 1 from public.accounting_journal_entries where period_id=period.id and status='draft') then raise exception 'period has drafts' using errcode = '22023'; end if;
  update public.accounting_periods set status='closed',closed_at=clock_timestamp(),closed_by=actor where id=period.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.period.closed','accounting_period',period.id::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'reason',trim(p_reason)));
end;
$$;
