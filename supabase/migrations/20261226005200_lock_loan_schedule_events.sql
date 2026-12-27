do $$
declare
  definition text;
  old_query text := 'select * into s from public.loan_schedule where id=p_schedule and contract_id=c.id;';
  locked_query text := 'select * into s from public.loan_schedule where id=p_schedule and contract_id=c.id for update;';
begin
  select pg_get_functiondef('public.record_loan_cash_event(uuid,uuid,uuid,text,uuid,uuid,uuid,numeric,numeric,numeric,text,timestamptz)'::regprocedure) into definition;
  if position(old_query in definition)=0 then raise exception 'expected unlocked loan schedule query was not found'; end if;
  execute replace(definition,old_query,locked_query);
end;
$$;
