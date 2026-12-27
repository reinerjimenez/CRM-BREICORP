create table public.loan_cash_event_recovery_obligations (
 event_id uuid primary key references public.loan_cash_events(id) on delete restrict,
 obligation_id uuid not null unique references public.finance_obligations(id) on delete restrict,
 created_at timestamptz not null default now()
);
alter table public.loan_cash_event_recovery_obligations enable row level security;
revoke all on public.loan_cash_event_recovery_obligations from public,anon,authenticated;
grant select on public.loan_cash_event_recovery_obligations to authenticated;
create policy loan_cash_event_recovery_obligations_read on public.loan_cash_event_recovery_obligations for select to authenticated using(exists(select 1 from public.loan_cash_events e where e.id=event_id and (public.has_permission('capital.read',e.company_id) or public.has_permission('capital.manage') or public.has_permission('finance.read',e.company_id))));

create function public.create_loan_advance_recovery_obligation() returns trigger language plpgsql security definer set search_path='' as $$
declare app public.loan_applications%rowtype; investor text; obligation uuid;
begin
 if new.event_type not in ('interest_advance','principal_advance') then return new; end if;
 select a.* into app from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=new.contract_id;
 select full_name into investor from public.people where id=new.person_id;
 insert into public.finance_obligations(company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
 values(new.company_id,'receivable',case when new.event_type='interest_advance' then 'Recuperación de anticipo de interés' else 'Recuperación de anticipo de principal' end,coalesce(investor,'Inversionista'),new.amount,(select due_date from public.loan_schedule where id=new.schedule_id),'capital_loan_advance',new.id,new.created_by) returning id into obligation;
 insert into public.loan_cash_event_recovery_obligations(event_id,obligation_id) values(new.id,obligation);
 return new;
end; $$;
create trigger loan_advance_recovery_obligation after insert on public.loan_cash_events for each row execute function public.create_loan_advance_recovery_obligation();

create or replace view public.finance_obligation_balances with(security_invoker=true) as
select o.id,o.company_id,o.obligation_type,o.description,o.counterparty,o.due_date,o.total_amount::text as total_amount,
 (o.total_amount-coalesce(sum(a.amount),0)+coalesce((select sum(ar.amount) from public.obligation_allocations ax join public.loan_allocation_reversals ar on ar.allocation_id=ax.id where ax.obligation_id=o.id),0)-
  case when o.source_type='capital_loan_advance' then coalesce((select sum(r.amount) from public.loan_advance_recoveries r join public.loan_cash_events e on e.id=r.advance_event_id where e.id=o.source_id and e.reversed_at is null),0) else 0 end)::numeric(18,2)::text as pending_amount
from public.finance_obligations o left join public.obligation_allocations a on a.obligation_id=o.id and a.company_id=o.company_id group by o.id;

do $$
declare definition text; old_check text := 'if exists(select 1 from public.loan_advance_recoveries where collection_event_id=e.id) then raise exception ''event was used to recover an investor advance'' using errcode=''23514''; end if;';
 new_check text := 'if exists(select 1 from public.loan_advance_recoveries where collection_event_id=e.id or advance_event_id=e.id) then raise exception ''event has dependent investor advance recovery'' using errcode=''23514''; end if;';
begin
 select pg_get_functiondef('public.reverse_loan_cash_event(uuid,uuid,text)'::regprocedure) into definition;
 if position(old_check in definition)=0 then raise exception 'expected advance dependency check was not found'; end if;
 execute replace(definition,old_check,new_check);
end;
$$;
