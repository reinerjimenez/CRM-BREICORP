create table public.finance_advances (
  id uuid primary key,
  company_id uuid not null references public.companies(id),
  account_id uuid not null references public.finance_accounts(id),
  payout_operation_id uuid not null unique references public.finance_operations(id),
  recovery_obligation_id uuid not null unique references public.finance_obligations(id),
  amount numeric(18,2) not null check(amount>0),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
alter table public.finance_advances enable row level security;
revoke all on public.finance_advances from anon,authenticated;
grant select on public.finance_advances to authenticated;
create policy finance_advances_read on public.finance_advances for select to authenticated using(public.has_permission('finance.read',company_id));

create view public.finance_advance_balances with(security_invoker=true) as
select a.id,a.company_id,a.account_id,a.payout_operation_id,a.recovery_obligation_id,
 a.amount::text as amount,b.pending_amount,
 case when b.pending_amount='0.00' then 'recovered' else 'outstanding' end as status
from public.finance_advances a
join public.finance_obligation_balances b on b.id=a.recovery_obligation_id;
revoke all on public.finance_advance_balances from public,anon,authenticated;
grant select on public.finance_advance_balances to authenticated;

create function public.register_finance_advance(
 p_id uuid,p_key uuid,p_company uuid,p_account uuid,p_category uuid,p_amount numeric,
 p_counterparty text,p_reference text,p_due_date date
) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); operation_id uuid; obligation_id uuid; saved public.finance_advances%rowtype;
begin
 if actor is null or not public.has_permission('finance.write',p_company) then
   raise exception 'not authorized' using errcode='42501';
 end if;
 if p_id is null or p_key is null or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2)
  or p_counterparty is null or length(trim(p_counterparty)) not between 2 and 180 then
   raise exception 'invalid advance' using errcode='22023';
 end if;
 perform pg_advisory_xact_lock(hashtextextended(p_id::text,2));
 select * into saved from public.finance_advances where id=p_id;
 if found then
   if row(saved.company_id,saved.account_id,saved.amount) is distinct from row(p_company,p_account,p_amount) then
    raise exception 'idempotency conflict' using errcode='23505';
   end if;
   return p_id;
 end if;
 if not exists(select 1 from public.finance_accounts where id=p_account and company_id=p_company and fund_kind='advance' and opening_status<>'pending') then
   raise exception 'advance account required' using errcode='22023';
 end if;
 operation_id:=public.record_finance_operation(p_key,p_company,p_account,'expense',p_amount,p_category,null,p_reference,now());
 obligation_id:=gen_random_uuid();
 insert into public.finance_obligations(id,company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
 values(obligation_id,p_company,'receivable','Recuperación de anticipo: '||trim(p_reference),trim(p_counterparty),p_amount,p_due_date,'finance_advance',p_id,actor);
 insert into public.finance_advances(id,company_id,account_id,payout_operation_id,recovery_obligation_id,amount,created_by)
 values(p_id,p_company,p_account,operation_id,obligation_id,p_amount,actor);
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
 values(actor,'finance.advance.issued','finance_advance',p_id::text,p_company,jsonb_build_object('amount',p_amount,'operation_id',operation_id,'obligation_id',obligation_id));
 return p_id;
end;
$$;
revoke all on function public.register_finance_advance(uuid,uuid,uuid,uuid,uuid,numeric,text,text,date) from public,anon;
grant execute on function public.register_finance_advance(uuid,uuid,uuid,uuid,uuid,numeric,text,text,date) to authenticated;
