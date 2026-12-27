do $$
declare
  current_definition text;
  corrected_definition text;
begin
  select pg_get_functiondef('public.create_saas_subscription(uuid,uuid,uuid,uuid,uuid,date,date,date,numeric)'::regprocedure)
  into current_definition;

  corrected_definition := replace(
    current_definition,
    'select p.id,person.full_name into customer_id,customer_label',
    'select p.person_id,person.full_name into customer_id,customer_label'
  );

  if corrected_definition = current_definition then
    if position('select p.person_id,person.full_name into customer_id,customer_label' in current_definition)=0 then
      raise exception 'expected create_saas_subscription customer mapping was not found';
    end if;
  end if;

  execute corrected_definition;
end;
$$;
