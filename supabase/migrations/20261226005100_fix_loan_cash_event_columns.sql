do $$
declare
  definition text;
  old_columns text := 'investor_interest,company_interest,finance_operation_id,reference';
  fixed_columns text := 'investor_interest,company_interest,cash_account_id,category_id,finance_operation_id,reference';
begin
  select pg_get_functiondef('public.record_loan_cash_event(uuid,uuid,uuid,text,uuid,uuid,uuid,numeric,numeric,numeric,text,timestamptz)'::regprocedure) into definition;
  if position(fixed_columns in definition)>0 then
    return;
  end if;
  if position(old_columns in definition)=0 then raise exception 'expected loan cash event definition was not found'; end if;
  execute replace(definition,old_columns,fixed_columns);
end;
$$;
