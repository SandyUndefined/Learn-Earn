insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', false, 1048576, array['image/png', 'image/jpeg', 'image/webp']),
  ('lesson-assets', 'lesson-assets', true, 10485760, array['image/png', 'image/jpeg', 'image/webp', 'audio/mpeg', 'video/mp4']),
  ('parent-consent-docs', 'parent-consent-docs', false, 5242880, array['image/png', 'image/jpeg', 'application/pdf'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Users can read their avatar files"
on storage.objects for select
to authenticated
using (
  bucket_id = 'avatars'
  and (
    split_part(name, '/', 1) = auth.uid()::text
    or public.is_parent_of_user_id(split_part(name, '/', 1))
    or public.is_admin()
  )
);

create policy "Users can write their avatar files"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = auth.uid()::text
);

create policy "Users can update their avatar files"
on storage.objects for update
to authenticated
using (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = auth.uid()::text
);

create policy "Published lesson assets are readable"
on storage.objects for select
to authenticated
using (bucket_id = 'lesson-assets');

create policy "Parents can manage consent documents"
on storage.objects for all
to authenticated
using (
  bucket_id = 'parent-consent-docs'
  and (
    split_part(name, '/', 1) = auth.uid()::text
    or public.is_admin()
  )
)
with check (
  bucket_id = 'parent-consent-docs'
  and (
    split_part(name, '/', 1) = auth.uid()::text
    or public.is_admin()
  )
);
