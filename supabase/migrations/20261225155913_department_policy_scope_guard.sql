drop policy prospects_department_read on public.prospects;
create policy prospects_department_read on public.prospects for select to authenticated
using (exists (
 select 1 from public.resource_department_scopes s
 where s.company_id=prospects.company_id and s.resource_type='prospects' and s.resource_id=prospects.id
 and public.has_department_permission('crm.read',s.company_id,s.department_id)
));
