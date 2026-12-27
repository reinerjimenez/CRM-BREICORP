create table public.capital_marketplace_control (
 singleton boolean primary key default true check(singleton),
 enabled boolean not null default false,
 activation_status text not null default 'disabled' check(activation_status in ('disabled','pending','approved','rejected')),
 evidence_reference text,
 activation_reason text,
 requested_by uuid references public.profiles(id),
 requested_at timestamptz,
 reviewed_by uuid references public.profiles(id),
 reviewed_at timestamptz,
 updated_at timestamptz not null default now(),
 check(enabled=(activation_status='approved')),
 check((activation_status='disabled')=(requested_by is null and requested_at is null)),
 check((activation_status in ('approved','rejected'))=(reviewed_by is not null and reviewed_at is not null))
);
insert into public.capital_marketplace_control(singleton) values(true);

create table public.capital_opportunities (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id) on delete restrict,
 internal_reference text not null check(length(trim(internal_reference)) between 3 and 100),
 assigned_to uuid not null references public.profiles(id) on delete restrict,
 status text not null default 'draft' check(status in ('draft','review','approved','published','paused','closed','retired')),
 created_by uuid not null references public.profiles(id),
 updated_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(company_id,internal_reference)
);
create index capital_opportunities_assignee_idx on public.capital_opportunities(assigned_to,status,updated_at desc);

create table public.capital_opportunity_versions (
 id uuid primary key default gen_random_uuid(),
 opportunity_id uuid not null references public.capital_opportunities(id) on delete restrict,
 version integer not null check(version>0),
 public_title text not null check(length(trim(public_title)) between 5 and 140),
 public_summary text not null check(length(trim(public_summary)) between 40 and 2000),
 public_region text not null check(length(trim(public_region)) between 2 and 120),
 target_amount numeric(18,2) not null check(target_amount>0),
 currency text not null check(currency in ('PEN','USD')),
 minimum_participation numeric(18,2) not null check(minimum_participation>0 and minimum_participation<=target_amount),
 disclosure text not null check(length(trim(disclosure)) between 40 and 4000),
 status text not null default 'draft' check(status in ('draft','review','approved','rejected','published','paused','closed','retired')),
 created_by uuid not null references public.profiles(id),
 reviewed_by uuid references public.profiles(id),
 reviewed_at timestamptz,
 review_note text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(opportunity_id,version),
 check((status in ('approved','rejected','published','paused','closed','retired'))=(reviewed_by is not null and reviewed_at is not null))
);
create index capital_opportunity_versions_public_idx on public.capital_opportunity_versions(status,created_at desc);

create table public.capital_opportunity_interests (
 id uuid primary key default gen_random_uuid(),
 opportunity_id uuid not null references public.capital_opportunities(id) on delete restrict,
 version_id uuid not null references public.capital_opportunity_versions(id) on delete restrict,
 user_id uuid not null references public.profiles(id) on delete restrict,
 person_id uuid not null references public.people(id) on delete restrict,
 amount numeric(18,2) not null check(amount>0),
 currency text not null check(currency in ('PEN','USD')),
 status text not null default 'interested' check(status in ('interested','withdrawn')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(user_id,version_id)
);

create table public.capital_opportunity_allocations (
 id uuid primary key default gen_random_uuid(),
 opportunity_id uuid not null references public.capital_opportunities(id) on delete restrict,
 version_id uuid not null references public.capital_opportunity_versions(id) on delete restrict,
 person_id uuid not null references public.people(id) on delete restrict,
 amount numeric(18,2) not null check(amount>0),
 currency text not null check(currency in ('PEN','USD')),
 status text not null default 'proposed' check(status in ('proposed','approved','rejected','cancelled')),
 requested_by uuid not null references public.profiles(id),
 reviewed_by uuid references public.profiles(id),
 reviewed_at timestamptz,
 review_note text,
 idempotency_key uuid not null,
 created_at timestamptz not null default now(),
 unique(opportunity_id,idempotency_key),
 check((status in ('approved','rejected','cancelled'))=(reviewed_by is not null and reviewed_at is not null))
);
create index capital_opportunity_allocations_total_idx on public.capital_opportunity_allocations(opportunity_id,status) where status='approved';

create table public.capital_opportunity_events (
 id bigint generated always as identity primary key,
 opportunity_id uuid references public.capital_opportunities(id) on delete restrict,
 actor_id uuid not null references public.profiles(id),
 event_type text not null,
 details jsonb not null default '{}'::jsonb check(jsonb_typeof(details)='object'),
 created_at timestamptz not null default now()
);

create or replace function public.capital_marketplace_is_enabled() returns boolean
language sql stable security definer set search_path='' as $$
 select coalesce((select enabled from public.capital_marketplace_control where singleton),false);
$$;
revoke all on function public.capital_marketplace_is_enabled() from public,anon;
grant execute on function public.capital_marketplace_is_enabled() to authenticated;

create or replace function public.capital_marketplace_is_verified_investor() returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.capital_portal_identities i where i.user_id=(select auth.uid()) and i.identity_status='verified' and i.person_id is not null and 'investor'=any(i.requested_roles));
$$;
revoke all on function public.capital_marketplace_is_verified_investor() from public,anon;
grant execute on function public.capital_marketplace_is_verified_investor() to authenticated;

alter table public.capital_marketplace_control enable row level security;
alter table public.capital_opportunities enable row level security;
alter table public.capital_opportunity_versions enable row level security;
alter table public.capital_opportunity_interests enable row level security;
alter table public.capital_opportunity_allocations enable row level security;
alter table public.capital_opportunity_events enable row level security;
revoke all on public.capital_marketplace_control,public.capital_opportunities,public.capital_opportunity_versions,public.capital_opportunity_interests,public.capital_opportunity_allocations,public.capital_opportunity_events from public,anon,authenticated;
grant select on public.capital_marketplace_control,public.capital_opportunities,public.capital_opportunity_versions,public.capital_opportunity_interests,public.capital_opportunity_allocations,public.capital_opportunity_events to authenticated;
create policy capital_marketplace_control_read on public.capital_marketplace_control for select to authenticated using(public.has_permission('capital.manage'));
create policy capital_opportunities_internal_read on public.capital_opportunities for select to authenticated using(public.has_permission('capital.manage') or public.has_permission('capital.read',company_id,null,'capital_opportunity',id));
create policy capital_opportunity_versions_internal_read on public.capital_opportunity_versions for select to authenticated using(exists(select 1 from public.capital_opportunities o where o.id=opportunity_id and (public.has_permission('capital.manage') or public.has_permission('capital.read',o.company_id,null,'capital_opportunity',o.id))));
create policy capital_opportunity_interests_read on public.capital_opportunity_interests for select to authenticated using(user_id=(select auth.uid()) or public.has_permission('capital.manage') or exists(select 1 from public.capital_opportunities o where o.id=opportunity_id and public.has_permission('capital.read',o.company_id,null,'capital_opportunity',o.id)));
create policy capital_opportunity_allocations_read on public.capital_opportunity_allocations for select to authenticated using(public.has_permission('capital.manage') or exists(select 1 from public.capital_opportunities o where o.id=opportunity_id and public.has_permission('capital.read',o.company_id,null,'capital_opportunity',o.id)));
create policy capital_opportunity_events_read on public.capital_opportunity_events for select to authenticated using(public.has_permission('capital.manage') or exists(select 1 from public.capital_opportunities o where o.id=opportunity_id and public.has_permission('capital.read',o.company_id,null,'capital_opportunity',o.id)));

create function public.list_capital_opportunity_assignees(p_company uuid) returns table(user_id uuid,display_name text) language plpgsql stable security definer set search_path='' as $$
begin
 if not public.has_permission('capital.manage',p_company) then raise exception 'capital manager required' using errcode='42501'; end if;
 return query select distinct p.id,coalesce(nullif(p.display_name,''),p.id::text) from public.profiles p join public.memberships m on m.user_id=p.id and m.status='active' join public.role_permissions rp on rp.role_id=m.role_id and rp.permission='capital.read' where p.account_status='active' and (m.company_id is null or m.company_id=p_company) order by 2 limit 500;
end;$$;
revoke all on function public.list_capital_opportunity_assignees(uuid) from public,anon;
grant execute on function public.list_capital_opportunity_assignees(uuid) to authenticated;

create function public.list_capital_marketplace_listings() returns table(opportunity_id uuid,version_id uuid,version integer,public_title text,public_summary text,public_region text,target_amount numeric,currency text,minimum_participation numeric,disclosure text) language sql stable security definer set search_path='' as $$
 select o.id,v.id,v.version,v.public_title,v.public_summary,v.public_region,v.target_amount,v.currency,v.minimum_participation,v.disclosure
 from public.capital_opportunity_versions v join public.capital_opportunities o on o.id=v.opportunity_id
 where v.status='published' and o.status='published' and public.capital_marketplace_is_enabled() and public.capital_marketplace_is_verified_investor()
 order by v.updated_at desc limit 100;
$$;
revoke all on function public.list_capital_marketplace_listings() from public,anon;
grant execute on function public.list_capital_marketplace_listings() to authenticated;

create function public.create_capital_opportunity(p_id uuid,p_company uuid,p_reference text,p_assignee uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid());
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') then raise exception 'capital manager and AAL2 required' using errcode='42501'; end if;
 if p_id is null or p_assignee is null or length(trim(p_reference)) not between 3 and 100 or not exists(select 1 from public.companies where id=p_company) or not exists(select 1 from public.profiles where id=p_assignee and account_status='active') then raise exception 'invalid opportunity assignment' using errcode='22023'; end if;
 insert into public.capital_opportunities(id,company_id,internal_reference,assigned_to,created_by,updated_by) values(p_id,p_company,trim(p_reference),p_assignee,actor,actor);
 insert into public.memberships(user_id,role_id,company_id,resource_type,resource_id,status)
 select p_assignee,m.role_id,p_company,'capital_opportunity',p_id,'active'
 from public.memberships m join public.role_permissions rp on rp.role_id=m.role_id and rp.permission='capital.read'
 where m.user_id=p_assignee and m.status='active' and (m.company_id is null or m.company_id=p_company)
 order by m.created_at limit 1;
 if not found then raise exception 'assignee needs an active Capital read role' using errcode='23514'; end if;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(p_id,actor,'opportunity.created',jsonb_build_object('assigned_to',p_assignee,'reference',trim(p_reference)));
 return p_id;
end;$$;
revoke all on function public.create_capital_opportunity(uuid,uuid,text,uuid) from public,anon;
grant execute on function public.create_capital_opportunity(uuid,uuid,text,uuid) to authenticated;

create function public.create_capital_opportunity_version(p_opportunity uuid,p_public_title text,p_public_summary text,p_region text,p_target numeric,p_currency text,p_minimum numeric,p_disclosure text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); opportunity public.capital_opportunities%rowtype; next_version integer; result uuid;
begin
 select * into opportunity from public.capital_opportunities where id=p_opportunity for update;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or opportunity.id is null or opportunity.status='retired' or not public.has_permission('capital.manage') then raise exception 'capital manager and AAL2 required' using errcode='42501'; end if;
 if length(trim(p_public_title)) not between 5 and 140 or length(trim(p_public_summary)) not between 40 and 2000 or length(trim(p_region)) not between 2 and 120 or p_target<=0 or p_currency not in ('PEN','USD') or p_minimum<=0 or p_minimum>p_target or length(trim(p_disclosure)) not between 40 and 4000 then raise exception 'invalid sanitized listing' using errcode='22023'; end if;
 if exists(select 1 from public.capital_opportunity_versions where opportunity_id=p_opportunity and currency<>p_currency) then raise exception 'version currency cannot change after allocations exist' using errcode='23514'; end if;
 select coalesce(max(version),0)+1 into next_version from public.capital_opportunity_versions where opportunity_id=p_opportunity;
 insert into public.capital_opportunity_versions(opportunity_id,version,public_title,public_summary,public_region,target_amount,currency,minimum_participation,disclosure,created_by) values(p_opportunity,next_version,trim(p_public_title),trim(p_public_summary),trim(p_region),p_target,p_currency,p_minimum,trim(p_disclosure),actor) returning id into result;
 update public.capital_opportunities set status='draft',updated_by=actor,updated_at=clock_timestamp() where id=p_opportunity;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(p_opportunity,actor,'opportunity.version_created',jsonb_build_object('version',next_version,'version_id',result));
 return result;
end;$$;
revoke all on function public.create_capital_opportunity_version(uuid,text,text,text,numeric,text,numeric,text) from public,anon;
grant execute on function public.create_capital_opportunity_version(uuid,text,text,text,numeric,text,numeric,text) to authenticated;

create function public.submit_capital_opportunity_version(p_version uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); row_version public.capital_opportunity_versions%rowtype;
begin
 select * into row_version from public.capital_opportunity_versions where id=p_version for update;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or row_version.id is null or not public.has_permission('capital.manage') or row_version.status not in ('draft','rejected') then raise exception 'version cannot be submitted' using errcode='42501'; end if;
 update public.capital_opportunity_versions set status='review',reviewed_by=null,reviewed_at=null,review_note=null,updated_at=clock_timestamp() where id=p_version;
 update public.capital_opportunities set status='review',updated_by=actor,updated_at=clock_timestamp() where id=row_version.opportunity_id;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(row_version.opportunity_id,actor,'opportunity.version_submitted',jsonb_build_object('version_id',p_version));
end;$$;
revoke all on function public.submit_capital_opportunity_version(uuid) from public,anon;
grant execute on function public.submit_capital_opportunity_version(uuid) to authenticated;

create function public.review_capital_opportunity_version(p_version uuid,p_decision text,p_note text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); row_version public.capital_opportunity_versions%rowtype;
begin
 select * into row_version from public.capital_opportunity_versions where id=p_version for update;
 if actor is null or p_decision is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or row_version.id is null or row_version.status<>'review' or actor=row_version.created_by or p_decision not in ('approved','rejected') then raise exception 'independent review required' using errcode='42501'; end if;
 if p_decision='rejected' and length(trim(coalesce(p_note,'')))<3 then raise exception 'rejection note required' using errcode='22023'; end if;
 update public.capital_opportunity_versions set status=p_decision,reviewed_by=actor,reviewed_at=clock_timestamp(),review_note=nullif(trim(p_note),''),updated_at=clock_timestamp() where id=p_version;
 update public.capital_opportunities set status=p_decision,updated_by=actor,updated_at=clock_timestamp() where id=row_version.opportunity_id;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(row_version.opportunity_id,actor,'opportunity.version_reviewed',jsonb_build_object('version_id',p_version,'decision',p_decision,'note',p_note));
end;$$;
revoke all on function public.review_capital_opportunity_version(uuid,text,text) from public,anon;
grant execute on function public.review_capital_opportunity_version(uuid,text,text) to authenticated;

create function public.publish_capital_opportunity(p_version uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); row_version public.capital_opportunity_versions%rowtype; total_approved numeric;
begin
 select * into row_version from public.capital_opportunity_versions where id=p_version;
 if row_version.id is not null then perform 1 from public.capital_opportunities where id=row_version.opportunity_id for update; end if;
 select * into row_version from public.capital_opportunity_versions where id=p_version for update;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or row_version.id is null or row_version.status<>'approved' then raise exception 'approved version and capital manager required' using errcode='42501'; end if;
 if not public.capital_marketplace_is_enabled() then raise exception 'marketplace activation evidence and independent approval required' using errcode='23514'; end if;
 select coalesce(sum(amount),0) into total_approved from public.capital_opportunity_allocations where opportunity_id=row_version.opportunity_id and status='approved';
 if total_approved>row_version.target_amount then raise exception 'new target is below already approved allocations' using errcode='23514'; end if;
 update public.capital_opportunity_versions set status='retired',updated_at=clock_timestamp() where opportunity_id=row_version.opportunity_id and id<>p_version and status='published';
 update public.capital_opportunity_versions set status='published',updated_at=clock_timestamp() where id=p_version;
 update public.capital_opportunities set status='published',updated_by=actor,updated_at=clock_timestamp() where id=row_version.opportunity_id;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(row_version.opportunity_id,actor,'opportunity.published',jsonb_build_object('version_id',p_version));
end;$$;
revoke all on function public.publish_capital_opportunity(uuid) from public,anon;
grant execute on function public.publish_capital_opportunity(uuid) to authenticated;

create function public.set_capital_opportunity_status(p_opportunity uuid,p_status text,p_note text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); opportunity public.capital_opportunities%rowtype; active_version public.capital_opportunity_versions%rowtype;
begin
 select * into opportunity from public.capital_opportunities where id=p_opportunity for update;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or opportunity.id is null or p_status is null or p_status not in ('paused','closed','retired') or p_note is null or length(trim(p_note))<5 or (p_status='paused' and opportunity.status<>'published') or (p_status='closed' and opportunity.status not in ('published','paused')) or (p_status='retired' and opportunity.status not in ('published','paused','closed')) then raise exception 'authorized opportunity status change and reason required' using errcode='42501'; end if;
 select * into active_version from public.capital_opportunity_versions where opportunity_id=p_opportunity and status in ('published','paused','closed') order by version desc limit 1 for update;
 if active_version.id is null then raise exception 'published version unavailable' using errcode='23514'; end if;
 update public.capital_opportunity_versions set status=p_status,updated_at=clock_timestamp() where id=active_version.id;
 update public.capital_opportunities set status=p_status,updated_by=actor,updated_at=clock_timestamp() where id=p_opportunity;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(p_opportunity,actor,'opportunity.'||p_status,jsonb_build_object('version_id',active_version.id,'reason',trim(p_note)));
end;$$;
revoke all on function public.set_capital_opportunity_status(uuid,text,text) from public,anon;
grant execute on function public.set_capital_opportunity_status(uuid,text,text) to authenticated;

create function public.request_capital_marketplace_activation(p_evidence text,p_reason text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid());
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') then raise exception 'capital manager and AAL2 required' using errcode='42501'; end if;
 if p_evidence is null or p_reason is null or length(trim(p_evidence)) not between 5 and 240 or length(trim(p_reason)) not between 10 and 1000 then raise exception 'activation evidence and reason required' using errcode='22023'; end if;
 update public.capital_marketplace_control set enabled=false,activation_status='pending',evidence_reference=trim(p_evidence),activation_reason=trim(p_reason),requested_by=actor,requested_at=clock_timestamp(),reviewed_by=null,reviewed_at=null,updated_at=clock_timestamp() where singleton;
 insert into public.capital_opportunity_events(actor_id,event_type,details) values(actor,'marketplace.activation_requested',jsonb_build_object('evidence',trim(p_evidence),'reason',trim(p_reason)));
end;$$;
revoke all on function public.request_capital_marketplace_activation(text,text) from public,anon;
grant execute on function public.request_capital_marketplace_activation(text,text) to authenticated;

create function public.review_capital_marketplace_activation(p_approve boolean,p_note text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); control public.capital_marketplace_control%rowtype;
begin
 select * into control from public.capital_marketplace_control where singleton for update;
 if actor is null or p_approve is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or control.activation_status<>'pending' or actor=control.requested_by then raise exception 'independent activation reviewer required' using errcode='42501'; end if;
 if p_note is null or length(trim(p_note))<5 then raise exception 'activation review note required' using errcode='22023'; end if;
 update public.capital_marketplace_control set enabled=p_approve,activation_status=case when p_approve then 'approved' else 'rejected' end,reviewed_by=actor,reviewed_at=clock_timestamp(),activation_reason=activation_reason||E'\nReview: '||trim(p_note),updated_at=clock_timestamp() where singleton;
 insert into public.capital_opportunity_events(actor_id,event_type,details) values(actor,case when p_approve then 'marketplace.activation_approved' else 'marketplace.activation_rejected' end,jsonb_build_object('evidence',control.evidence_reference,'note',trim(p_note)));
end;$$;
revoke all on function public.review_capital_marketplace_activation(boolean,text) from public,anon;
grant execute on function public.review_capital_marketplace_activation(boolean,text) to authenticated;

create function public.disable_capital_marketplace(p_reason text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid());
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or p_reason is null or length(trim(p_reason)) not between 5 and 1000 then raise exception 'capital manager, AAL2 and reason required' using errcode='42501'; end if;
 update public.capital_marketplace_control set enabled=false,activation_status='disabled',evidence_reference=null,activation_reason=trim(p_reason),requested_by=null,requested_at=null,reviewed_by=null,reviewed_at=null,updated_at=clock_timestamp() where singleton;
 insert into public.capital_opportunity_events(actor_id,event_type,details) values(actor,'marketplace.disabled',jsonb_build_object('reason',trim(p_reason)));
end;$$;
revoke all on function public.disable_capital_marketplace(text) from public,anon;
grant execute on function public.disable_capital_marketplace(text) to authenticated;

create function public.create_capital_opportunity_interest(p_version uuid,p_amount numeric,p_currency text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); identity_row public.capital_portal_identities%rowtype; version_row public.capital_opportunity_versions%rowtype; opportunity public.capital_opportunities%rowtype; result uuid; existing public.capital_opportunity_interests%rowtype;
begin
 select * into identity_row from public.capital_portal_identities where user_id=actor and identity_status='verified' and person_id is not null and 'investor'=any(requested_roles);
 select * into version_row from public.capital_opportunity_versions where id=p_version;
 select * into opportunity from public.capital_opportunities where id=version_row.opportunity_id;
 if actor is null or identity_row.user_id is null or not public.capital_marketplace_is_enabled() or version_row.id is null or version_row.status<>'published' or opportunity.status<>'published' then raise exception 'verified investor and published opportunity required' using errcode='42501'; end if;
 if p_amount is null or p_amount<version_row.minimum_participation or p_amount>version_row.target_amount or p_currency is null or p_currency<>version_row.currency then raise exception 'invalid non-binding interest amount' using errcode='22023'; end if;
 select * into existing from public.capital_opportunity_interests where user_id=actor and version_id=p_version;
 if existing.id is not null then
  if existing.amount<>p_amount or existing.currency<>p_currency then raise exception 'interest already recorded for this version' using errcode='23505'; end if;
  return existing.id;
 end if;
 insert into public.capital_opportunity_interests(opportunity_id,version_id,user_id,person_id,amount,currency) values(opportunity.id,p_version,actor,identity_row.person_id,p_amount,p_currency) returning id into result;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(opportunity.id,actor,'opportunity.interest_recorded',jsonb_build_object('version_id',p_version,'amount',p_amount,'currency',p_currency,'binding',false));
 return result;
end;$$;
revoke all on function public.create_capital_opportunity_interest(uuid,numeric,text) from public,anon;
grant execute on function public.create_capital_opportunity_interest(uuid,numeric,text) to authenticated;

create function public.create_capital_opportunity_allocation(p_id uuid,p_version uuid,p_person uuid,p_amount numeric,p_currency text,p_idempotency uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); version_row public.capital_opportunity_versions%rowtype; opportunity public.capital_opportunities%rowtype; existing public.capital_opportunity_allocations%rowtype;
begin
 select * into version_row from public.capital_opportunity_versions where id=p_version;
 select * into opportunity from public.capital_opportunities where id=version_row.opportunity_id;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or version_row.id is null or opportunity.id is null or (not public.has_permission('capital.read',opportunity.company_id,null,'capital_opportunity',opportunity.id) and not public.has_permission('capital.manage')) then raise exception 'assigned capital access and AAL2 required' using errcode='42501'; end if;
 if not public.capital_marketplace_is_enabled() then raise exception 'marketplace is not enabled' using errcode='23514'; end if;
 if version_row.status<>'published' or opportunity.status<>'published' or p_id is null or p_person is null or p_idempotency is null or p_amount is null or p_amount<=0 or p_amount>version_row.target_amount or p_currency is null or p_currency<>version_row.currency or not exists(select 1 from public.capital_portal_identities i where i.person_id=p_person and i.identity_status='verified' and 'investor'=any(i.requested_roles)) then raise exception 'invalid allocation or unverified investor' using errcode='22023'; end if;
 select * into existing from public.capital_opportunity_allocations where opportunity_id=opportunity.id and idempotency_key=p_idempotency;
 if existing.id is not null then
  if existing.version_id<>p_version or existing.person_id<>p_person or existing.amount<>p_amount or existing.currency<>p_currency then raise exception 'idempotency key payload mismatch' using errcode='22023'; end if;
  return existing.id;
 end if;
 insert into public.capital_opportunity_allocations(id,opportunity_id,version_id,person_id,amount,currency,requested_by,idempotency_key) values(p_id,opportunity.id,p_version,p_person,p_amount,p_currency,actor,p_idempotency);
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(opportunity.id,actor,'opportunity.allocation_proposed',jsonb_build_object('allocation_id',p_id,'version_id',p_version,'person_id',p_person,'amount',p_amount,'currency',p_currency));
 return p_id;
end;$$;
revoke all on function public.create_capital_opportunity_allocation(uuid,uuid,uuid,numeric,text,uuid) from public,anon;
grant execute on function public.create_capital_opportunity_allocation(uuid,uuid,uuid,numeric,text,uuid) to authenticated;

create function public.review_capital_opportunity_allocation(p_allocation uuid,p_approve boolean,p_note text) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); allocation public.capital_opportunity_allocations%rowtype; version_row public.capital_opportunity_versions%rowtype; total_approved numeric;
begin
 select * into allocation from public.capital_opportunity_allocations where id=p_allocation for update;
 if actor is null or p_approve is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') or allocation.id is null or allocation.status<>'proposed' or actor=allocation.requested_by then raise exception 'independent allocation reviewer required' using errcode='42501'; end if;
 if not public.capital_marketplace_is_enabled() then raise exception 'marketplace is not enabled' using errcode='23514'; end if;
 if not p_approve and length(trim(coalesce(p_note,'')))<3 then raise exception 'rejection note required' using errcode='22023'; end if;
 perform 1 from public.capital_opportunities where id=allocation.opportunity_id for update;
 select * into version_row from public.capital_opportunity_versions where id=allocation.version_id;
 if version_row.status<>'published' or not exists(select 1 from public.capital_opportunities o where o.id=allocation.opportunity_id and o.status='published') then raise exception 'allocation version is no longer published' using errcode='23514'; end if;
 if p_approve then
  select coalesce(sum(amount),0) into total_approved from public.capital_opportunity_allocations where opportunity_id=allocation.opportunity_id and status='approved';
  if total_approved+allocation.amount>version_row.target_amount then raise exception 'approved allocations exceed opportunity target' using errcode='23514'; end if;
 end if;
 update public.capital_opportunity_allocations set status=case when p_approve then 'approved' else 'rejected' end,reviewed_by=actor,reviewed_at=clock_timestamp(),review_note=nullif(trim(p_note),'' ) where id=p_allocation;
 insert into public.capital_opportunity_events(opportunity_id,actor_id,event_type,details) values(allocation.opportunity_id,actor,case when p_approve then 'opportunity.allocation_approved' else 'opportunity.allocation_rejected' end,jsonb_build_object('allocation_id',allocation.id,'amount',allocation.amount,'note',p_note));
end;$$;
revoke all on function public.review_capital_opportunity_allocation(uuid,boolean,text) from public,anon;
grant execute on function public.review_capital_opportunity_allocation(uuid,boolean,text) to authenticated;

create or replace function public.has_assigned_capital_work() returns boolean language sql stable security definer set search_path='' as $$
 select exists(
  select 1 from public.memberships m join public.role_permissions rp on rp.role_id=m.role_id and rp.permission='capital.read'
  where m.user_id=(select auth.uid()) and m.status='active' and m.resource_type='loan_application'
    and exists(select 1 from public.loan_applications a where a.id=m.resource_id and a.status not in ('rejected','cancelled'))
 ) or exists(
  select 1 from public.memberships m join public.role_permissions rp on rp.role_id=m.role_id and rp.permission='capital.read'
  join public.capital_opportunities o on o.id=m.resource_id where m.user_id=(select auth.uid()) and m.status='active' and m.resource_type='capital_opportunity' and o.status not in ('closed','retired')
 );
$$;
revoke all on function public.has_assigned_capital_work() from public,anon;
grant execute on function public.has_assigned_capital_work() to authenticated;
