create table public.accounting_tax_regime_versions(
 id uuid primary key default gen_random_uuid(), taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
 regime_code text not null check(regime_code in ('NRUS','RER','RMT','RG','OTHER')),
 regime_name text not null check(length(trim(regime_name)) between 2 and 120), valid_from date not null, valid_until date,
 source_reference text not null check(length(trim(source_reference)) between 3 and 240), status text not null default 'draft' check(status in ('draft','approved','retired')),
 created_by uuid not null references public.profiles(id), approved_by uuid references public.profiles(id), approved_at timestamptz,
 created_at timestamptz not null default now(), check(valid_until is null or valid_until>=valid_from),
 check((status='approved')=(approved_by is not null and approved_at is not null)), unique(taxpayer_id,regime_code,valid_from)
);
create index accounting_tax_regime_scope_idx on public.accounting_tax_regime_versions(taxpayer_id,valid_from desc);
alter table public.accounting_tax_regime_versions enable row level security;
revoke all on public.accounting_tax_regime_versions from public,anon,authenticated;
grant select on public.accounting_tax_regime_versions to authenticated;
create policy accounting_tax_regimes_read on public.accounting_tax_regime_versions for select to authenticated
 using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_tax_regime_versions.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));
alter table public.accounting_tax_rule_versions add column regime_id uuid references public.accounting_tax_regime_versions(id) on delete restrict;
alter table public.accounting_tax_workpapers add column regime_id uuid references public.accounting_tax_regime_versions(id) on delete restrict;

create function public.create_accounting_tax_regime(p_taxpayer uuid,p_code text,p_name text,p_from date,p_until date,p_source text)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; result uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
 if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode='42501'; end if;
 if p_code not in ('NRUS','RER','RMT','RG','OTHER') or length(trim(p_name)) not between 2 and 120 or p_from is null or (p_until is not null and p_until<p_from) or length(trim(p_source)) not between 3 and 240 then raise exception 'invalid tax regime' using errcode='22023'; end if;
 if exists(select 1 from public.accounting_tax_regime_versions where taxpayer_id=p_taxpayer and status='approved' and daterange(valid_from,coalesce(valid_until,'infinity'::date),'[]') && daterange(p_from,coalesce(p_until,'infinity'::date),'[]')) then raise exception 'overlapping tax regime' using errcode='23P01'; end if;
 insert into public.accounting_tax_regime_versions(taxpayer_id,regime_code,regime_name,valid_from,valid_until,source_reference,created_by) values(p_taxpayer,p_code,trim(p_name),p_from,p_until,trim(p_source),actor) returning id into result;
 return result;
end; $$;
create function public.approve_accounting_tax_regime(p_regime uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); r public.accounting_tax_regime_versions%rowtype; t public.accounting_taxpayers%rowtype;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select * into r from public.accounting_tax_regime_versions where id=p_regime for update; select * into t from public.accounting_taxpayers where id=r.taxpayer_id and active;
 if r.id is null or actor=r.created_by or not public.has_permission('identity.manage',t.company_id,t.taxpayer_id) or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode='42501'; end if;
 if r.status<>'draft' then raise exception 'regime already resolved' using errcode='22023'; end if;
 update public.accounting_tax_regime_versions set status='approved',approved_by=actor,approved_at=clock_timestamp() where id=r.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'accounting.tax_regime.approved','tax_regime',r.id::text,t.company_id,jsonb_build_object('code',r.regime_code,'source',r.source_reference));
end; $$;

create function public.save_accounting_tax_rule_in_regime(p_taxpayer uuid,p_regime uuid,p_code text,p_name text,p_from date,p_until date,p_source text,p_parameters jsonb,p_required text[])
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; regime public.accounting_tax_regime_versions%rowtype; result uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select * into t from public.accounting_taxpayers where id=p_taxpayer and active; select * into regime from public.accounting_tax_regime_versions where id=p_regime and taxpayer_id=p_taxpayer and status='approved';
 if not found or t.id is null or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized or regime unavailable' using errcode='42501'; end if;
 if p_from<regime.valid_from or (regime.valid_until is not null and (p_until is null or p_until>regime.valid_until)) then raise exception 'rule outside regime validity' using errcode='22023'; end if;
 if p_code !~ '^[a-z][a-z0-9_.-]{1,79}$' or length(trim(p_name)) not between 2 and 160 or length(trim(p_source)) not between 3 and 240 or (p_until is not null and p_until<p_from) or jsonb_typeof(p_parameters)<>'object' then raise exception 'invalid tax rule' using errcode='22023'; end if;
 insert into public.accounting_tax_rule_versions(taxpayer_id,regime_id,rule_code,rule_name,valid_from,valid_until,source_reference,parameters,required_parameters,created_by)
 values(p_taxpayer,p_regime,p_code,trim(p_name),p_from,p_until,trim(p_source),p_parameters,p_required,actor) returning id into result; return result;
end; $$;

create function public.prepare_accounting_tax_workpaper_for_regime(p_taxpayer uuid,p_period uuid,p_regime uuid,p_rule_code text,p_base numeric)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; p public.accounting_periods%rowtype; g public.accounting_tax_regime_versions%rowtype; r public.accounting_tax_rule_versions%rowtype; rate_value numeric; result uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select * into t from public.accounting_taxpayers where id=p_taxpayer and active; select * into p from public.accounting_periods where id=p_period and taxpayer_id=p_taxpayer;
 select * into g from public.accounting_tax_regime_versions where id=p_regime and taxpayer_id=p_taxpayer and status='approved' and valid_from<=p.ends_on and (valid_until is null or valid_until>=p.starts_on);
 if t.id is null or p.id is null or g.id is null or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized or regime unavailable' using errcode='42501'; end if;
 if p.status<>'open' or p_base is null or p_base<0 then raise exception 'invalid workpaper scope or amount' using errcode='22023'; end if;
 select * into r from public.accounting_tax_rule_versions where taxpayer_id=p_taxpayer and regime_id=g.id and rule_code=p_rule_code and status='approved' and valid_from<=p.ends_on and (valid_until is null or valid_until>=p.starts_on) for share;
 if r.id is null or not (r.parameters?'rate') or exists(select 1 from unnest(r.required_parameters) q(key) where not(r.parameters?q.key)) then raise exception 'tax rules missing or incomplete' using errcode='22023'; end if;
 begin rate_value:=(r.parameters->>'rate')::numeric; exception when others then raise exception 'tax rate invalid' using errcode='22023'; end;
 if rate_value not between 0 and 100 then raise exception 'tax rate invalid' using errcode='22023'; end if;
 insert into public.accounting_tax_workpapers(taxpayer_id,period_id,regime_id,rule_id,base_amount,rate,tax_amount,rule_snapshot,created_by)
 values(p_taxpayer,p_period,g.id,r.id,p_base,rate_value,round(p_base*rate_value/100,2),jsonb_build_object('regime',g.regime_code,'code',r.rule_code,'source',r.source_reference,'parameters',r.parameters),actor) returning id into result;
 return result;
end; $$;

alter table public.accounting_tax_book_formats add column if not exists format_definition jsonb not null default '{"columns":["date","entry_id","memo","account","name","description","debit","credit"]}'::jsonb;
alter table public.accounting_tax_book_formats add column if not exists created_by uuid references public.profiles(id);
alter table public.accounting_tax_book_formats add column if not exists approved_by uuid references public.profiles(id);
alter table public.accounting_tax_book_formats add column if not exists approved_at timestamptz;
drop policy accounting_tax_book_formats_read on public.accounting_tax_book_formats;
create policy accounting_tax_book_formats_read on public.accounting_tax_book_formats for select to authenticated
 using(approved or public.has_permission('identity.manage'));
create function public.create_accounting_tax_book_format(p_code text,p_version text,p_source text,p_definition jsonb)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); result uuid; columns_value jsonb;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('identity.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 columns_value:=p_definition->'columns';
 if length(trim(p_code)) not between 2 and 60 or length(trim(p_version)) not between 1 and 40 or length(trim(p_source)) not between 3 and 240 or jsonb_typeof(columns_value)<>'array' or jsonb_array_length(columns_value)=0 or exists(select 1 from jsonb_array_elements_text(columns_value) c where c not in ('date','entry_id','memo','account','name','description','debit','credit')) then raise exception 'invalid book format definition' using errcode='22023'; end if;
 insert into public.accounting_tax_book_formats(book_code,version,source_reference,approved,format_definition,created_by) values(trim(p_code),trim(p_version),trim(p_source),false,p_definition,actor) returning id into result; return result;
end; $$;
create function public.approve_accounting_tax_book_format(p_format uuid)
returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); f public.accounting_tax_book_formats%rowtype;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('identity.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 select * into f from public.accounting_tax_book_formats where id=p_format for update;
 if f.id is null or actor=f.created_by or f.approved then raise exception 'format cannot be approved by creator or twice' using errcode='42501'; end if;
 update public.accounting_tax_book_formats set approved=true,approved_by=actor,approved_at=clock_timestamp() where id=f.id;
end; $$;

revoke all on function public.create_accounting_tax_regime(uuid,text,text,date,date,text),public.approve_accounting_tax_regime(uuid),public.save_accounting_tax_rule_in_regime(uuid,uuid,text,text,date,date,text,jsonb,text[]),public.prepare_accounting_tax_workpaper_for_regime(uuid,uuid,uuid,text,numeric),public.create_accounting_tax_book_format(text,text,text,jsonb),public.approve_accounting_tax_book_format(uuid) from public,anon;
grant execute on function public.create_accounting_tax_regime(uuid,text,text,date,date,text),public.approve_accounting_tax_regime(uuid),public.save_accounting_tax_rule_in_regime(uuid,uuid,text,text,date,date,text,jsonb,text[]),public.prepare_accounting_tax_workpaper_for_regime(uuid,uuid,uuid,text,numeric),public.create_accounting_tax_book_format(text,text,text,jsonb),public.approve_accounting_tax_book_format(uuid) to authenticated;
