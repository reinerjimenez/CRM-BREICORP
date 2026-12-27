create table public.saas_plans (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  plan_code text not null check (plan_code ~ '^[A-Z0-9_-]{2,40}$'),
  version integer not null check (version > 0),
  name text not null check (length(trim(name)) between 2 and 120),
  description text not null default '' check (length(description) <= 2000),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  billing_period text not null check (billing_period in ('monthly','quarterly','yearly')),
  amount numeric(18,2) not null check (amount > 0 and amount = round(amount,2)),
  features jsonb not null default '{}'::jsonb check (jsonb_typeof(features) = 'object'),
  status text not null default 'draft' check (status in ('draft','active','archived')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  activated_at timestamptz,
  unique(company_id, plan_code, version)
);
create unique index saas_plan_one_active_version_idx on public.saas_plans(company_id, plan_code) where status='active';

create table public.saas_subscriptions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  contract_id uuid not null references public.contracts(id) on delete restrict,
  customer_person_id uuid not null references public.people(id) on delete restrict,
  customer_name text not null check (length(trim(customer_name)) between 2 and 160),
  responsible_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'pending_activation' check (status in ('pending_activation','active','suspended','expired','cancelled')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(contract_id),
  unique(id, company_id)
);
create index saas_subscriptions_company_status_idx on public.saas_subscriptions(company_id,status,created_at desc);

create table public.saas_subscription_terms (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  subscription_id uuid not null,
  version integer not null check (version > 0),
  plan_id uuid not null references public.saas_plans(id) on delete restrict,
  plan_code text not null,
  plan_version integer not null,
  plan_name text not null,
  billing_period text not null check (billing_period in ('monthly','quarterly','yearly')),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  agreed_amount numeric(18,2) not null check (agreed_amount > 0 and agreed_amount=round(agreed_amount,2)),
  features_snapshot jsonb not null check (jsonb_typeof(features_snapshot)='object'),
  starts_on date not null,
  ends_on date not null,
  payment_due_on date not null,
  finance_obligation_id uuid references public.finance_obligations(id) on delete restrict,
  status text not null default 'current' check (status in ('current','historical')),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (ends_on >= starts_on and payment_due_on >= starts_on),
  unique(subscription_id,version),
  unique(id,subscription_id,company_id),
  foreign key(subscription_id,company_id) references public.saas_subscriptions(id,company_id) on delete restrict
);
create unique index saas_subscription_one_current_term_idx on public.saas_subscription_terms(subscription_id) where status='current';
create index saas_terms_end_date_idx on public.saas_subscription_terms(company_id,ends_on) where status='current';

create table public.saas_subscription_payments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  subscription_id uuid not null,
  term_id uuid not null,
  obligation_id uuid not null references public.finance_obligations(id) on delete restrict,
  operation_id uuid not null references public.finance_operations(id) on delete restrict,
  idempotency_key uuid not null,
  amount numeric(18,2) not null check (amount > 0 and amount=round(amount,2)),
  external_reference text,
  paid_at timestamptz not null,
  recorded_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(company_id,idempotency_key),
  unique(obligation_id,operation_id),
  foreign key(subscription_id,company_id) references public.saas_subscriptions(id,company_id) on delete restrict,
  foreign key(term_id,subscription_id,company_id) references public.saas_subscription_terms(id,subscription_id,company_id) on delete restrict
);
create index saas_payments_subscription_idx on public.saas_subscription_payments(subscription_id,paid_at desc);

create table public.saas_subscription_events (
  id bigint generated always as identity primary key,
  company_id uuid not null references public.companies(id) on delete restrict,
  subscription_id uuid not null,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  event_type text not null check (event_type in ('formalized','renewed','status_changed')),
  from_status text,
  to_status text,
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details)='object'),
  created_at timestamptz not null default now(),
  foreign key(subscription_id,company_id) references public.saas_subscriptions(id,company_id) on delete restrict
);

create table public.saas_support_tickets (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  subscription_id uuid not null,
  title text not null check (length(trim(title)) between 4 and 180),
  description text not null check (length(trim(description)) between 10 and 4000),
  channel text not null check (channel in ('email','phone','whatsapp','in_person','other')),
  category text not null check (length(trim(category)) between 2 and 80),
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  status text not null default 'open' check (status in ('open','in_progress','waiting_customer','resolved','closed')),
  assigned_to uuid not null references public.profiles(id) on delete restrict,
  created_by uuid not null references public.profiles(id) on delete restrict,
  due_at timestamptz,
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key(subscription_id,company_id) references public.saas_subscriptions(id,company_id) on delete restrict
);
create index saas_tickets_queue_idx on public.saas_support_tickets(company_id,status,priority,updated_at desc);
create index saas_tickets_assigned_idx on public.saas_support_tickets(assigned_to,status,due_at);

create table public.saas_ticket_events (
  id bigint generated always as identity primary key,
  company_id uuid not null references public.companies(id) on delete restrict,
  ticket_id uuid not null references public.saas_support_tickets(id) on delete restrict,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  event_type text not null check (event_type in ('created','updated','status_changed','reassigned','note')),
  old_status text,
  new_status text,
  old_assignee uuid references public.profiles(id) on delete restrict,
  new_assignee uuid references public.profiles(id) on delete restrict,
  note text not null default '' check (length(note)<=2000),
  created_at timestamptz not null default now()
);

alter table public.resource_department_scopes drop constraint resource_department_scopes_resource_type_check;
alter table public.resource_department_scopes add constraint resource_department_scopes_resource_type_check
  check (resource_type in ('people','prospects','opportunities','activities','contracts','crm_tasks','finance_accounts','finance_operations','finance_obligations','budgets','documents','saas_plans','saas_subscriptions','saas_support_tickets'));

create or replace function public.saas_department_scope_allows(p_company uuid,p_type text,p_id uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select case when exists(select 1 from public.resource_department_scopes s where s.company_id=p_company and s.resource_type=p_type and s.resource_id=p_id)
   then exists(select 1 from public.resource_department_scopes s where s.company_id=p_company and s.resource_type=p_type and s.resource_id=p_id
     and (public.has_department_permission('saas.read',p_company,s.department_id) or public.has_department_permission('saas.manage',p_company,s.department_id)))
   else public.has_permission('saas.read',p_company) or public.has_permission('saas.manage',p_company) end;
$$;
revoke all on function public.saas_department_scope_allows(uuid,text,uuid) from public,anon;
grant execute on function public.saas_department_scope_allows(uuid,text,uuid) to authenticated;

create or replace function public.list_saas_companies()
returns table(id uuid,name text,currency_code text)
language sql stable security definer set search_path='' as $$
 select c.id,c.name,c.currency_code from public.companies c where c.status='active'
 and (public.has_permission('saas.read',c.id) or public.has_permission('saas.manage',c.id)) order by c.name;
$$;
revoke all on function public.list_saas_companies() from public,anon;
grant execute on function public.list_saas_companies() to authenticated;

alter table public.saas_plans enable row level security;
alter table public.saas_subscriptions enable row level security;
alter table public.saas_subscription_terms enable row level security;
alter table public.saas_subscription_payments enable row level security;
alter table public.saas_subscription_events enable row level security;
alter table public.saas_support_tickets enable row level security;
alter table public.saas_ticket_events enable row level security;
revoke all on public.saas_plans,public.saas_subscriptions,public.saas_subscription_terms,public.saas_subscription_payments,public.saas_subscription_events,public.saas_support_tickets,public.saas_ticket_events from public,anon,authenticated;
grant select on public.saas_plans,public.saas_subscriptions,public.saas_subscription_terms,public.saas_subscription_payments,public.saas_subscription_events,public.saas_support_tickets,public.saas_ticket_events to authenticated;
create policy saas_plans_read on public.saas_plans for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_subscriptions_read on public.saas_subscriptions for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_terms_read on public.saas_subscription_terms for select to authenticated using (exists(select 1 from public.saas_subscriptions s where s.id=subscription_id and (public.has_permission('saas.read',s.company_id) or public.has_permission('saas.manage',s.company_id))));
create policy saas_payments_read on public.saas_subscription_payments for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_subscription_events_read on public.saas_subscription_events for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_tickets_read on public.saas_support_tickets for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_ticket_events_read on public.saas_ticket_events for select to authenticated using (public.has_permission('saas.read',company_id) or public.has_permission('saas.manage',company_id));
create policy saas_plan_department_scope on public.saas_plans as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_plans',id)) with check(public.saas_department_scope_allows(company_id,'saas_plans',id));
create policy saas_subscription_department_scope on public.saas_subscriptions as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_subscriptions',id)) with check(public.saas_department_scope_allows(company_id,'saas_subscriptions',id));
create policy saas_ticket_department_scope on public.saas_support_tickets as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_support_tickets',id)) with check(public.saas_department_scope_allows(company_id,'saas_support_tickets',id));
create policy saas_terms_department_scope on public.saas_subscription_terms as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id)) with check(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id));
create policy saas_payments_department_scope on public.saas_subscription_payments as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id)) with check(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id));
create policy saas_events_department_scope on public.saas_subscription_events as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id)) with check(public.saas_department_scope_allows(company_id,'saas_subscriptions',subscription_id));
create policy saas_ticket_events_department_scope on public.saas_ticket_events as restrictive for all to authenticated using(public.saas_department_scope_allows(company_id,'saas_support_tickets',ticket_id)) with check(public.saas_department_scope_allows(company_id,'saas_support_tickets',ticket_id));

create or replace function public.create_saas_plan(p_id uuid,p_company uuid,p_code text,p_name text,p_description text,p_currency text,p_period text,p_amount numeric,p_features jsonb)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); next_version integer;
begin
 if actor is null or not public.has_permission('saas.manage',p_company) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_code is null or p_code !~ '^[A-Z0-9_-]{2,40}$' or p_name is null or length(trim(p_name)) not between 2 and 120 or p_period is null or p_period not in ('monthly','quarterly','yearly') or p_currency is null or p_currency !~ '^[A-Z]{3}$' or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or jsonb_typeof(p_features) is distinct from 'object' then raise exception 'invalid plan' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended(p_company::text||':'||p_code,0));
 select coalesce(max(version),0)+1 into next_version from public.saas_plans where company_id=p_company and plan_code=p_code;
 insert into public.saas_plans(id,company_id,plan_code,version,name,description,currency_code,billing_period,amount,features,created_by)
 values(p_id,p_company,p_code, next_version,trim(p_name),coalesce(trim(p_description),''),p_currency,p_period,p_amount,p_features,actor);
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.plan.created','saas_plan',p_id::text,p_company,jsonb_build_object('code',p_code,'version',next_version));
 return p_id;
end;$$;
revoke all on function public.create_saas_plan(uuid,uuid,text,text,text,text,text,numeric,jsonb) from public,anon;
grant execute on function public.create_saas_plan(uuid,uuid,text,text,text,text,text,numeric,jsonb) to authenticated;

create or replace function public.activate_saas_plan(p_plan uuid)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); plan public.saas_plans%rowtype;
begin
 select * into plan from public.saas_plans where id=p_plan for update;
 if actor is null or plan.id is null or not public.has_permission('saas.manage',plan.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if plan.status<>'draft' then raise exception 'plan is not a draft' using errcode='23514'; end if;
 perform pg_advisory_xact_lock(hashtextextended(plan.company_id::text||':'||plan.plan_code,0));
 update public.saas_plans set status='archived' where company_id=plan.company_id and plan_code=plan.plan_code and status='active';
 update public.saas_plans set status='active',activated_at=now() where id=plan.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.plan.activated','saas_plan',plan.id::text,plan.company_id,jsonb_build_object('version',plan.version));
end;$$;
revoke all on function public.activate_saas_plan(uuid) from public,anon;
grant execute on function public.activate_saas_plan(uuid) to authenticated;

create or replace function public.list_saas_customers(p_company uuid)
returns table(contract_id uuid,prospect_id uuid,customer_name text,responsible_id uuid)
language sql stable security definer set search_path='' as $$
 select c.id,p.id,person.full_name,c.responsible_id
 from public.contracts c join public.prospects p on p.id=c.prospect_id and p.company_id=c.company_id
 join public.opportunities o on o.id=c.opportunity_id and o.company_id=c.company_id
 join public.people person on person.id=p.person_id and person.company_id=p.company_id
 where c.company_id=p_company and c.status<>'cancelled' and o.stage='won'
   and (public.has_permission('saas.read',p_company) or public.has_permission('saas.manage',p_company))
   and public.saas_department_scope_allows(p_company,'contracts',c.id)
 order by person.full_name,c.created_at desc;
$$;
revoke all on function public.list_saas_customers(uuid) from public,anon;
grant execute on function public.list_saas_customers(uuid) to authenticated;

create or replace function public.list_saas_assignees(p_company uuid)
returns table(user_id uuid,display_name text)
language sql stable security definer set search_path='' as $$
 select distinct p.id,coalesce(p.display_name,'Usuario CRM')
 from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active'
 join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in ('saas.read','saas.manage')
 where p.account_status='active' and (m.company_id is null or m.company_id=p_company) and m.taxpayer_id is null and m.resource_type is null
  and (public.has_permission('saas.read',p_company) or public.has_permission('saas.manage',p_company))
 order by coalesce(p.display_name,'Usuario CRM');
$$;
revoke all on function public.list_saas_assignees(uuid) from public,anon;
grant execute on function public.list_saas_assignees(uuid) to authenticated;

create or replace function public.create_saas_subscription(p_id uuid,p_company uuid,p_contract uuid,p_plan uuid,p_responsible uuid,p_starts date,p_ends date,p_due date,p_amount numeric)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); contract_row public.contracts%rowtype; plan public.saas_plans%rowtype; customer_id uuid; customer_label text; term_id uuid:=gen_random_uuid(); obligation_id uuid:=gen_random_uuid();
begin
 select * into contract_row from public.contracts where id=p_contract and company_id=p_company and status<>'cancelled';
 select * into plan from public.saas_plans where id=p_plan and company_id=p_company and status='active';
 if actor is null or contract_row.id is null or plan.id is null or not public.has_permission('saas.manage',p_company) or not public.has_permission('finance.write',p_company) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or source unavailable' using errcode='42501'; end if;
 if not exists(select 1 from public.opportunities o where o.id=contract_row.opportunity_id and o.stage='won') or not public.saas_department_scope_allows(p_company,'contracts',p_contract) then raise exception 'contract is not eligible' using errcode='23514'; end if;
 if p_starts is null or p_ends<p_starts or p_due<p_starts or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) then raise exception 'invalid subscription terms' using errcode='22023'; end if;
 select p.person_id,person.full_name into customer_id,customer_label from public.prospects p join public.people person on person.id=p.person_id where p.id=contract_row.prospect_id and p.company_id=p_company and person.company_id=p_company;
 if customer_id is null or not exists(select 1 from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active' join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in ('saas.read','saas.manage') where p.id=p_responsible and p.account_status='active' and (m.company_id is null or m.company_id=p_company) and m.taxpayer_id is null and m.resource_type is null) then raise exception 'customer or responsible unavailable' using errcode='23503'; end if;
 insert into public.saas_subscriptions(id,company_id,contract_id,customer_person_id,customer_name,responsible_id,created_by)
 values(p_id,p_company,p_contract,customer_id,customer_label,p_responsible,actor);
 insert into public.saas_subscription_terms(id,company_id,subscription_id,version,plan_id,plan_code,plan_version,plan_name,billing_period,currency_code,agreed_amount,features_snapshot,starts_on,ends_on,payment_due_on,finance_obligation_id,created_by)
 values(term_id,p_company,p_id,1,plan.id,plan.plan_code,plan.version,plan.name,plan.billing_period,plan.currency_code,p_amount,plan.features,p_starts,p_ends,p_due,null,actor);
 insert into public.finance_obligations(id,company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
 values(obligation_id,p_company,'receivable','Suscripción SaaS '||plan.name,customer_label,p_amount,p_due,'saas_subscription_term',term_id,actor);
 update public.saas_subscription_terms set finance_obligation_id=obligation_id where id=term_id;
 update public.contracts set status='active' where id=p_contract and status='draft';
 insert into public.saas_subscription_events(company_id,subscription_id,actor_id,event_type,to_status,details) values(p_company,p_id,actor,'formalized','pending_activation',jsonb_build_object('term_id',term_id,'obligation_id',obligation_id,'plan_version',plan.version));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.subscription.formalized','saas_subscription',p_id::text,p_company,jsonb_build_object('contract_id',p_contract,'term_id',term_id,'obligation_id',obligation_id));
 return p_id;
end;$$;
revoke all on function public.create_saas_subscription(uuid,uuid,uuid,uuid,uuid,date,date,date,numeric) from public,anon;
grant execute on function public.create_saas_subscription(uuid,uuid,uuid,uuid,uuid,date,date,date,numeric) to authenticated;

create or replace function public.renew_saas_subscription(p_id uuid,p_plan uuid,p_starts date,p_ends date,p_due date,p_amount numeric)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); subscription public.saas_subscriptions%rowtype; previous public.saas_subscription_terms%rowtype; plan public.saas_plans%rowtype; term_id uuid:=gen_random_uuid(); obligation_id uuid:=gen_random_uuid(); next_version integer; pending numeric; next_status text;
begin
 select * into subscription from public.saas_subscriptions where id=p_id for update;
 select * into previous from public.saas_subscription_terms where subscription_id=p_id and status='current' for update;
 select * into plan from public.saas_plans where id=p_plan and status='active' and company_id=subscription.company_id;
 if actor is null or subscription.id is null or previous.id is null or plan.id is null or subscription.status='cancelled' or not public.has_permission('saas.manage',subscription.company_id) or not public.has_permission('finance.write',subscription.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or subscription unavailable' using errcode='42501'; end if;
 if p_starts<>previous.ends_on+1 or p_ends<p_starts or p_due<p_starts or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) then raise exception 'invalid renewal period' using errcode='22023'; end if;
 select greatest(o.total_amount-coalesce(sum(a.amount),0),0) into pending from public.finance_obligations o left join public.obligation_allocations a on a.obligation_id=o.id where o.id=previous.finance_obligation_id group by o.total_amount;
 if coalesce(pending,0)>0 then raise exception 'previous subscription obligation is unsettled' using errcode='23514'; end if;
 select max(version)+1 into next_version from public.saas_subscription_terms where subscription_id=p_id;
 update public.saas_subscription_terms set status='historical' where id=previous.id;
 insert into public.saas_subscription_terms(id,company_id,subscription_id,version,plan_id,plan_code,plan_version,plan_name,billing_period,currency_code,agreed_amount,features_snapshot,starts_on,ends_on,payment_due_on,finance_obligation_id,created_by)
 values(term_id,subscription.company_id,p_id,next_version,plan.id,plan.plan_code,plan.version,plan.name,plan.billing_period,plan.currency_code,p_amount,plan.features,p_starts,p_ends,p_due,null,actor);
 insert into public.finance_obligations(id,company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
 values(obligation_id,subscription.company_id,'receivable','Renovación SaaS '||plan.name,subscription.customer_name,p_amount,p_due,'saas_subscription_term',term_id,actor);
 update public.saas_subscription_terms set finance_obligation_id=obligation_id where id=term_id;
 next_status:=case when subscription.status='expired' then 'pending_activation' else subscription.status end;
 update public.saas_subscriptions set status=next_status where id=p_id;
 insert into public.saas_subscription_events(company_id,subscription_id,actor_id,event_type,from_status,to_status,details) values(subscription.company_id,p_id,actor,'renewed',subscription.status,next_status,jsonb_build_object('term_id',term_id,'previous_term_id',previous.id,'obligation_id',obligation_id,'plan_version',plan.version));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.subscription.renewed','saas_subscription',p_id::text,subscription.company_id,jsonb_build_object('term_id',term_id,'version',next_version,'obligation_id',obligation_id));
 return term_id;
end;$$;
revoke all on function public.renew_saas_subscription(uuid,uuid,date,date,date,numeric) from public,anon;
grant execute on function public.renew_saas_subscription(uuid,uuid,date,date,date,numeric) to authenticated;

create or replace function public.set_saas_subscription_status(p_subscription uuid,p_status text,p_note text default '')
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); s public.saas_subscriptions%rowtype; current_end date; allowed boolean:=false;
begin
 select * into s from public.saas_subscriptions where id=p_subscription for update;
 select ends_on into current_end from public.saas_subscription_terms where subscription_id=p_subscription and status='current';
 if actor is null or s.id is null or not public.has_permission('saas.manage',s.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 allowed := (s.status='pending_activation' and p_status in ('active','cancelled')) or (s.status='active' and p_status in ('suspended','cancelled','expired')) or (s.status='suspended' and p_status in ('active','cancelled','expired'));
 if not allowed or p_note is null or length(trim(p_note))<3 or length(p_note)>500 then raise exception 'invalid status transition or reason' using errcode='22023'; end if;
 if p_status='expired' and (current_end is null or current_end>=(now() at time zone 'America/Lima')::date) then raise exception 'subscription term has not expired' using errcode='23514'; end if;
 update public.saas_subscriptions set status=p_status where id=s.id;
 insert into public.saas_subscription_events(company_id,subscription_id,actor_id,event_type,from_status,to_status,details) values(s.company_id,s.id,actor,'status_changed',s.status,p_status,jsonb_build_object('note',trim(p_note)));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.subscription.status_changed','saas_subscription',s.id::text,s.company_id,jsonb_build_object('from',s.status,'to',p_status,'reason',trim(p_note)));
end;$$;
revoke all on function public.set_saas_subscription_status(uuid,text,text) from public,anon;
grant execute on function public.set_saas_subscription_status(uuid,text,text) to authenticated;

create or replace function public.record_saas_payment(p_id uuid,p_key uuid,p_subscription uuid,p_term uuid,p_account uuid,p_category uuid,p_amount numeric,p_reference text,p_paid_at timestamptz)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); s public.saas_subscriptions%rowtype; term public.saas_subscription_terms%rowtype; obligation public.finance_obligations%rowtype; existing public.saas_subscription_payments%rowtype; operation public.finance_operations%rowtype; account_currency text; allocated numeric; operation_id uuid;
begin
 select * into s from public.saas_subscriptions where id=p_subscription for update;
 if actor is null or p_id is null or p_key is null or p_paid_at is null or s.id is null or not public.has_permission('saas.manage',s.company_id) or not public.has_permission('finance.write',s.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized or subscription unavailable' using errcode='42501'; end if;
 if p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or p_reference is null or length(trim(p_reference))<2 or length(p_reference)>180 then raise exception 'invalid payment' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended(s.company_id::text||p_key::text,0));
 select * into existing from public.saas_subscription_payments where company_id=s.company_id and idempotency_key=p_key;
 if found then
  select * into operation from public.finance_operations where id=existing.operation_id;
  if existing.subscription_id<>p_subscription or existing.term_id<>p_term or existing.amount<>p_amount or existing.external_reference is distinct from nullif(trim(p_reference),'') or operation.account_id is distinct from p_account or operation.category_id is distinct from p_category or operation.occurred_at is distinct from p_paid_at then raise exception 'idempotency conflict' using errcode='23505'; end if;
  return existing.id;
 end if;
 select * into term from public.saas_subscription_terms where id=p_term and subscription_id=p_subscription and status='current';
 if term.id is null or term.finance_obligation_id is null then raise exception 'term unavailable' using errcode='23503'; end if;
 select * into obligation from public.finance_obligations where id=term.finance_obligation_id and company_id=s.company_id and obligation_type='receivable' for update;
 select currency_code into account_currency from public.finance_accounts where id=p_account and company_id=s.company_id and active;
 if obligation.id is null or account_currency is distinct from term.currency_code then raise exception 'invalid payment' using errcode='22023'; end if;
 select coalesce(sum(a.amount),0) into allocated from public.obligation_allocations a where a.obligation_id=obligation.id;
 if allocated+p_amount>obligation.total_amount then raise exception 'payment exceeds outstanding obligation' using errcode='22003'; end if;
 operation_id:=public.record_finance_operation(p_key,s.company_id,p_account,'income',p_amount,p_category,null,p_reference,p_paid_at);
 perform public.allocate_obligation(obligation.id,operation_id,p_amount);
 insert into public.saas_subscription_payments(id,company_id,subscription_id,term_id,obligation_id,operation_id,idempotency_key,amount,external_reference,paid_at,recorded_by)
 values(p_id,s.company_id,p_subscription,p_term,obligation.id,operation_id,p_key,p_amount,trim(p_reference),p_paid_at,actor);
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.payment.recorded','saas_subscription_payment',p_id::text,s.company_id,jsonb_build_object('subscription_id',p_subscription,'term_id',p_term,'obligation_id',obligation.id,'operation_id',operation_id,'amount',p_amount));
 return p_id;
end;$$;
revoke all on function public.record_saas_payment(uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,timestamptz) from public,anon;
grant execute on function public.record_saas_payment(uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,timestamptz) to authenticated;

create or replace function public.create_saas_ticket(p_id uuid,p_subscription uuid,p_title text,p_description text,p_channel text,p_category text,p_priority text,p_assigned uuid,p_due_at timestamptz)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); s public.saas_subscriptions%rowtype;
begin
 select * into s from public.saas_subscriptions where id=p_subscription;
 if actor is null or s.id is null or not public.has_permission('saas.manage',s.company_id) or not public.saas_department_scope_allows(s.company_id,'saas_subscriptions',s.id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_title is null or length(trim(p_title)) not between 4 and 180 or p_description is null or length(trim(p_description)) not between 10 and 4000 or p_channel is null or p_channel not in ('email','phone','whatsapp','in_person','other') or p_category is null or length(trim(p_category)) not between 2 and 80 or p_priority is null or p_priority not in ('low','normal','high','urgent') then raise exception 'invalid ticket' using errcode='22023'; end if;
 if not exists(select 1 from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active' join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in ('saas.read','saas.manage') where p.id=p_assigned and p.account_status='active' and (m.company_id is null or m.company_id=s.company_id) and m.taxpayer_id is null and m.resource_type is null) then raise exception 'assignee unavailable' using errcode='23503'; end if;
 insert into public.saas_support_tickets(id,company_id,subscription_id,title,description,channel,category,priority,assigned_to,created_by,due_at) values(p_id,s.company_id,p_subscription,trim(p_title),trim(p_description),p_channel,trim(p_category),p_priority,p_assigned,actor,p_due_at);
 insert into public.saas_ticket_events(company_id,ticket_id,actor_id,event_type,new_status,new_assignee,note) values(s.company_id,p_id,actor,'created','open',p_assigned,trim(p_description));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.ticket.created','saas_support_ticket',p_id::text,s.company_id,jsonb_build_object('subscription_id',p_subscription,'priority',p_priority,'assigned_to',p_assigned));
 return p_id;
end;$$;
revoke all on function public.create_saas_ticket(uuid,uuid,text,text,text,text,text,uuid,timestamptz) from public,anon;
grant execute on function public.create_saas_ticket(uuid,uuid,text,text,text,text,text,uuid,timestamptz) to authenticated;

create or replace function public.update_saas_ticket(p_ticket uuid,p_status text,p_assigned uuid,p_note text)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); ticket public.saas_support_tickets%rowtype; event_type text;
begin
 select * into ticket from public.saas_support_tickets where id=p_ticket for update;
 if actor is null or ticket.id is null or not public.has_permission('saas.manage',ticket.company_id) or not public.saas_department_scope_allows(ticket.company_id,'saas_support_tickets',ticket.id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('open','in_progress','waiting_customer','resolved','closed') or p_note is null or length(p_note)>2000 then raise exception 'invalid ticket update' using errcode='22023'; end if;
 if p_assigned is not null and not exists(select 1 from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active' join public.role_permissions rp on rp.role_id=m.role_id and rp.permission in ('saas.read','saas.manage') where p.id=p_assigned and p.account_status='active' and (m.company_id is null or m.company_id=ticket.company_id) and m.taxpayer_id is null and m.resource_type is null) then raise exception 'assignee unavailable' using errcode='23503'; end if;
 event_type:=case when ticket.status<>p_status then 'status_changed' when p_assigned is not null and ticket.assigned_to<>p_assigned then 'reassigned' else 'note' end;
 update public.saas_support_tickets set status=p_status,assigned_to=coalesce(p_assigned,assigned_to),resolved_at=case when p_status in ('resolved','closed') then coalesce(resolved_at,now()) else null end,updated_at=now() where id=ticket.id;
 insert into public.saas_ticket_events(company_id,ticket_id,actor_id,event_type,old_status,new_status,old_assignee,new_assignee,note) values(ticket.company_id,ticket.id,actor,event_type,ticket.status,p_status,ticket.assigned_to,coalesce(p_assigned,ticket.assigned_to),trim(p_note));
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'saas.ticket.updated','saas_support_ticket',ticket.id::text,ticket.company_id,jsonb_build_object('from_status',ticket.status,'to_status',p_status,'assigned_to',coalesce(p_assigned,ticket.assigned_to)));
end;$$;
revoke all on function public.update_saas_ticket(uuid,text,uuid,text) from public,anon;
grant execute on function public.update_saas_ticket(uuid,text,uuid,text) to authenticated;

create or replace function public.saas_subscription_balances(p_company uuid)
returns table(subscription_id uuid,term_id uuid,obligation_id uuid,total_amount numeric,allocated_amount numeric,outstanding_amount numeric,due_date date)
language sql stable security definer set search_path='' as $$
 select s.id,t.id,o.id,o.total_amount,coalesce(sum(a.amount),0)::numeric(18,2),greatest(o.total_amount-coalesce(sum(a.amount),0),0)::numeric(18,2),o.due_date
 from public.saas_subscriptions s join public.saas_subscription_terms t on t.subscription_id=s.id and t.status='current'
 join public.finance_obligations o on o.id=t.finance_obligation_id left join public.obligation_allocations a on a.obligation_id=o.id
 where s.company_id=p_company and (public.has_permission('saas.read',p_company) or public.has_permission('saas.manage',p_company)) and public.saas_department_scope_allows(p_company,'saas_subscriptions',s.id)
 group by s.id,t.id,o.id;
$$;
revoke all on function public.saas_subscription_balances(uuid) from public,anon;
grant execute on function public.saas_subscription_balances(uuid) to authenticated;

create or replace function public.saas_renewal_alerts(p_company uuid,p_days integer default 30)
returns table(subscription_id uuid,customer_name text,responsible_id uuid,ends_on date,obligation_id uuid,outstanding_amount numeric,due_date date)
language sql stable security definer set search_path='' as $$
 select s.id,s.customer_name,s.responsible_id,t.ends_on,t.finance_obligation_id,
  greatest(o.total_amount-coalesce(sum(a.amount),0),0)::numeric(18,2),o.due_date
 from public.saas_subscriptions s join public.saas_subscription_terms t on t.subscription_id=s.id and t.status='current'
 left join public.finance_obligations o on o.id=t.finance_obligation_id left join public.obligation_allocations a on a.obligation_id=o.id
 where s.company_id=p_company and s.status in ('pending_activation','active','suspended') and p_days between 0 and 365
  and t.ends_on<=(now() at time zone 'America/Lima')::date+p_days and (public.has_permission('saas.read',p_company) or public.has_permission('saas.manage',p_company)) and public.saas_department_scope_allows(p_company,'saas_subscriptions',s.id)
 group by s.id,t.ends_on,t.finance_obligation_id,o.total_amount,o.due_date order by t.ends_on;
$$;
revoke all on function public.saas_renewal_alerts(uuid,integer) from public,anon;
grant execute on function public.saas_renewal_alerts(uuid,integer) to authenticated;
