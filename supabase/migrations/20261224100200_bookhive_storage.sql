-- Storage buckets. Each reader writes only inside a folder named after their
-- own user id; the images themselves are public.

begin;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('profile-avatars', 'profile-avatars', true, 5242880,
   array['image/jpeg', 'image/png', 'image/webp']),
  ('community-post-media', 'community-post-media', true, 10485760,
   array['image/jpeg', 'image/png', 'image/webp']),
  ('listing-photos', 'listing-photos', true, 10485760,
   array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Rules of the older layout. The read rule let signed-out visitors list every
-- file. The other three are the same as the ones below, without listing-photos.
drop policy if exists bookhive_public_media_read on storage.objects;
drop policy if exists bookhive_user_media_insert on storage.objects;
drop policy if exists bookhive_user_media_update on storage.objects;
drop policy if exists bookhive_user_media_delete on storage.objects;

drop policy if exists bookhive_media_read on storage.objects;
create policy bookhive_media_read on storage.objects for select to authenticated
  using (bucket_id in ('profile-avatars', 'community-post-media', 'listing-photos'));

drop policy if exists bookhive_media_insert on storage.objects;
create policy bookhive_media_insert on storage.objects for insert to authenticated
  with check (
    bucket_id in ('profile-avatars', 'community-post-media', 'listing-photos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists bookhive_media_update on storage.objects;
create policy bookhive_media_update on storage.objects for update to authenticated
  using (
    bucket_id in ('profile-avatars', 'community-post-media', 'listing-photos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists bookhive_media_delete on storage.objects;
create policy bookhive_media_delete on storage.objects for delete to authenticated
  using (
    bucket_id in ('profile-avatars', 'community-post-media', 'listing-photos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Access rules add up, so one broad rule left in the project would open these
-- buckets again. Restrictive rules limit all the others: whatever else exists,
-- nobody writes in another reader's folder. Other buckets are not affected.
drop policy if exists bookhive_own_folder_insert on storage.objects;
create policy bookhive_own_folder_insert on storage.objects
  as restrictive for insert to public
  with check (
    bucket_id not in ('profile-avatars', 'community-post-media', 'listing-photos')
    or (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists bookhive_own_folder_update on storage.objects;
create policy bookhive_own_folder_update on storage.objects
  as restrictive for update to public
  using (
    bucket_id not in ('profile-avatars', 'community-post-media', 'listing-photos')
    or (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists bookhive_own_folder_delete on storage.objects;
create policy bookhive_own_folder_delete on storage.objects
  as restrictive for delete to public
  using (
    bucket_id not in ('profile-avatars', 'community-post-media', 'listing-photos')
    or (storage.foldername(name))[1] = (select auth.uid())::text
  );

commit;
