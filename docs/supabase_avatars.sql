-- Run once in the Supabase SQL Editor (project used by ANDAZ).
-- Creates a public "avatars" bucket for profile photos. Each signed-in
-- Firebase user may write only their own folder: avatars/<firebase-uid>/avatar
-- Requires Firebase to be set up as a third-party auth provider (already used
-- for product images). Replace andaz-development if your Firebase project differs.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy "ANDAZ users upload own avatar"
on storage.objects for insert to anon, authenticated
with check (
  bucket_id = 'avatars'
  and (auth.jwt()->>'iss') = 'https://securetoken.google.com/andaz-development'
  and (auth.jwt()->>'aud') = 'andaz-development'
  and (storage.foldername(name))[1] = (auth.jwt()->>'sub')
);

create policy "ANDAZ users replace own avatar"
on storage.objects for update to anon, authenticated
using (
  bucket_id = 'avatars'
  and (auth.jwt()->>'iss') = 'https://securetoken.google.com/andaz-development'
  and (auth.jwt()->>'aud') = 'andaz-development'
  and (storage.foldername(name))[1] = (auth.jwt()->>'sub')
);

-- Upsert needs to read the existing object's metadata.
create policy "ANDAZ users read own avatar metadata"
on storage.objects for select to anon, authenticated
using (
  bucket_id = 'avatars'
  and (auth.jwt()->>'iss') = 'https://securetoken.google.com/andaz-development'
  and (auth.jwt()->>'aud') = 'andaz-development'
  and (storage.foldername(name))[1] = (auth.jwt()->>'sub')
);
