create index if not exists finance_obligations_due_company_idx
 on public.finance_obligations(company_id,due_date,id)
 where due_date is not null;

create index if not exists finance_obligations_owner_due_idx
 on public.finance_obligations(created_by,due_date,id)
 where due_date is not null;

create index if not exists service_tasks_assignee_due_idx
 on public.service_tasks(assigned_to,due_at,id)
 where status not in ('completed','cancelled');

create index if not exists service_engagements_company_status_created_idx
 on public.service_engagements(company_id,status,created_at desc,id);
