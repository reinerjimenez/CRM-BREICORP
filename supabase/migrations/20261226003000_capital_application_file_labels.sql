alter table public.loan_application_documents add column original_name text not null default 'evidencia' check(length(trim(original_name)) between 1 and 160);

create function public.register_loan_application_document(p_application uuid,p_object_path text,p_category text,p_owner uuid,p_original_name text) returns uuid language plpgsql security definer set search_path='' as $$
declare document_id uuid;
begin
 if p_original_name is null or length(trim(p_original_name)) not between 1 and 160 then raise exception 'invalid private document name' using errcode='22023'; end if;
 document_id:=public.register_loan_application_document(p_application,p_object_path,p_category,p_owner);
 update public.loan_application_documents set original_name=trim(p_original_name) where loan_application_documents.document_id=document_id;
 return document_id;
end; $$;
revoke all on function public.register_loan_application_document(uuid,text,text,uuid,text) from public,anon;
grant execute on function public.register_loan_application_document(uuid,text,text,uuid,text) to authenticated;
