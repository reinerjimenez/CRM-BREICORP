create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  account_status text not null default 'active' check (account_status in ('active', 'revoked')),
  contact_verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.roles (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  created_at timestamptz not null default now()
);

create table public.role_permissions (
  role_id uuid not null references public.roles(id) on delete restrict,
  permission text not null,
  created_at timestamptz not null default now(),
  primary key (role_id, permission)
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  company_id uuid references public.companies(id) on delete restrict,
  department_id uuid references public.departments(id) on delete restrict,
  taxpayer_id text,
  resource_type text,
  resource_id uuid,
  role_id uuid not null references public.roles(id) on delete restrict,
  status text not null default 'active' check (status in ('active', 'revoked')),
  created_at timestamptz not null default now(),
  revoked_at timestamptz,
  check ((department_id is null) or company_id is not null),
  check ((resource_type is null) = (resource_id is null))
);
create index memberships_user_scope_idx on public.memberships(user_id, company_id, taxpayer_id, resource_type, resource_id) where status = 'active';

create table public.documents (
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null default 'private-documents',
  object_path text not null unique,
  owner_id uuid not null references public.profiles(id) on delete restrict,
  company_id uuid references public.companies(id) on delete restrict,
  taxpayer_id text,
  resource_type text not null,
  resource_id uuid not null,
  status text not null default 'active' check (status in ('active', 'revoked')),
  created_at timestamptz not null default now()
);
create index documents_resource_idx on public.documents(resource_type, resource_id) where status = 'active';

create table public.audit_events (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target_type text not null,
  target_id text,
  company_id uuid references public.companies(id) on delete restrict,
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details) = 'object'),
  created_at timestamptz not null default now()
);
create index audit_events_created_at_idx on public.audit_events(created_at desc);

create function public.has_permission(required_permission text, target_company uuid default null, target_taxpayer text default null, target_resource_type text default null, target_resource_id uuid default null)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.memberships m
    join public.profiles p on p.id = m.user_id and p.account_status = 'active'
    join public.role_permissions rp on rp.role_id = m.role_id and rp.permission = required_permission
    where m.user_id = (select auth.uid()) and m.status = 'active'
      and (m.company_id is null or m.company_id = target_company)
      and (m.taxpayer_id is null or m.taxpayer_id = target_taxpayer)
      and (m.resource_type is null or (m.resource_type = target_resource_type and m.resource_id = target_resource_id))
  );
$$;
revoke all on function public.has_permission(text, uuid, text, text, uuid) from public, anon;
grant execute on function public.has_permission(text, uuid, text, text, uuid) to authenticated;

create function public.audit_membership_change() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.audit_events(actor_id, action, target_type, target_id, company_id, details)
  values ((select auth.uid()), case when tg_op = 'INSERT' then 'membership.created' else 'membership.updated' end,
    'membership', coalesce(new.id, old.id)::text, coalesce(new.company_id, old.company_id),
    jsonb_build_object('status', case when tg_op = 'DELETE' then 'deleted' else new.status end));
  return coalesce(new, old);
end;
$$;
create trigger memberships_audit after insert or update or delete on public.memberships for each row execute function public.audit_membership_change();

create function public.audit_profile_change() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.account_status is distinct from new.account_status then
    insert into public.audit_events(actor_id, action, target_type, target_id, details)
    values ((select auth.uid()), 'profile.status_changed', 'profile', new.id::text,
      jsonb_build_object('from', old.account_status, 'to', new.account_status));
  end if;
  return new;
end;
$$;
create trigger profiles_audit_status after update of account_status on public.profiles for each row execute function public.audit_profile_change();

create function public.prevent_audit_mutation() returns trigger language plpgsql security invoker set search_path = '' as $$
begin raise exception 'audit_events is append-only' using errcode = '42501'; end;
$$;
create trigger audit_events_immutable before update or delete on public.audit_events for each row execute function public.prevent_audit_mutation();

create function public.create_profile_for_verified_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, display_name, contact_verified_at)
  values (new.id, nullif(new.raw_user_meta_data->>'display_name', ''), case when new.email_confirmed_at is not null or new.phone_confirmed_at is not null then now() else null end)
  on conflict (id) do nothing;
  return new;
end;
$$;
create trigger auth_user_profile_created after insert on auth.users for each row execute function public.create_profile_for_verified_user();

revoke all on function public.audit_membership_change() from public, anon, authenticated;
revoke all on function public.audit_profile_change() from public, anon, authenticated;
revoke all on function public.create_profile_for_verified_user() from public, anon, authenticated;

alter table public.profiles enable row level security;
alter table public.roles enable row level security;
alter table public.role_permissions enable row level security;
alter table public.memberships enable row level security;
alter table public.documents enable row level security;
alter table public.audit_events enable row level security;

revoke all on public.profiles, public.roles, public.role_permissions, public.memberships, public.documents, public.audit_events from anon, authenticated;
grant select on public.profiles, public.roles, public.role_permissions, public.memberships, public.documents to authenticated;
grant select on public.companies, public.departments to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant insert (bucket_id, object_path, company_id, taxpayer_id, resource_type, resource_id) on public.documents to authenticated;

create policy profiles_read_self on public.profiles for select to authenticated using (id = (select auth.uid()) or public.has_permission('identity.manage'));
create policy companies_read_scope on public.companies for select to authenticated using (public.has_permission('company.read', id));
create policy departments_read_scope on public.departments for select to authenticated using (public.has_permission('company.read', company_id));
create policy profiles_update_self on public.profiles for update to authenticated using (id = (select auth.uid()) and account_status = 'active') with check (id = (select auth.uid()) and account_status = 'active');
create policy roles_read_authorized on public.roles for select to authenticated using (public.has_permission('identity.manage'));
create policy permissions_read_authorized on public.role_permissions for select to authenticated using (public.has_permission('identity.manage'));
create policy memberships_read_scope on public.memberships for select to authenticated using (user_id = (select auth.uid()) or public.has_permission('identity.manage', company_id, taxpayer_id, resource_type, resource_id));
create policy documents_read_scope on public.documents for select to authenticated using (
  status = 'active' and (owner_id = (select auth.uid()) or public.has_permission('documents.read', company_id, taxpayer_id, resource_type, resource_id))
);
create policy documents_register_self on public.documents for insert to authenticated with check (
  owner_id = (select auth.uid()) and status = 'active' and (storage.foldername(object_path))[1] = (select auth.uid())::text
);
create policy audit_read_authorized on public.audit_events for select to authenticated using (public.has_permission('audit.read', company_id));

create function public.audit_permission_change() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.audit_events(actor_id, action, target_type, target_id, details)
  values ((select auth.uid()), 'permission.changed', 'role_permission', coalesce(new.role_id, old.role_id)::text,
    jsonb_build_object('permission', coalesce(new.permission, old.permission), 'operation', lower(tg_op)));
  return coalesce(new, old);
end;
$$;
revoke all on function public.audit_permission_change() from public, anon, authenticated;
create trigger role_permissions_audit after insert or update or delete on public.role_permissions for each row execute function public.audit_permission_change();

insert into storage.buckets (id, name, public) values ('private-documents', 'private-documents', false) on conflict (id) do nothing;
create policy private_documents_read_scope on storage.objects for select to authenticated using (
  bucket_id = 'private-documents' and exists (
    select 1 from public.documents d where d.bucket_id = storage.objects.bucket_id and d.object_path = storage.objects.name
      and d.status = 'active' and (d.owner_id = (select auth.uid()) or public.has_permission('documents.read', d.company_id, d.taxpayer_id, d.resource_type, d.resource_id))
  )
);
create policy private_documents_insert_self on storage.objects for insert to authenticated with check (
  bucket_id = 'private-documents' and (storage.foldername(name))[1] = (select auth.uid())::text
);
