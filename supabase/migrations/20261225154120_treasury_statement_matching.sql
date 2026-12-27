create table public.finance_statement_matches (
  id uuid primary key,
  company_id uuid not null references public.companies(id),
  account_id uuid not null references public.finance_accounts(id),
  movement_id uuid not null unique references public.financial_movements(id),
  statement_ref text not null check (length(trim(statement_ref)) between 2 and 180),
  statement_date date not null,
  statement_amount numeric(18,2) not null,
  actor_id uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  unique (account_id, statement_ref)
);
alter table public.finance_statement_matches enable row level security;
revoke all on public.finance_statement_matches from anon, authenticated;
grant select on public.finance_statement_matches to authenticated;
create policy finance_statement_matches_read on public.finance_statement_matches for select to authenticated
  using (public.has_permission('finance.read', company_id));

create function public.match_finance_statement(
  p_id uuid,p_movement uuid,p_ref text,p_date date,p_amount numeric
) returns uuid language plpgsql security definer set search_path='' as $$
declare
  actor uuid := (select auth.uid());
  movement public.financial_movements%rowtype;
  saved public.finance_statement_matches%rowtype;
begin
  select * into movement from public.financial_movements where id=p_movement;
  if not found or actor is null or not public.has_permission('finance.write',movement.company_id) then
    raise exception 'not authorized' using errcode='42501';
  end if;
  perform 1 from public.finance_operations where id=movement.operation_id for update;
  if p_id is null or p_date is null or p_ref is null or p_amount is distinct from movement.amount_signed
    or not exists(select 1 from public.finance_accounts where id=movement.account_id and account_type='bank')
    or exists(select 1 from public.finance_controls where operation_id=movement.operation_id and kind='reversal')
  then
    raise exception 'invalid statement match' using errcode='22023';
  end if;
  insert into public.finance_statement_matches(id,company_id,account_id,movement_id,statement_ref,statement_date,statement_amount,actor_id)
  values(p_id,movement.company_id,movement.account_id,p_movement,trim(p_ref),p_date,p_amount,actor)
  on conflict (id) do nothing returning * into saved;
  if not found then
    select * into saved from public.finance_statement_matches where id=p_id;
    if row(saved.actor_id,saved.movement_id,saved.statement_ref,saved.statement_date,saved.statement_amount)
       is distinct from row(actor,p_movement,trim(p_ref),p_date,p_amount) then
      raise exception 'idempotency conflict' using errcode='23505';
    end if;
    return p_id;
  end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id)
  values(actor,'finance.statement.matched','statement_match',p_id::text,movement.company_id);
  return p_id;
end;
$$;
revoke all on function public.match_finance_statement(uuid,uuid,text,date,numeric) from public,anon;
grant execute on function public.match_finance_statement(uuid,uuid,text,date,numeric) to authenticated;
