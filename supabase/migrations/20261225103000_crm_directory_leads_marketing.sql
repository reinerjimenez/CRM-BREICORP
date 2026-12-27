create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  name text not null,
  status text not null default 'active' check (status in ('active', 'paused', 'closed')),
  cost numeric(18,2) not null default 0 check (cost >= 0),
  currency_code text not null default 'PEN' check (currency_code ~ '^[A-Z]{3}$'),
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now()
);

create table public.people (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  full_name text not null check (length(trim(full_name)) between 2 and 160),
  document_type text,
  document_number text,
  document_normalized text generated always as (nullif(upper(regexp_replace(coalesce(document_number, ''), '[^[:alnum:]]', '', 'g')), '')) stored,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  check ((document_type is null) = (document_number is null)),
  unique(company_id, document_type, document_normalized)
);

create table public.contact_points (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  kind text not null check (kind in ('email', 'phone')),
  value text not null check (length(trim(value)) between 3 and 254),
  created_at timestamptz not null default now(),
  unique(person_id, kind, value)
);

create table public.prospects (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  person_id uuid not null references public.people(id) on delete restrict,
  owner_id uuid not null references public.profiles(id) on delete restrict,
  campaign_id uuid references public.campaigns(id) on delete restrict,
  source text not null default 'manual',
  status text not null default 'new' check (status in ('new', 'contacted', 'qualified', 'proposal', 'won', 'lost', 'cancelled')),
  created_at timestamptz not null default now(),
  unique(id, company_id)
);
create index prospects_company_created_idx on public.prospects(company_id, created_at desc, id desc);
create index prospects_owner_idx on public.prospects(owner_id, created_at desc);

create table public.opportunities (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  campaign_id uuid references public.campaigns(id) on delete restrict,
  assigned_to uuid not null references public.profiles(id) on delete restrict,
  stage text not null default 'new' check (stage in ('new', 'contacted', 'qualified', 'proposal', 'won', 'lost', 'cancelled')),
  estimated_value numeric(18,2) check (estimated_value is null or estimated_value >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(prospect_id),
  foreign key (prospect_id, company_id) references public.prospects(id, company_id) on delete restrict
);
create index opportunities_assignee_idx on public.opportunities(assigned_to, updated_at desc);

create table public.activities (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  opportunity_id uuid references public.opportunities(id) on delete restrict,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  kind text not null check (kind in ('call', 'email', 'meeting', 'note', 'status_change')),
  summary text not null check (length(trim(summary)) between 1 and 500),
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index activities_prospect_history_idx on public.activities(prospect_id, occurred_at desc, id desc);

create table public.contracts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  opportunity_id uuid not null unique references public.opportunities(id) on delete restrict,
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  campaign_id uuid references public.campaigns(id) on delete restrict,
  responsible_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'draft' check (status in ('draft', 'active', 'cancelled')),
  created_at timestamptz not null default now()
);

create table public.crm_tasks (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete restrict,
  prospect_id uuid not null references public.prospects(id) on delete restrict,
  assigned_to uuid not null references public.profiles(id) on delete restrict,
  created_by uuid not null references public.profiles(id) on delete restrict,
  title text not null check (length(trim(title)) between 2 and 160),
  due_at timestamptz not null,
  status text not null default 'open' check (status in ('open', 'completed', 'cancelled')),
  created_at timestamptz not null default now()
);
create index crm_tasks_due_idx on public.crm_tasks(assigned_to, due_at) where status = 'open';

create function public.create_campaign(p_company_id uuid, p_name text, p_cost numeric default 0)
returns uuid language plpgsql security definer set search_path = '' as $$
declare campaign_id uuid; current_actor uuid := (select auth.uid());
begin
  if current_actor is null or not public.has_permission('crm.create', p_company_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  insert into public.campaigns(company_id, name, cost, created_by) values (p_company_id, trim(p_name), p_cost, current_actor) returning id into campaign_id;
  return campaign_id;
end;
$$;
revoke all on function public.create_campaign(uuid, text, numeric) from public, anon;
grant execute on function public.create_campaign(uuid, text, numeric) to authenticated;

create function public.create_follow_up(p_prospect_id uuid, p_title text, p_due_at timestamptz)
returns uuid language plpgsql security definer set search_path = '' as $$
declare task_id uuid; current_actor uuid := (select auth.uid()); target_company uuid; prospect_owner uuid;
begin
  select p.company_id, p.owner_id into target_company, prospect_owner from public.prospects p where p.id = p_prospect_id;
  if current_actor is null or target_company is null or not public.has_permission('crm.create', target_company)
    or (prospect_owner <> current_actor and not public.has_permission('crm.read', target_company, null, 'prospect', p_prospect_id)) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  insert into public.crm_tasks(company_id, prospect_id, assigned_to, created_by, title, due_at)
  values (target_company, p_prospect_id, current_actor, current_actor, trim(p_title), p_due_at) returning id into task_id;
  insert into public.activities(company_id, prospect_id, actor_id, kind, summary)
  values (target_company, p_prospect_id, current_actor, 'note', 'Seguimiento programado: ' || trim(p_title));
  return task_id;
end;
$$;
revoke all on function public.create_follow_up(uuid, text, timestamptz) from public, anon;
grant execute on function public.create_follow_up(uuid, text, timestamptz) to authenticated;

create function public.create_prospect(p_company_id uuid, p_full_name text, p_document_type text default null, p_document_number text default null, p_email text default null, p_phone text default null, p_campaign_id uuid default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare new_person_id uuid; new_prospect_id uuid; current_actor uuid := (select auth.uid());
begin
  if current_actor is null or not public.has_permission('crm.create', p_company_id) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_campaign_id is not null and not exists (select 1 from public.campaigns c where c.id = p_campaign_id and c.company_id = p_company_id) then
    raise exception 'invalid campaign' using errcode = '23503';
  end if;
  insert into public.people(company_id, full_name, document_type, document_number, created_by)
  values (p_company_id, trim(p_full_name), nullif(trim(p_document_type), ''), nullif(trim(p_document_number), ''), current_actor)
  returning id into new_person_id;
  if nullif(trim(p_email), '') is not null then insert into public.contact_points(person_id, kind, value) values (new_person_id, 'email', lower(trim(p_email))); end if;
  if nullif(trim(p_phone), '') is not null then insert into public.contact_points(person_id, kind, value) values (new_person_id, 'phone', trim(p_phone)); end if;
  insert into public.prospects(company_id, person_id, owner_id, campaign_id)
  values (p_company_id, new_person_id, current_actor, p_campaign_id) returning id into new_prospect_id;
  insert into public.opportunities(company_id, prospect_id, campaign_id, assigned_to)
  values (p_company_id, new_prospect_id, p_campaign_id, current_actor);
  insert into public.activities(company_id, prospect_id, actor_id, kind, summary)
  values (p_company_id, new_prospect_id, current_actor, 'status_change', 'Prospecto creado');
  return new_prospect_id;
end;
$$;
revoke all on function public.create_prospect(uuid, text, text, text, text, text, uuid) from public, anon;
grant execute on function public.create_prospect(uuid, text, text, text, text, text, uuid) to authenticated;

create function public.create_contract_on_win() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.stage is distinct from 'won' and new.stage = 'won' then
    insert into public.contracts(company_id, opportunity_id, prospect_id, campaign_id, responsible_id)
    values (new.company_id, new.id, new.prospect_id, new.campaign_id, new.assigned_to)
    on conflict (opportunity_id) do nothing;
    update public.prospects set status = 'won' where id = new.prospect_id;
    insert into public.activities(company_id, prospect_id, opportunity_id, actor_id, kind, summary)
    values (new.company_id, new.prospect_id, new.id, new.assigned_to, 'status_change', 'Oportunidad ganada; contrato creado');
  end if;
  return new;
end;
$$;
create trigger opportunity_win_contract after update of stage on public.opportunities for each row execute function public.create_contract_on_win();
revoke all on function public.create_contract_on_win() from public, anon, authenticated;

alter table public.campaigns enable row level security;
alter table public.people enable row level security;
alter table public.contact_points enable row level security;
alter table public.prospects enable row level security;
alter table public.opportunities enable row level security;
alter table public.activities enable row level security;
alter table public.contracts enable row level security;
alter table public.crm_tasks enable row level security;

revoke all on public.campaigns, public.people, public.contact_points, public.prospects, public.opportunities, public.activities, public.contracts, public.crm_tasks from anon, authenticated;
grant select on public.campaigns, public.people, public.contact_points, public.prospects, public.opportunities, public.activities, public.contracts, public.crm_tasks to authenticated;
grant update (stage) on public.opportunities to authenticated;

create policy campaigns_read on public.campaigns for select to authenticated using (public.has_permission('crm.read', company_id));
create policy people_read_scope on public.people for select to authenticated using (created_by = (select auth.uid()) or public.has_permission('crm.read', company_id));
create policy contact_points_read_scope on public.contact_points for select to authenticated using (exists (select 1 from public.people p where p.id = person_id));
create policy prospects_read_scope on public.prospects for select to authenticated using (owner_id = (select auth.uid()) or public.has_permission('crm.read', company_id, null, 'prospect', id));
create policy opportunities_read_scope on public.opportunities for select to authenticated using (assigned_to = (select auth.uid()) or public.has_permission('crm.read', company_id, null, 'opportunity', id));
create policy opportunities_update_assigned on public.opportunities for update to authenticated using (assigned_to = (select auth.uid()) or public.has_permission('crm.manage', company_id, null, 'opportunity', id)) with check (assigned_to = (select auth.uid()) or public.has_permission('crm.manage', company_id, null, 'opportunity', id));
create policy activities_read_scope on public.activities for select to authenticated using (actor_id = (select auth.uid()) or public.has_permission('crm.read', company_id, null, 'prospect', prospect_id));
create policy contracts_read_scope on public.contracts for select to authenticated using (responsible_id = (select auth.uid()) or public.has_permission('crm.read', company_id, null, 'prospect', prospect_id));
create policy crm_tasks_read_scope on public.crm_tasks for select to authenticated using (assigned_to = (select auth.uid()) or public.has_permission('crm.read', company_id, null, 'prospect', prospect_id));
