create table public.service_quotes (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  service_type text not null check (service_type in ('digital_project','professional')),
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  customer_person_id uuid not null references public.people(id) on delete restrict,
  customer_name text not null check (length(trim(customer_name)) between 2 and 160),
  title text not null check (length(trim(title)) between 4 and 180),
  diagnosis text not null default '' check (length(diagnosis)<=4000),
  scope text not null check (length(trim(scope)) between 10 and 8000),
  billing_mode text not null check (billing_mode in ('single','recurring','milestone')),
  billing_schedule jsonb not null check (jsonb_typeof(billing_schedule)='array' and jsonb_array_length(billing_schedule)>0),
  total_amount numeric(18,2) not null check (total_amount>0 and total_amount=round(total_amount,2)),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  starts_on date not null,
  ends_on date not null,
  responsible_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'draft' check (status in ('draft','approved','rejected','cancelled')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  approved_by uuid references public.profiles(id) on delete restrict,
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  check (ends_on>=starts_on),
  unique(id,company_id),
  unique(id,company_id,service_type)
);
create index service_quotes_company_status_idx on public.service_quotes(company_id,service_type,status,created_at desc);

create table public.service_contracts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  quote_id uuid not null unique,
  service_type text not null check (service_type in ('digital_project','professional')),
  customer_name text not null,
  title text not null,
  scope_snapshot text not null,
  total_amount numeric(18,2) not null check (total_amount>0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  starts_on date not null,
  ends_on date not null,
  responsible_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'active' check (status in ('active','completed','cancelled')),
  signed_at timestamptz not null default now(),
  created_by uuid not null references public.profiles(id) on delete restrict,
  foreign key(quote_id,company_id,service_type) references public.service_quotes(id,company_id,service_type) on delete restrict,
  unique(id,company_id),
  unique(id,company_id,service_type)
);

create table public.service_engagements (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  contract_id uuid not null unique,
  quote_id uuid not null unique,
  service_type text not null check (service_type in ('digital_project','professional')),
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  customer_name text not null,
  title text not null,
  original_scope text not null,
  current_scope text not null,
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  total_amount numeric(18,2) not null check (total_amount>0),
  starts_on date not null,
  ends_on date not null,
  responsible_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'planned' check (status in ('planned','in_progress','paused','completed','cancelled')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  foreign key(contract_id,company_id,service_type) references public.service_contracts(id,company_id,service_type) on delete restrict,
  foreign key(quote_id,company_id,service_type) references public.service_quotes(id,company_id,service_type) on delete restrict,
  unique(id,company_id),
  unique(id,company_id,service_type)
);
create index service_engagements_queue_idx on public.service_engagements(company_id,service_type,status,ends_on);

create table public.service_billing_items (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  label text not null check (length(trim(label)) between 2 and 180),
  amount numeric(18,2) not null check (amount>0 and amount=round(amount,2)),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  due_date date not null,
  finance_obligation_id uuid references public.finance_obligations(id) on delete restrict,
  source_type text not null default 'contract' check(source_type in ('contract','scope_change')),
  created_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict,
  unique(id,company_id)
);
create index service_billing_engagement_idx on public.service_billing_items(engagement_id,due_date);

create table public.service_payments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  billing_item_id uuid not null,
  operation_id uuid not null references public.finance_operations(id) on delete restrict,
  idempotency_key uuid not null,
  amount numeric(18,2) not null check(amount>0 and amount=round(amount,2)),
  external_reference text not null,
  paid_at timestamptz not null,
  recorded_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  foreign key(billing_item_id,company_id) references public.service_billing_items(id,company_id) on delete restrict,
  unique(company_id,idempotency_key),
  unique(billing_item_id,operation_id)
);

create table public.service_milestones (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  title text not null check(length(trim(title)) between 3 and 180),
  description text not null default '' check(length(description)<=2000),
  weight numeric(5,2) not null check(weight>0 and weight<=100),
  due_on date not null,
  status text not null default 'pending' check(status in ('pending','in_progress','review','completed','blocked')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid not null references public.profiles(id) on delete restrict,
  updated_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict
);
create index service_milestones_engagement_idx on public.service_milestones(engagement_id,due_on);

create table public.service_tasks (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  milestone_id uuid references public.service_milestones(id) on delete restrict,
  title text not null check(length(trim(title)) between 3 and 180),
  description text not null default '' check(length(description)<=2000),
  assigned_to uuid not null references public.profiles(id) on delete restrict,
  due_at timestamptz not null,
  priority text not null default 'normal' check(priority in ('low','normal','high','urgent')),
  status text not null default 'pending' check(status in ('pending','in_progress','review','completed','blocked')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid not null references public.profiles(id) on delete restrict,
  updated_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict
);
create index service_tasks_queue_idx on public.service_tasks(engagement_id,status,due_at);

create table public.service_deliverables (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  milestone_id uuid references public.service_milestones(id) on delete restrict,
  title text not null check(length(trim(title)) between 3 and 180),
  description text not null default '' check(length(description)<=3000),
  evidence_reference text not null check(length(trim(evidence_reference)) between 2 and 500),
  status text not null default 'submitted' check(status in ('submitted','accepted','changes_requested')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  reviewed_by uuid references public.profiles(id) on delete restrict,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict
);

create table public.service_scope_changes (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  requested_scope text not null check(length(trim(requested_scope)) between 10 and 8000),
  amount_delta numeric(18,2) not null default 0 check(amount_delta>=0 and amount_delta=round(amount_delta,2)),
  billing_label text not null default 'Cambio de alcance' check(length(trim(billing_label)) between 2 and 180),
  due_date date,
  reason text not null check(length(trim(reason)) between 4 and 1000),
  status text not null default 'pending' check(status in ('pending','approved','rejected')),
  requested_by uuid not null references public.profiles(id) on delete restrict,
  reviewed_by uuid references public.profiles(id) on delete restrict,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict
);

create table public.service_events (
  id bigint generated always as identity primary key,
  company_id uuid not null references public.companies(id) on delete restrict,
  engagement_id uuid not null,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  event_type text not null,
  details jsonb not null default '{}'::jsonb check(jsonb_typeof(details)='object'),
  created_at timestamptz not null default now(),
  foreign key(engagement_id,company_id) references public.service_engagements(id,company_id) on delete restrict
);
create index service_events_history_idx on public.service_events(engagement_id,created_at desc,id desc);

alter table public.resource_department_scopes drop constraint resource_department_scopes_resource_type_check;
alter table public.resource_department_scopes add constraint resource_department_scopes_resource_type_check check(resource_type in ('people','prospects','opportunities','activities','contracts','crm_tasks','finance_accounts','finance_operations','finance_obligations','budgets','documents','saas_plans','saas_subscriptions','saas_support_tickets','service_quotes','service_engagements'));

create or replace function public.service_has_permission(p_company uuid,p_type text,p_manage boolean default false)
returns boolean language sql stable security definer set search_path='' as $$
 select case when p_type='digital_project' then
   public.has_permission(case when p_manage then 'projects.manage' else 'projects.read' end,p_company)
  when p_type='professional' then
   public.has_permission(case when p_manage then 'services.manage' else 'services.read' end,p_company)
  else false end;
$$;
revoke all on function public.service_has_permission(uuid,text,boolean) from public,anon;
grant execute on function public.service_has_permission(uuid,text,boolean) to authenticated;

create or replace function public.service_company_allows(p_company uuid,p_type text,p_manage boolean default false)
returns boolean language sql stable security definer set search_path='' as $$
 select public.service_has_permission(p_company,p_type,p_manage) or exists(
  select 1 from public.departments d where d.company_id=p_company and d.status='active' and
   public.has_department_permission(case when p_type='digital_project' then case when p_manage then 'projects.manage' else 'projects.read' end else case when p_manage then 'services.manage' else 'services.read' end end,p_company,d.id)
 );
$$;
revoke all on function public.service_company_allows(uuid,text,boolean) from public,anon;
grant execute on function public.service_company_allows(uuid,text,boolean) to authenticated;

create or replace function public.service_resource_allows(p_company uuid,p_type text,p_id uuid,p_service_type text,p_manage boolean default false)
returns boolean language sql stable security definer set search_path='' as $$
 select case when exists(select 1 from public.resource_department_scopes s where s.company_id=p_company and s.resource_type=p_type and s.resource_id=p_id)
  then exists(select 1 from public.resource_department_scopes s where s.company_id=p_company and s.resource_type=p_type and s.resource_id=p_id and
    (public.has_department_permission(case when p_service_type='digital_project' then case when p_manage then 'projects.manage' else 'projects.read' end else case when p_manage then 'services.manage' else 'services.read' end end,p_company,s.department_id)))
  else public.service_has_permission(p_company,p_service_type,p_manage) end;
$$;
revoke all on function public.service_resource_allows(uuid,text,uuid,text,boolean) from public,anon;
grant execute on function public.service_resource_allows(uuid,text,uuid,text,boolean) to authenticated;

alter table public.service_quotes enable row level security;
alter table public.service_contracts enable row level security;
alter table public.service_engagements enable row level security;
alter table public.service_billing_items enable row level security;
alter table public.service_payments enable row level security;
alter table public.service_milestones enable row level security;
alter table public.service_tasks enable row level security;
alter table public.service_deliverables enable row level security;
alter table public.service_scope_changes enable row level security;
alter table public.service_events enable row level security;
revoke all on public.service_quotes,public.service_contracts,public.service_engagements,public.service_billing_items,public.service_payments,public.service_milestones,public.service_tasks,public.service_deliverables,public.service_scope_changes,public.service_events from public,anon,authenticated;
grant select on public.service_quotes,public.service_contracts,public.service_engagements,public.service_billing_items,public.service_payments,public.service_milestones,public.service_tasks,public.service_deliverables,public.service_scope_changes,public.service_events to authenticated;
create policy service_quotes_read on public.service_quotes for select to authenticated using(public.service_resource_allows(company_id,'service_quotes',id,service_type,false) or public.service_resource_allows(company_id,'service_quotes',id,service_type,true));
create policy service_contracts_read on public.service_contracts for select to authenticated using(exists(select 1 from public.service_quotes q where q.id=quote_id and (public.service_resource_allows(q.company_id,'service_quotes',q.id,q.service_type,false) or public.service_resource_allows(q.company_id,'service_quotes',q.id,q.service_type,true))));
create policy service_engagements_read on public.service_engagements for select to authenticated using(public.service_resource_allows(company_id,'service_engagements',id,service_type,false) or public.service_resource_allows(company_id,'service_engagements',id,service_type,true));
create policy service_billing_read on public.service_billing_items for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_payments_read on public.service_payments for select to authenticated using(exists(select 1 from public.service_billing_items b join public.service_engagements e on e.id=b.engagement_id where b.id=service_payments.billing_item_id and b.company_id=service_payments.company_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_milestones_read on public.service_milestones for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_tasks_read on public.service_tasks for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_deliverables_read on public.service_deliverables for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_scope_changes_read on public.service_scope_changes for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_events_read on public.service_events for select to authenticated using(exists(select 1 from public.service_engagements e where e.id=engagement_id and (public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false) or public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true))));
create policy service_quote_department_scope on public.service_quotes as restrictive for all to authenticated using(public.service_resource_allows(company_id,'service_quotes',id,service_type,false) or public.service_resource_allows(company_id,'service_quotes',id,service_type,true)) with check(public.service_resource_allows(company_id,'service_quotes',id,service_type,false) or public.service_resource_allows(company_id,'service_quotes',id,service_type,true));
create policy service_engagement_department_scope on public.service_engagements as restrictive for all to authenticated using(public.service_resource_allows(company_id,'service_engagements',id,service_type,false) or public.service_resource_allows(company_id,'service_engagements',id,service_type,true)) with check(public.service_resource_allows(company_id,'service_engagements',id,service_type,false) or public.service_resource_allows(company_id,'service_engagements',id,service_type,true));

create or replace function public.list_service_companies(p_type text)
returns table(id uuid,name text,currency_code text) language sql stable security definer set search_path='' as $$
 select c.id,c.name,c.currency_code from public.companies c where c.status='active' and (public.service_company_allows(c.id,p_type,false) or public.service_company_allows(c.id,p_type,true)) order by c.name;
$$;
revoke all on function public.list_service_companies(text) from public,anon;
grant execute on function public.list_service_companies(text) to authenticated;

create or replace function public.list_service_customers(p_company uuid,p_type text)
returns table(prospect_id uuid,customer_name text,responsible_id uuid) language sql stable security definer set search_path='' as $$
 select p.id,person.full_name,p.owner_id from public.prospects p join public.people person on person.id=p.person_id and person.company_id=p.company_id
 where p.company_id=p_company and p.status not in ('lost','cancelled') and public.service_company_allows(p_company,p_type,false)
 and public.service_resource_allows(p_company,'prospects',p.id,p_type,false) order by person.full_name;
$$;
revoke all on function public.list_service_customers(uuid,text) from public,anon;
grant execute on function public.list_service_customers(uuid,text) to authenticated;

create or replace function public.list_service_assignees(p_company uuid,p_type text)
returns table(user_id uuid,display_name text) language sql stable security definer set search_path='' as $$
 select distinct p.id,coalesce(p.display_name,'Usuario CRM') from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active'
 join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in (case when p_type='digital_project' then 'projects.read' else 'services.read' end,case when p_type='digital_project' then 'projects.manage' else 'services.manage' end)
 where p.account_status='active' and (m.company_id is null or m.company_id=p_company) and m.taxpayer_id is null and m.resource_type is null and public.service_company_allows(p_company,p_type,false)
 order by coalesce(p.display_name,'Usuario CRM');
$$;
revoke all on function public.list_service_assignees(uuid,text) from public,anon;
grant execute on function public.list_service_assignees(uuid,text) to authenticated;

create or replace function public.create_service_quote(p_id uuid,p_company uuid,p_type text,p_prospect uuid,p_title text,p_diagnosis text,p_scope text,p_mode text,p_schedule jsonb,p_amount numeric,p_currency text,p_start date,p_end date,p_responsible uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); prospect public.prospects%rowtype; person public.people%rowtype; item jsonb; total numeric(18,2):=0;
begin
 select * into prospect from public.prospects where id=p_prospect and company_id=p_company;
 select * into person from public.people where id=prospect.person_id and company_id=p_company;
 if actor is null or prospect.id is null or person.id is null or not public.service_has_permission(p_company,p_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or customer unavailable' using errcode='42501'; end if;
 if p_type is null or p_type not in ('digital_project','professional') or p_title is null or length(trim(p_title)) not between 4 and 180 or p_scope is null or length(trim(p_scope)) not between 10 and 8000 or p_mode is null or p_mode not in ('single','recurring','milestone') or p_schedule is null or jsonb_typeof(p_schedule)<>'array' or jsonb_array_length(p_schedule)=0 or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or p_currency is null or p_currency !~ '^[A-Z]{3}$' or p_start is null or p_end is null or p_end<p_start or not public.service_resource_allows(p_company,'prospects',p_prospect,p_type,true) then raise exception 'invalid quote terms or prospect scope' using errcode='22023'; end if;
 for item in select value from jsonb_array_elements(p_schedule) loop
  if jsonb_typeof(item)<>'object' or item->>'label' is null or length(trim(item->>'label')) not between 2 and 180 or item->>'due_on' is null or item->>'due_on' !~ '^\d{4}-\d{2}-\d{2}$' or item->>'amount' is null or item->>'amount' !~ '^\d{1,16}(\.\d{1,2})?$' then raise exception 'invalid billing schedule' using errcode='22023'; end if;
  total:=total+(item->>'amount')::numeric;
 end loop;
 if total<>p_amount then raise exception 'billing schedule must equal quote amount' using errcode='22003'; end if;
 if not exists(select 1 from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active' join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in (case when p_type='digital_project' then 'projects.read' else 'services.read' end,case when p_type='digital_project' then 'projects.manage' else 'services.manage' end) where p.id=p_responsible and p.account_status='active' and (m.company_id is null or m.company_id=p_company) and m.taxpayer_id is null and m.resource_type is null) then raise exception 'responsible unavailable' using errcode='23503'; end if;
 insert into public.service_quotes(id,company_id,service_type,prospect_id,customer_person_id,customer_name,title,diagnosis,scope,billing_mode,billing_schedule,total_amount,currency_code,starts_on,ends_on,responsible_id,created_by)
 values(p_id,p_company,p_type,p_prospect,person.id,person.full_name,trim(p_title),coalesce(trim(p_diagnosis),''),trim(p_scope),p_mode,p_schedule,p_amount,p_currency,p_start,p_end,p_responsible,actor);
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'service.quote.created','service_quote',p_id::text,p_company,jsonb_build_object('type',p_type,'amount',p_amount));
 return p_id;
end;$$;
revoke all on function public.create_service_quote(uuid,uuid,text,uuid,text,text,text,text,jsonb,numeric,text,date,date,uuid) from public,anon;
grant execute on function public.create_service_quote(uuid,uuid,text,uuid,text,text,text,text,jsonb,numeric,text,date,date,uuid) to authenticated;

create or replace function public.approve_service_quote(p_quote uuid,p_contract uuid,p_engagement uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); q public.service_quotes%rowtype; item jsonb; bill uuid; obligation uuid;
begin
 select * into q from public.service_quotes where id=p_quote for update;
 if actor is null or q.id is null or q.status<>'draft' or not public.service_has_permission(q.company_id,q.service_type,true) or not public.has_permission('finance.write',q.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or quote unavailable' using errcode='42501'; end if;
 if not public.service_resource_allows(q.company_id,'service_quotes',q.id,q.service_type,true) or not exists(select 1 from public.profiles where id=q.responsible_id and account_status='active') then raise exception 'quote is outside scope' using errcode='42501'; end if;
 insert into public.service_contracts(id,company_id,quote_id,service_type,customer_name,title,scope_snapshot,total_amount,currency_code,starts_on,ends_on,responsible_id,created_by)
 values(p_contract,q.company_id,q.id,q.service_type,q.customer_name,q.title,q.scope,q.total_amount,q.currency_code,q.starts_on,q.ends_on,q.responsible_id,actor);
 insert into public.service_engagements(id,company_id,contract_id,quote_id,service_type,prospect_id,customer_name,title,original_scope,current_scope,currency_code,total_amount,starts_on,ends_on,responsible_id,created_by)
 values(p_engagement,q.company_id,p_contract,q.id,q.service_type,q.prospect_id,q.customer_name,q.title,q.scope,q.scope,q.currency_code,q.total_amount,q.starts_on,q.ends_on,q.responsible_id,actor);
 for item in select value from jsonb_array_elements(q.billing_schedule) loop
  bill:=gen_random_uuid(); obligation:=gen_random_uuid();
  insert into public.service_billing_items(id,company_id,engagement_id,label,amount,currency_code,due_date) values(bill,q.company_id,p_engagement,item->>'label',(item->>'amount')::numeric,q.currency_code,(item->>'due_on')::date);
  insert into public.finance_obligations(id,company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
  values(obligation,q.company_id,'receivable',item->>'label',q.customer_name,(item->>'amount')::numeric,(item->>'due_on')::date,'service_billing_item',bill,actor);
  update public.service_billing_items set finance_obligation_id=obligation where id=bill;
 end loop;
 update public.service_quotes set status='approved',approved_by=actor,approved_at=now() where id=q.id;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(q.company_id,p_engagement,actor,'quote.approved',jsonb_build_object('quote_id',q.id,'contract_id',p_contract,'amount',q.total_amount,'billing_items',jsonb_array_length(q.billing_schedule)));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'service.quote.approved','service_quote',q.id::text,q.company_id,jsonb_build_object('contract_id',p_contract,'engagement_id',p_engagement));
 return p_engagement;
end;$$;
revoke all on function public.approve_service_quote(uuid,uuid,uuid) from public,anon;
grant execute on function public.approve_service_quote(uuid,uuid,uuid) to authenticated;

create or replace function public.set_service_engagement_status(p_engagement uuid,p_status text,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.service_engagements%rowtype;
begin
 select * into e from public.service_engagements where id=p_engagement for update;
 if actor is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('planned','in_progress','paused','completed','cancelled') or p_note is null or length(trim(p_note))<3 or length(p_note)>500 then raise exception 'invalid status or note' using errcode='22023'; end if;
 update public.service_engagements set status=p_status where id=e.id;
 if p_status in ('completed','cancelled') then update public.service_contracts set status=case when p_status='completed' then 'completed' else 'cancelled' end where id=e.contract_id; end if;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'engagement.status_changed',jsonb_build_object('from',e.status,'to',p_status,'note',trim(p_note)));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'service.engagement.status_changed','service_engagement',e.id::text,e.company_id,jsonb_build_object('from',e.status,'to',p_status));
end;$$;
revoke all on function public.set_service_engagement_status(uuid,text,text) from public,anon;
grant execute on function public.set_service_engagement_status(uuid,text,text) to authenticated;

create or replace function public.create_service_milestone(p_id uuid,p_engagement uuid,p_title text,p_description text,p_weight numeric,p_due date)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.service_engagements%rowtype; total_weight numeric;
begin
 select * into e from public.service_engagements where id=p_engagement;
 if actor is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select coalesce(sum(weight),0) into total_weight from public.service_milestones where engagement_id=e.id;
 if length(trim(p_title)) not between 3 and 180 or p_weight is null or p_weight<=0 or p_weight+total_weight>100 or p_due is null then raise exception 'invalid milestone' using errcode='22023'; end if;
 insert into public.service_milestones(id,company_id,engagement_id,title,description,weight,due_on,created_by,updated_by) values(p_id,e.company_id,e.id,trim(p_title),coalesce(trim(p_description),''),p_weight,p_due,actor,actor);
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'milestone.created',jsonb_build_object('milestone_id',p_id,'title',trim(p_title),'weight',p_weight));
 return p_id;
end;$$;
revoke all on function public.create_service_milestone(uuid,uuid,text,text,numeric,date) from public,anon;
grant execute on function public.create_service_milestone(uuid,uuid,text,text,numeric,date) to authenticated;

create or replace function public.update_service_milestone(p_milestone uuid,p_status text,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); m public.service_milestones%rowtype; e public.service_engagements%rowtype;
begin
 select * into m from public.service_milestones where id=p_milestone for update;
 select * into e from public.service_engagements where id=m.engagement_id;
 if actor is null or m.id is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('pending','in_progress','review','completed','blocked') or p_note is null or length(p_note)>1000 then raise exception 'invalid milestone update' using errcode='22023'; end if;
 update public.service_milestones set status=p_status,updated_by=actor,updated_at=now() where id=m.id;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'milestone.updated',jsonb_build_object('milestone_id',m.id,'from',m.status,'to',p_status,'note',trim(p_note)));
end;$$;
revoke all on function public.update_service_milestone(uuid,text,text) from public,anon;
grant execute on function public.update_service_milestone(uuid,text,text) to authenticated;

create or replace function public.create_service_task(p_id uuid,p_engagement uuid,p_milestone uuid,p_title text,p_description text,p_assignee uuid,p_due timestamptz,p_priority text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.service_engagements%rowtype;
begin
 select * into e from public.service_engagements where id=p_engagement;
 if actor is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if length(trim(p_title)) not between 3 and 180 or p_due is null or p_priority not in ('low','normal','high','urgent') or not exists(select 1 from public.profiles where id=p_assignee and account_status='active') then raise exception 'invalid task' using errcode='22023'; end if;
 if p_milestone is not null and not exists(select 1 from public.service_milestones where id=p_milestone and engagement_id=e.id) then raise exception 'milestone mismatch' using errcode='23503'; end if;
 insert into public.service_tasks(id,company_id,engagement_id,milestone_id,title,description,assigned_to,due_at,priority,created_by,updated_by) values(p_id,e.company_id,e.id,p_milestone,trim(p_title),coalesce(trim(p_description),''),p_assignee,p_due,p_priority,actor,actor);
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'task.created',jsonb_build_object('task_id',p_id,'assigned_to',p_assignee));
 return p_id;
end;$$;
revoke all on function public.create_service_task(uuid,uuid,uuid,text,text,uuid,timestamptz,text) from public,anon;
grant execute on function public.create_service_task(uuid,uuid,uuid,text,text,uuid,timestamptz,text) to authenticated;

create or replace function public.update_service_task(p_task uuid,p_status text,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); t public.service_tasks%rowtype; e public.service_engagements%rowtype;
begin
 select * into t from public.service_tasks where id=p_task for update;
 select * into e from public.service_engagements where id=t.engagement_id;
 if actor is null or t.id is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('pending','in_progress','review','completed','blocked') or p_note is null or length(p_note)>1000 then raise exception 'invalid task update' using errcode='22023'; end if;
 update public.service_tasks set status=p_status,updated_by=actor,updated_at=now() where id=t.id;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'task.updated',jsonb_build_object('task_id',t.id,'from',t.status,'to',p_status,'note',trim(p_note)));
end;$$;
revoke all on function public.update_service_task(uuid,text,text) from public,anon;
grant execute on function public.update_service_task(uuid,text,text) to authenticated;

create or replace function public.create_service_deliverable(p_id uuid,p_engagement uuid,p_milestone uuid,p_title text,p_description text,p_evidence text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.service_engagements%rowtype;
begin
 select * into e from public.service_engagements where id=p_engagement;
 if actor is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if length(trim(p_title)) not between 3 and 180 or p_evidence is null or length(trim(p_evidence)) not between 2 and 500 then raise exception 'invalid deliverable' using errcode='22023'; end if;
 if p_milestone is not null and not exists(select 1 from public.service_milestones where id=p_milestone and engagement_id=e.id) then raise exception 'milestone mismatch' using errcode='23503'; end if;
 insert into public.service_deliverables(id,company_id,engagement_id,milestone_id,title,description,evidence_reference,created_by) values(p_id,e.company_id,e.id,p_milestone,trim(p_title),coalesce(trim(p_description),''),trim(p_evidence),actor);
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'deliverable.submitted',jsonb_build_object('deliverable_id',p_id,'title',trim(p_title),'evidence',trim(p_evidence)));
 return p_id;
end;$$;
revoke all on function public.create_service_deliverable(uuid,uuid,uuid,text,text,text) from public,anon;
grant execute on function public.create_service_deliverable(uuid,uuid,uuid,text,text,text) to authenticated;

create or replace function public.review_service_deliverable(p_deliverable uuid,p_status text,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); d public.service_deliverables%rowtype; e public.service_engagements%rowtype;
begin
 select * into d from public.service_deliverables where id=p_deliverable for update;
 select * into e from public.service_engagements where id=d.engagement_id;
 if actor is null or d.id is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or d.created_by=actor or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'independent review required' using errcode='42501'; end if;
 if d.status<>'submitted' or p_status not in ('accepted','changes_requested') or p_note is null or length(p_note)>1000 then raise exception 'invalid deliverable review' using errcode='22023'; end if;
 update public.service_deliverables set status=p_status,reviewed_by=actor,reviewed_at=now() where id=d.id;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'deliverable.reviewed',jsonb_build_object('deliverable_id',d.id,'status',p_status,'note',trim(p_note)));
end;$$;
revoke all on function public.review_service_deliverable(uuid,text,text) from public,anon;
grant execute on function public.review_service_deliverable(uuid,text,text) to authenticated;

create or replace function public.request_service_scope_change(p_id uuid,p_engagement uuid,p_scope text,p_amount numeric,p_label text,p_due date,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.service_engagements%rowtype;
begin
 select * into e from public.service_engagements where id=p_engagement;
 if actor is null or e.id is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if e.status in ('completed','cancelled') or length(trim(p_scope)) not between 10 and 8000 or p_amount is null or p_amount<0 or p_amount<>round(p_amount,2) or length(trim(p_reason)) not between 4 and 1000 or (p_amount>0 and (p_due is null or length(trim(p_label)) not between 2 and 180)) then raise exception 'invalid scope change' using errcode='22023'; end if;
 insert into public.service_scope_changes(id,company_id,engagement_id,requested_scope,amount_delta,billing_label,due_date,reason,requested_by) values(p_id,e.company_id,e.id,trim(p_scope),p_amount,coalesce(nullif(trim(p_label),''),'Cambio de alcance'),p_due,trim(p_reason),actor);
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'scope_change.requested',jsonb_build_object('change_id',p_id,'amount',p_amount,'reason',trim(p_reason)));
 return p_id;
end;$$;
revoke all on function public.request_service_scope_change(uuid,uuid,text,numeric,text,date,text) from public,anon;
grant execute on function public.request_service_scope_change(uuid,uuid,text,numeric,text,date,text) to authenticated;

create or replace function public.review_service_scope_change(p_change uuid,p_status text,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); c public.service_scope_changes%rowtype; e public.service_engagements%rowtype; bill uuid; obligation uuid;
begin
 select * into c from public.service_scope_changes where id=p_change for update;
 select * into e from public.service_engagements where id=c.engagement_id for update;
 if actor is null or c.id is null or e.id is null or c.status<>'pending' or c.requested_by=actor or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or not public.has_permission('finance.write',e.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'independent authorized review required' using errcode='42501'; end if;
 if p_status not in ('approved','rejected') or p_note is null or length(trim(p_note))<3 or length(p_note)>1000 then raise exception 'invalid review' using errcode='22023'; end if;
 update public.service_scope_changes set status=p_status,reviewed_by=actor,reviewed_at=now() where id=c.id;
 if p_status='approved' then
  if c.amount_delta>0 then
   bill:=gen_random_uuid(); obligation:=gen_random_uuid();
   insert into public.service_billing_items(id,company_id,engagement_id,label,amount,currency_code,due_date,source_type) values(bill,e.company_id,e.id,c.billing_label,c.amount_delta,e.currency_code,c.due_date,'scope_change');
   insert into public.finance_obligations(id,company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by) values(obligation,e.company_id,'receivable',c.billing_label,e.customer_name,c.amount_delta,c.due_date,'service_billing_item',bill,actor);
   update public.service_billing_items set finance_obligation_id=obligation where id=bill;
  end if;
  update public.service_engagements set current_scope=c.requested_scope,total_amount=total_amount+c.amount_delta where id=e.id;
  update public.service_contracts set total_amount=total_amount+c.amount_delta where id=e.contract_id;
 end if;
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'scope_change.reviewed',jsonb_build_object('change_id',c.id,'status',p_status,'amount',c.amount_delta,'note',trim(p_note)));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'service.scope_change.reviewed','service_scope_change',c.id::text,e.company_id,jsonb_build_object('status',p_status,'amount',c.amount_delta));
end;$$;
revoke all on function public.review_service_scope_change(uuid,text,text) from public,anon;
grant execute on function public.review_service_scope_change(uuid,text,text) to authenticated;

create or replace function public.record_service_payment(p_id uuid,p_key uuid,p_billing_item uuid,p_account uuid,p_category uuid,p_amount numeric,p_reference text,p_paid_at timestamptz)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); item public.service_billing_items%rowtype; e public.service_engagements%rowtype; existing public.service_payments%rowtype; operation public.finance_operations%rowtype; allocated numeric; account_currency text; operation_id uuid;
begin
 select * into item from public.service_billing_items where id=p_billing_item for update;
 select * into e from public.service_engagements where id=item.engagement_id for update;
 if actor is null or item.id is null or e.id is null or p_id is null or p_key is null or p_paid_at is null or not public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,true) or not public.has_permission('finance.write',e.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or billing item unavailable' using errcode='42501'; end if;
 if p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or p_reference is null or length(trim(p_reference))<2 or length(p_reference)>180 then raise exception 'invalid payment' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended(e.company_id::text||p_key::text,0));
 select * into existing from public.service_payments where company_id=e.company_id and idempotency_key=p_key;
 if found then
  select * into operation from public.finance_operations where id=existing.operation_id;
  if existing.billing_item_id<>p_billing_item or existing.amount<>p_amount or existing.external_reference<>trim(p_reference) or operation.account_id is distinct from p_account or operation.category_id is distinct from p_category or operation.occurred_at is distinct from p_paid_at then raise exception 'idempotency conflict' using errcode='23505'; end if;
  return existing.id;
 end if;
 if item.finance_obligation_id is null then raise exception 'finance obligation unavailable' using errcode='23503'; end if;
 select currency_code into account_currency from public.finance_accounts where id=p_account and company_id=e.company_id and active;
 if account_currency is distinct from item.currency_code then raise exception 'payment currency mismatch' using errcode='22023'; end if;
 select coalesce(sum(amount),0) into allocated from public.obligation_allocations where obligation_id=item.finance_obligation_id;
 if allocated+p_amount>item.amount then raise exception 'payment exceeds balance' using errcode='22003'; end if;
 operation_id:=public.record_finance_operation(p_key,e.company_id,p_account,'income',p_amount,p_category,null,p_reference,p_paid_at);
 perform public.allocate_obligation(item.finance_obligation_id,operation_id,p_amount);
 insert into public.service_payments(id,company_id,billing_item_id,operation_id,idempotency_key,amount,external_reference,paid_at,recorded_by) values(p_id,e.company_id,item.id,operation_id,p_key,p_amount,trim(p_reference),p_paid_at,actor);
 insert into public.service_events(company_id,engagement_id,actor_id,event_type,details) values(e.company_id,e.id,actor,'payment.recorded',jsonb_build_object('payment_id',p_id,'billing_item_id',item.id,'operation_id',operation_id,'amount',p_amount));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'service.payment.recorded','service_payment',p_id::text,e.company_id,jsonb_build_object('engagement_id',e.id,'operation_id',operation_id,'amount',p_amount));
 return p_id;
end;$$;
revoke all on function public.record_service_payment(uuid,uuid,uuid,uuid,uuid,numeric,text,timestamptz) from public,anon;
grant execute on function public.record_service_payment(uuid,uuid,uuid,uuid,uuid,numeric,text,timestamptz) to authenticated;

create or replace function public.service_engagement_progress(p_engagement uuid)
returns numeric language sql stable security definer set search_path='' as $$
 select case when exists(select 1 from public.service_milestones m where m.engagement_id=e.id)
  then coalesce((select round(100*sum(case when m.status='completed' then m.weight else 0 end)/nullif(sum(m.weight),0),2) from public.service_milestones m where m.engagement_id=e.id),0)
  else coalesce((select round(100*count(*) filter(where t.status='completed')/nullif(count(*),0),2) from public.service_tasks t where t.engagement_id=e.id),0) end
 from public.service_engagements e where e.id=p_engagement and public.service_resource_allows(e.company_id,'service_engagements',e.id,e.service_type,false);
$$;
revoke all on function public.service_engagement_progress(uuid) from public,anon;
grant execute on function public.service_engagement_progress(uuid) to authenticated;
