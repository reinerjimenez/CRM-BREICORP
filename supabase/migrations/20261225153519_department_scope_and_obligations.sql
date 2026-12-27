create or replace function public.has_permission(required_permission text, target_company uuid default null, target_taxpayer text default null, target_resource_type text default null, target_resource_id uuid default null)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.memberships m
    join public.profiles p on p.id = m.user_id and p.account_status = 'active'
    join public.role_permissions rp on rp.role_id = m.role_id and rp.permission = required_permission
    where m.user_id = (select auth.uid()) and m.status = 'active' and m.department_id is null
      and (m.company_id is null or m.company_id = target_company)
      and (m.taxpayer_id is null or m.taxpayer_id = target_taxpayer)
      and (m.resource_type is null or (m.resource_type = target_resource_type and m.resource_id = target_resource_id))
  );
$$;
create function public.has_department_permission(required_permission text, target_company uuid, target_department uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.departments d where d.id = target_department and d.company_id = target_company) and exists (
    select 1 from public.memberships m
    join public.profiles p on p.id = m.user_id and p.account_status = 'active'
    join public.role_permissions rp on rp.role_id = m.role_id and rp.permission = required_permission
    where m.user_id = (select auth.uid()) and m.status = 'active'
      and (m.company_id is null or m.company_id = target_company)
      and m.taxpayer_id is null and m.resource_type is null
      and (m.department_id is null or m.department_id = target_department)
  );
$$;

alter table public.departments add constraint departments_id_company_unique unique (id, company_id);
alter table public.memberships add constraint membership_department_company_fk
  foreign key (department_id, company_id) references public.departments(id, company_id);

revoke all on function public.has_department_permission(text, uuid, uuid) from public, anon;
grant execute on function public.has_department_permission(text, uuid, uuid) to authenticated;
alter policy departments_read_scope on public.departments
  using (public.has_department_permission('company.read', company_id, id));

create function public.create_finance_obligation(
  p_company_id uuid, p_type text, p_description text, p_counterparty text,
  p_amount numeric, p_due_date date, p_id uuid
)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); saved public.finance_obligations%rowtype;
begin
  if actor is null or not public.has_permission('finance.write', p_company_id) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount, 2) then
    raise exception 'invalid amount' using errcode = '22023';
  end if;
  insert into public.finance_obligations
    (id, company_id, obligation_type, description, counterparty, total_amount, due_date, created_by)
  values (p_id, p_company_id, p_type, trim(p_description), trim(p_counterparty), p_amount, p_due_date, actor)
  on conflict (id) do nothing returning * into saved;
  if found then
    insert into public.audit_events(actor_id, action, target_type, target_id, company_id)
    values (actor, 'finance.obligation.created', 'obligation', p_id::text, p_company_id);
  else
    select * into saved from public.finance_obligations where id = p_id;
    if row(saved.company_id, saved.obligation_type, saved.description, saved.counterparty, saved.total_amount, saved.due_date, saved.created_by)
       is distinct from row(p_company_id, p_type, trim(p_description), trim(p_counterparty), p_amount, p_due_date, actor) then
      raise exception 'idempotency conflict' using errcode = '23505';
    end if;
  end if;
  return p_id;
end;
$$;
revoke all on function public.create_finance_obligation(uuid, text, text, text, numeric, date, uuid) from public, anon;
grant execute on function public.create_finance_obligation(uuid, text, text, text, numeric, date, uuid) to authenticated;

create view public.finance_obligation_balances with (security_invoker = true) as
select o.id, o.company_id, o.obligation_type, o.description, o.counterparty, o.due_date,
       o.total_amount::text as total_amount,
       (o.total_amount - coalesce(sum(a.amount), 0))::numeric(18,2)::text as pending_amount
from public.finance_obligations o
left join public.obligation_allocations a on a.obligation_id = o.id and a.company_id = o.company_id
group by o.id;
revoke all on public.finance_obligation_balances from public, anon, authenticated;
grant select on public.finance_obligation_balances to authenticated;
