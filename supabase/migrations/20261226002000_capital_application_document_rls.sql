drop policy documents_read_scope on public.documents;
create policy documents_read_scope on public.documents for select to authenticated using (
 status='active' and (
  owner_id=(select auth.uid())
  or public.has_permission('documents.read',company_id,taxpayer_id,resource_type,resource_id)
  or (resource_type='loan_application' and (public.has_permission('capital.read',company_id,null,resource_type,resource_id) or public.has_permission('capital.manage',company_id,null,resource_type,resource_id)))
 )
);

drop policy private_documents_read_scope on storage.objects;
create policy private_documents_read_scope on storage.objects for select to authenticated using (
 bucket_id='private-documents' and exists(
  select 1 from public.documents d where d.bucket_id=storage.objects.bucket_id and d.object_path=storage.objects.name and d.status='active'
   and (d.owner_id=(select auth.uid()) or public.has_permission('documents.read',d.company_id,d.taxpayer_id,d.resource_type,d.resource_id)
    or (d.resource_type='loan_application' and (public.has_permission('capital.read',d.company_id,null,d.resource_type,d.resource_id) or public.has_permission('capital.manage',d.company_id,null,d.resource_type,d.resource_id))))
 )
);
