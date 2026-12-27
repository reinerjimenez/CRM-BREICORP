create or replace function public.portal_person_is_active_contract_investor(p_contract uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(
  select 1
  from public.loan_contract_investors i
  join public.loan_contracts c on c.id=i.contract_id
  join public.capital_portal_identities identity_record on identity_record.person_id=i.person_id
  where i.contract_id=p_contract
    and identity_record.user_id=(select auth.uid())
    and identity_record.identity_status='verified'
    and c.status='active'
 );
$$;
revoke all on function public.portal_person_is_active_contract_investor(uuid) from public,anon;
grant execute on function public.portal_person_is_active_contract_investor(uuid) to authenticated;

drop policy loan_contracts_read on public.loan_contracts;
create policy loan_contracts_read on public.loan_contracts for select to authenticated using(
 exists(
  select 1 from public.loan_applications a
  where a.id=application_id and (
   public.has_permission('capital.read',a.company_id,null,'loan_application',a.id)
   or public.has_permission('capital.manage')
   or (loan_contracts.status='active' and public.portal_person_is_verified(a.applicant_person_id))
  )
 )
 or public.portal_person_is_active_contract_investor(loan_contracts.id)
);
