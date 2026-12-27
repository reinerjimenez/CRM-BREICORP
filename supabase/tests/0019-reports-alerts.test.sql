begin;
select plan(5);

select has_index('public','finance_obligations','finance_obligations_due_company_idx','obligation due-date report index exists');
select has_index('public','finance_obligations','finance_obligations_owner_due_idx','personal obligation alert index exists');
select has_index('public','service_tasks','service_tasks_assignee_due_idx','assigned task alert index exists');
select has_index('public','service_engagements','service_engagements_company_status_created_idx','project report index exists');
select ok((select coalesce(reloptions @> array['security_invoker=true'],false) from pg_class where oid='public.finance_obligation_balances'::regclass),'report balance view enforces the caller RLS policies');

select * from finish();
rollback;
