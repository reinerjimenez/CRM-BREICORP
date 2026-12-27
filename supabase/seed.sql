-- Semillas exclusivamente ficticias. Añadir fixtures durante cada paso.
insert into public.companies (id, name, ruc, currency_code) values
  ('a0000000-0000-4000-8000-000000000001', 'Breicorp Demo', '20100000001', 'PEN'),
  ('a0000000-0000-4000-8000-000000000002', 'Breicorp Capital Demo', '20100000002', 'PEN');

insert into public.departments (id, company_id, name) values
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Administración'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002', 'Capital');
