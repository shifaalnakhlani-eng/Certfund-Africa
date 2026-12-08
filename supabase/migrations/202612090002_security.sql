create function public.is_certfund_admin() returns boolean
language sql stable set search_path='' as $$
 select coalesce((auth.jwt()->'app_metadata'->>'role') = 'admin', false)
$$;
revoke all on function public.is_certfund_admin() from public;
grant execute on function public.is_certfund_admin() to anon, authenticated;

do $$
declare t text;
begin
 foreach t in array array['projects','team_members','testimonials','success_stories','partners','users',
  'students','sponsor_users','sponsors','applications','sponsor_assignments','sponsor_applications',
  'application_history','notifications'] loop
  execute format('alter table public.%I enable row level security', t);
  execute format('revoke all on public.%I from anon, authenticated', t);
  execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  execute format('create policy admin_manage on public.%I to authenticated using (public.is_certfund_admin()) with check (public.is_certfund_admin())',t);
 end loop;
 foreach t in array array['projects','team_members','testimonials','success_stories','partners'] loop
  execute format('grant select on public.%I to anon',t);
  execute format('create policy public_content on public.%I for select to anon, authenticated using (true)',t);
 end loop;
end $$;

create policy own_profile on public.users for select to authenticated using (id=auth.uid());
create policy own_student on public.students for select to authenticated using (id=auth.uid());
create policy create_student on public.students for insert to authenticated with check (
 id=auth.uid() and auth.jwt()->'app_metadata'->>'role'='applicant' and registration_status='pending');
create policy own_sponsor on public.sponsor_users for select to authenticated using (id=auth.uid());
create policy create_sponsor on public.sponsor_users for insert to authenticated with check (
 id=auth.uid() and auth.jwt()->'app_metadata'->>'role'='sponsor' and account_status='pending' and approval_status='pending');
create policy own_applications on public.applications for select to authenticated using (applicant_id=auth.uid());
create policy create_application on public.applications for insert to authenticated with check (
 applicant_id=auth.uid() and auth.jwt()->'app_metadata'->>'role'='applicant'
 and status='pending' and current_stage=1 and stage1_status='pending' and stage2_status='not_started'
 and assigned_sponsor_id is null);
create policy own_assignments on public.sponsor_assignments for select to authenticated using (sponsor_id=auth.uid());
create policy own_sponsor_applications on public.sponsor_applications for select to authenticated using (sponsor_id=auth.uid());
create policy create_own_sponsor_application on public.sponsor_applications for insert to authenticated with check (
 sponsor_id=auth.uid() and auth.jwt()->'app_metadata'->>'role'='sponsor' and status='pending');
create policy own_application_history on public.application_history for select to authenticated using (
 exists(select 1 from public.applications a where a.id=application_id and a.applicant_id=auth.uid()));
create policy own_notifications on public.notifications for select to authenticated using (user_id=auth.uid());

-- Owners mark their notifications read without mutating the message or recipient.
create function public.mark_certfund_notification_read(notification_id uuid) returns void
language sql security definer set search_path='' as $$
 update public.notifications set is_read=true where id=notification_id and user_id=auth.uid()
$$;
revoke all on function public.mark_certfund_notification_read(uuid) from public;
grant execute on function public.mark_certfund_notification_read(uuid) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('student-documents','student-documents',false,5242880,array['application/pdf','image/jpeg','image/png']),
 ('sponsor-documents','sponsor-documents',false,5242880,array['application/pdf','image/jpeg','image/png']),
 ('application-documents','application-documents',false,5242880,array['application/pdf','image/jpeg','image/png']),
 ('project-images','project-images',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('team-images','team-images',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('testimonial-images','testimonial-images',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('success-story-images','success-story-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=excluded.public,file_size_limit=excluded.file_size_limit,
 allowed_mime_types=excluded.allowed_mime_types;

create policy certfund_document_upload on storage.objects for insert to authenticated with check (
 split_part(name,'/',1)=auth.uid()::text and (
 (bucket_id in ('student-documents','application-documents') and auth.jwt()->'app_metadata'->>'role'='applicant')
 or (bucket_id='sponsor-documents' and auth.jwt()->'app_metadata'->>'role'='sponsor')));
create policy certfund_document_owner_select on storage.objects for select to authenticated using (
 bucket_id in ('student-documents','sponsor-documents','application-documents') and
 (split_part(name,'/',1)=auth.uid()::text or public.is_certfund_admin()));
create policy certfund_admin_media on storage.objects to authenticated using (
 bucket_id in ('project-images','team-images','testimonial-images','success-story-images') and public.is_certfund_admin())
 with check (bucket_id in ('project-images','team-images','testimonial-images','success-story-images') and public.is_certfund_admin());
