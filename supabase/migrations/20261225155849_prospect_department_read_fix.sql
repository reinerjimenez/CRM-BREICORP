drop policy prospects_department_read on public.prospects;
create policy prospects_department_read on public.prospects for select to authenticated
using (public.department_scope_allows(company_id,'prospects',id));
