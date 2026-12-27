drop policy if exists activities_department_read on public.activities;
create policy activities_department_read on public.activities for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'activities',id));
drop policy if exists contracts_department_read on public.contracts;
create policy contracts_department_read on public.contracts for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'contracts',id));
drop policy if exists crm_tasks_department_read on public.crm_tasks;
create policy crm_tasks_department_read on public.crm_tasks for select to authenticated
using(public.has_resource_department_permission('crm.read',company_id,'crm_tasks',id));
drop policy if exists finance_obligations_department_read on public.finance_obligations;
create policy finance_obligations_department_read on public.finance_obligations for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_obligations',id));
drop policy if exists budgets_department_read on public.budgets;
create policy budgets_department_read on public.budgets for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'budgets',id));
drop policy if exists financial_movements_department_read on public.financial_movements;
create policy financial_movements_department_read on public.financial_movements for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_operations',operation_id));
drop policy if exists obligation_allocations_department_read on public.obligation_allocations;
create policy obligation_allocations_department_read on public.obligation_allocations for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'finance_obligations',obligation_id));
drop policy if exists budget_lines_department_read on public.budget_lines;
create policy budget_lines_department_read on public.budget_lines for select to authenticated
using(public.has_resource_department_permission('finance.read',company_id,'budgets',budget_id));
drop policy if exists documents_department_read on public.documents;
create policy documents_department_read on public.documents for select to authenticated
using(public.has_resource_department_permission('documents.read',company_id,'documents',id));
drop policy if exists contact_points_department_read on public.contact_points;
create policy contact_points_department_read on public.contact_points for select to authenticated
using(exists(select 1 from public.people p where p.id=person_id and public.has_resource_department_permission('crm.read',p.company_id,'people',p.id)));
