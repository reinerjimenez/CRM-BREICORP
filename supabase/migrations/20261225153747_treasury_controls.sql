alter table public.finance_accounts add column fund_kind text not null default 'own'
  check (fund_kind in ('own','third_party','advance'));
alter table public.finance_accounts add column opening_status text not null default 'legacy';
alter table public.finance_accounts alter column opening_status set default 'pending';
alter table public.finance_accounts add constraint finance_opening_status
  check (opening_status in ('legacy','pending','approved'));

create table public.finance_controls (
  id uuid primary key,
  company_id uuid not null references public.companies(id),
  account_id uuid not null references public.finance_accounts(id),
  operation_id uuid references public.finance_operations(id),
  kind text not null check (kind in ('opening','reversal','reconciliation')),
  amount numeric(18,2),
  ledger_balance numeric(18,2),
  reference text not null,
  actor_id uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
create unique index finance_one_reversal on public.finance_controls(operation_id) where kind='reversal';
alter table public.finance_controls enable row level security;
revoke all on public.finance_controls from anon, authenticated;
grant select on public.finance_controls to authenticated;
create policy finance_controls_read on public.finance_controls for select to authenticated
  using (public.has_permission('finance.read', company_id));

create function public.apply_finance_control(
  p_id uuid, p_kind text, p_account uuid, p_operation uuid, p_amount numeric, p_reference text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  account public.finance_accounts%rowtype;
  operation public.finance_operations%rowtype;
  saved public.finance_controls%rowtype;
begin
  select * into account from public.finance_accounts where id=p_account;
  if not found or actor is null or not public.has_permission('finance.write',account.company_id) then
    raise exception 'not authorized' using errcode='42501';
  end if;
  if p_kind is null or p_kind not in ('opening','reversal','reconciliation')
     or p_id is null or p_reference is null or length(trim(p_reference)) not between 2 and 180
     or (p_kind='reversal') is distinct from (p_operation is not null)
     or (p_kind='reversal') is distinct from (p_amount is null)
     or (p_amount is not null and (p_amount<0 or p_amount<>round(p_amount,2))) then
    raise exception 'invalid control' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(p_id::text,1));
  select * into saved from public.finance_controls where id=p_id;
  if found then
    if row(saved.kind,saved.account_id,saved.operation_id,saved.amount,saved.reference,saved.actor_id)
       is distinct from row(p_kind,p_account,p_operation,p_amount,trim(p_reference),actor) then
      raise exception 'idempotency conflict' using errcode='23505';
    end if;
    return p_id;
  end if;
  if p_kind='reversal' then
    select * into operation from public.finance_operations where id=p_operation and account_id=p_account for update;
    if not found or exists(select 1 from public.obligation_allocations where operation_id=p_operation) then
      raise exception 'operation unavailable or allocated' using errcode='22023';
    end if;
    if exists(select 1 from public.finance_controls where operation_id=p_operation and kind='reversal') then
      raise exception 'operation already reversed' using errcode='23505';
    end if;
    perform 1 from public.finance_accounts
      where id in (operation.account_id,operation.destination_account_id) order by id for update;
    update public.finance_accounts a set current_balance=a.current_balance-m.amount_signed
      from public.financial_movements m where m.operation_id=p_operation and m.account_id=a.id;
  else
    select * into account from public.finance_accounts where id=p_account for update;
    if p_kind='opening' then
      if account.opening_status<>'pending' or account.current_balance<>0 then
        raise exception 'opening balance already established' using errcode='22023';
      end if;
      update public.finance_accounts set opening_balance=p_amount,current_balance=p_amount,opening_status='approved'
        where id=p_account;
    elsif account.account_type<>'bank' or account.opening_status='pending' then
      raise exception 'bank account unavailable' using errcode='22023';
    end if;
  end if;
  insert into public.finance_controls(id, company_id, account_id, operation_id, kind, amount, ledger_balance, reference, actor_id)
  values(p_id,account.company_id,p_account,p_operation,p_kind,p_amount,
    case when p_kind='reconciliation' then account.current_balance end,trim(p_reference),actor);
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id)
  values(actor,'finance.'||p_kind,'finance_control',p_id::text,account.company_id);
  return p_id;
end;
$$;
revoke all on function public.apply_finance_control(uuid,text,uuid,uuid,numeric,text) from public,anon;
grant execute on function public.apply_finance_control(uuid,text,uuid,uuid,numeric,text) to authenticated;

-- New accounts begin at zero and cannot post until the opening balance is approved.
create function public.guard_finance_posting() returns trigger language plpgsql set search_path='' as $$
declare origin public.finance_accounts%rowtype; destination public.finance_accounts%rowtype;
begin
  select * into origin from public.finance_accounts where id=new.account_id;
  if origin.opening_status='pending' then
    raise exception 'opening balance pending' using errcode='22023';
  end if;
  if new.destination_account_id is not null then
    select * into destination from public.finance_accounts where id=new.destination_account_id;
    if destination.opening_status='pending' or destination.fund_kind<>origin.fund_kind then
      raise exception 'incompatible destination' using errcode='22023';
    end if;
  end if;
  return new;
end;
$$;
create trigger finance_posting_guard before insert on public.finance_operations
  for each row execute function public.guard_finance_posting();

create function public.guard_reversed_allocation() returns trigger language plpgsql set search_path='' as $$
begin
  if exists(select 1 from public.finance_controls where operation_id=new.operation_id and kind='reversal') then
    raise exception 'operation reversed' using errcode='22023';
  end if;
  return new;
end;
$$;
create trigger finance_reversed_allocation_guard before insert on public.obligation_allocations
  for each row execute function public.guard_reversed_allocation();

create or replace view public.budget_execution with (security_invoker = true) as
select l.id, l.company_id, b.name as budget_name, c.name as category_name,
       l.planned_amount::text as planned_amount,
       coalesce((
         select sum((case when m.movement_type = 'expense' then -m.amount_signed else m.amount_signed end) * (( (o.occurred_at at time zone 'America/Lima')::date between b.starts_on and b.ends_on )::integer - coalesce(((r.created_at at time zone 'America/Lima')::date between b.starts_on and b.ends_on)::integer, 0)))
         from public.financial_movements m
         join public.finance_operations o on o.id = m.operation_id and o.company_id = l.company_id
         join public.finance_accounts fa on fa.id=m.account_id and fa.fund_kind='own'
         left join public.finance_controls r on r.operation_id=o.id and r.kind='reversal'
         where m.company_id = l.company_id and m.category_id = l.category_id
           and m.movement_type in ('income', 'expense')
       ), 0)::numeric(24,2)::text as executed_amount
from public.budget_lines l
join public.budgets b on b.id = l.budget_id and b.company_id = l.company_id
join public.finance_categories c on c.id = l.category_id and c.company_id = l.company_id
where b.status = 'active';

create function public.request_finance_account(p_id uuid,p_company uuid,p_name text,p_type text,p_fund text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid());
begin
  if actor is null or not public.has_permission('finance.write',p_company) then
    raise exception 'not authorized' using errcode='42501';
  end if;
  if p_name is null or length(trim(p_name)) not between 2 and 120 then
    raise exception 'invalid account' using errcode='22023';
  end if;
  insert into public.finance_accounts(id,company_id,name,account_type,currency_code,fund_kind)
  select p_id,id,trim(p_name),p_type,currency_code,p_fund from public.companies where id=p_company;
  if not found then raise exception 'company unavailable' using errcode='22023'; end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id)
  values(actor,'finance.account.requested','finance_account',p_id::text,p_company);
  return p_id;
end;
$$;
revoke all on function public.request_finance_account(uuid,uuid,text,text,text) from public,anon;
grant execute on function public.request_finance_account(uuid,uuid,text,text,text) to authenticated;
