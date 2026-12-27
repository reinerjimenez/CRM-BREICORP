create table public.resource_department_scopes (
 company_id uuid not null references public.companies(id),
 resource_type text not null check(resource_type in ('people','prospects','opportunities','activities','contracts','crm_tasks','finance_accounts','finance_operations','finance_obligations','budgets','documents')),
 resource_id uuid not null,
 department_id uuid not null,
 assigned_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now(),
 primary key(resource_type,resource_id),
 foreign key(department_id,company_id) references public.departments(id,company_id)
);
alter table public.resource_department_scopes enable row level security;
revoke all on public.resource_department_scopes from public,anon,authenticated;
grant select on public.resource_department_scopes to authenticated;
create policy resource_department_scopes_read on public.resource_department_scopes for select to authenticated
 using (public.has_department_permission('company.read',company_id,department_id));

create function public.department_scope_allows(p_company uuid,p_type text,p_id uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select case when s.department_id is null then public.has_permission('company.read',p_company)
   else public.has_department_permission('company.read',p_company,s.department_id) end
 from (select department_id from public.resource_department_scopes where company_id=p_company and resource_type=p_type and resource_id=p_id
       union all select null::uuid where not exists(select 1 from public.resource_department_scopes where company_id=p_company and resource_type=p_type and resource_id=p_id)
       limit 1) s;
$$;
revoke all on function public.department_scope_allows(uuid,text,uuid) from public,anon,authenticated;
grant execute on function public.department_scope_allows(uuid,text,uuid) to authenticated;

create function public.assign_resource_department(p_company uuid,p_type text,p_id uuid,p_department uuid)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); exists_row boolean;
begin
 if actor is null or not public.has_permission('identity.manage',p_company) then raise exception 'not authorized' using errcode='42501'; end if;
 if p_type not in ('people','prospects','opportunities','activities','contracts','crm_tasks','finance_accounts','finance_operations','finance_obligations','budgets','documents') then raise exception 'invalid resource' using errcode='22023'; end if;
 execute format('select exists(select 1 from public.%I where id=$1 and company_id=$2)',p_type) into exists_row using p_id,p_company;
 if not exists_row or not exists(select 1 from public.departments where id=p_department and company_id=p_company) then raise exception 'scope mismatch' using errcode='23503'; end if;
 insert into public.resource_department_scopes(company_id,resource_type,resource_id,department_id,assigned_by)
 values(p_company,p_type,p_id,p_department,actor)
 on conflict(resource_type,resource_id) do update set department_id=excluded.department_id,assigned_by=excluded.assigned_by,created_at=now()
 where public.resource_department_scopes.company_id=excluded.company_id;
 if not found then raise exception 'scope company mismatch' using errcode='23505'; end if;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
 values(actor,'department.scope.assigned',p_type,p_id::text,p_company,jsonb_build_object('department_id',p_department));
end;
$$;
revoke all on function public.assign_resource_department(uuid,text,uuid,uuid) from public,anon;
grant execute on function public.assign_resource_department(uuid,text,uuid,uuid) to authenticated;

do $$
declare item text;
begin
 foreach item in array array[
  'people:people','prospects:prospects','opportunities:opportunities','activities:activities',
  'contracts:contracts','crm_tasks:crm_tasks','finance_accounts:finance_accounts',
  'finance_operations:finance_operations','finance_obligations:finance_obligations','budgets:budgets','documents:documents'
 ] loop
  execute format('create policy department_resource_scope on public.%I as restrictive for all to authenticated using(public.department_scope_allows(company_id,%L,id)) with check(public.department_scope_allows(company_id,%L,id))',
   split_part(item,':',1),split_part(item,':',2),split_part(item,':',2));
 end loop;
end;
$$;

create policy department_movement_scope on public.financial_movements as restrictive for all to authenticated
using (public.department_scope_allows(company_id,'finance_operations',operation_id))
with check (public.department_scope_allows(company_id,'finance_operations',operation_id));
create policy department_allocation_scope on public.obligation_allocations as restrictive for all to authenticated
using (public.department_scope_allows(company_id,'finance_obligations',obligation_id))
with check (public.department_scope_allows(company_id,'finance_obligations',obligation_id));
create policy department_budget_line_scope on public.budget_lines as restrictive for all to authenticated
using (public.department_scope_allows(company_id,'budgets',budget_id))
with check (public.department_scope_allows(company_id,'budgets',budget_id));
create policy department_contact_scope on public.contact_points as restrictive for all to authenticated
using (exists(select 1 from public.people p where p.id=person_id and public.department_scope_allows(p.company_id,'people',p.id)));
