create or replace function public.department_scope_allows(p_company uuid,p_type text,p_id uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select case when s.department_id is null then true
   else public.has_department_permission(
     case when p_type in ('finance_accounts','finance_operations','finance_obligations','budgets') then 'finance.read'
          when p_type in ('opportunities','contracts') then 'crm.read'
          else 'crm.read' end,
     p_company,s.department_id)
 end
 from (select department_id from public.resource_department_scopes where company_id=p_company and resource_type=p_type and resource_id=p_id
       union all select null::uuid where not exists(select 1 from public.resource_department_scopes where company_id=p_company and resource_type=p_type and resource_id=p_id)
       limit 1) s;
$$;
create policy prospects_department_read on public.prospects for select to authenticated
using (public.department_scope_allows(company_id,'prospects',id)
 and public.has_department_permission('crm.read',company_id,
   (select department_id from public.resource_department_scopes where resource_type='prospects' and resource_id=id)));
create policy opportunities_department_read on public.opportunities for select to authenticated
using (public.has_department_permission('crm.read',company_id,
 (select department_id from public.resource_department_scopes where resource_type='opportunities' and resource_id=id)));
create policy people_department_read on public.people for select to authenticated
using (public.has_department_permission('crm.read',company_id,
 (select department_id from public.resource_department_scopes where resource_type='people' and resource_id=id)));
create policy finance_accounts_department_read on public.finance_accounts for select to authenticated
using (public.has_department_permission('finance.read',company_id,
 (select department_id from public.resource_department_scopes where resource_type='finance_accounts' and resource_id=id)));
create policy finance_operations_department_read on public.finance_operations for select to authenticated
using (public.has_department_permission('finance.read',company_id,
 (select department_id from public.resource_department_scopes where resource_type='finance_operations' and resource_id=id)));
