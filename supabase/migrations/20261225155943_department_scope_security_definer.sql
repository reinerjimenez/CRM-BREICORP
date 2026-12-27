create function public.has_resource_department_permission(p_permission text,p_company uuid,p_type text,p_id uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.resource_department_scopes s
  where s.company_id=p_company and s.resource_type=p_type and s.resource_id=p_id
   and public.has_department_permission(p_permission,s.company_id,s.department_id));
$$;
revoke all on function public.has_resource_department_permission(text,uuid,text,uuid) from public,anon;
grant execute on function public.has_resource_department_permission(text,uuid,text,uuid) to authenticated;
drop policy prospects_department_read on public.prospects;
create policy prospects_department_read on public.prospects for select to authenticated
 using(public.has_resource_department_permission('crm.read',company_id,'prospects',id));

create policy activities_department_read on public.activities for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'activities',id));
create policy contracts_department_read on public.contracts for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'contracts',id));
create policy crm_tasks_department_read on public.crm_tasks for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'crm_tasks',id));
create policy finance_obligations_department_read on public.finance_obligations for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_obligations',id));
create policy budgets_department_read on public.budgets for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'budgets',id));
-- The preceding department_scope_policy_fix migration creates these policies;
-- replace them here so the hardened helper is used by the final policy.
drop policy if exists finance_operations_department_read on public.finance_operations;
create policy finance_operations_department_read on public.finance_operations for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_operations',id));
drop policy if exists finance_accounts_department_read on public.finance_accounts;
create policy finance_accounts_department_read on public.finance_accounts for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_accounts',id));
create policy financial_movements_department_read on public.financial_movements for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_operations',operation_id));
create policy obligation_allocations_department_read on public.obligation_allocations for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_obligations',obligation_id));
create policy budget_lines_department_read on public.budget_lines for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'budgets',budget_id));
create policy documents_department_read on public.documents for select to authenticated
using(public.has_resource_department_permission('documents.read',company_id,'documents',id));
create policy contact_points_department_read on public.contact_points for select to authenticated
using(exists(select 1 from public.people p where p.id=person_id and public.has_resource_department_permission('crm.read',p.company_id,'people',p.id)));
