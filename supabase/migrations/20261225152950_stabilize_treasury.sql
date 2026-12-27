create or replace function public.allocate_obligation(p_obligation_id uuid, p_operation_id uuid, p_amount numeric)
returns uuid language plpgsql security definer set search_path = '' as $$
declare current_actor uuid := (select auth.uid()); obligation public.finance_obligations%rowtype; operation public.finance_operations%rowtype; already_allocated numeric(18,2); operation_allocated numeric(18,2); allocation_id uuid;
begin
  select * into operation from public.finance_operations where id = p_operation_id for update;
  select * into obligation from public.finance_obligations where id = p_obligation_id for update;

  if current_actor is null or not found or operation.id is null or operation.company_id <> obligation.company_id or not public.has_permission('finance.write', obligation.company_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if (obligation.obligation_type = 'receivable' and operation.operation_type <> 'income') or (obligation.obligation_type = 'payable' and operation.operation_type <> 'expense') then raise exception 'movement type mismatch' using errcode = '22023'; end if;
  select coalesce(sum(amount), 0) into already_allocated from public.obligation_allocations where obligation_id = p_obligation_id;
  select coalesce(sum(amount), 0) into operation_allocated from public.obligation_allocations where operation_id = p_operation_id;
  if p_amount is null or p_amount <> round(p_amount, 2) or p_amount <= 0 or already_allocated + p_amount > obligation.total_amount or operation_allocated + p_amount > operation.amount then raise exception 'allocation exceeds available amount' using errcode = '22003'; end if;
  insert into public.obligation_allocations(company_id, obligation_id, operation_id, amount, created_by)
  values (obligation.company_id, p_obligation_id, p_operation_id, p_amount, current_actor) returning id into allocation_id;
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values (current_actor, 'finance.obligation.allocated', 'obligation', p_obligation_id::text, obligation.company_id, jsonb_build_object('amount', p_amount, 'operation_id', p_operation_id));
  return allocation_id;
end;
$$;
create view public.budget_execution with (security_invoker = true) as
select l.id, l.company_id, b.name as budget_name, c.name as category_name,
       l.planned_amount::text as planned_amount,
       coalesce((
         select sum(case when m.movement_type = 'expense' then -m.amount_signed else m.amount_signed end)
         from public.financial_movements m
         join public.finance_operations o on o.id = m.operation_id and o.company_id = l.company_id
         where m.company_id = l.company_id and m.category_id = l.category_id
           and m.movement_type in ('income', 'expense')
           and (o.occurred_at at time zone 'America/Lima')::date between b.starts_on and b.ends_on
       ), 0)::numeric(24,2)::text as executed_amount
from public.budget_lines l
join public.budgets b on b.id = l.budget_id and b.company_id = l.company_id
join public.finance_categories c on c.id = l.category_id and c.company_id = l.company_id
where b.status = 'active';

revoke all on public.budget_execution from public, anon, authenticated;
grant select on public.budget_execution to authenticated;
 
-- Ownership and assignment never override account revocation.
do $$
declare table_name text;
begin
  foreach table_name in array array['people', 'contact_points', 'prospects', 'opportunities',
                                    'activities', 'contracts', 'crm_tasks', 'documents']
  loop
    execute format(
      'create policy active_account_required on public.%I as restrictive for all to authenticated
       using (exists (select 1 from public.profiles where id = (select auth.uid()) and account_status = ''active''))
       with check (exists (select 1 from public.profiles where id = (select auth.uid()) and account_status = ''active''))',
      table_name
    );
  end loop;
end;
$$;

create policy private_documents_active_account on storage.objects
as restrictive for all to authenticated
using (bucket_id <> 'private-documents' or exists (
  select 1 from public.profiles where id = (select auth.uid()) and account_status = 'active'
))
with check (bucket_id <> 'private-documents' or exists (
  select 1 from public.profiles where id = (select auth.uid()) and account_status = 'active'
));
