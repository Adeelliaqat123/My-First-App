-- Run once in Supabase SQL Editor. Do not replace the existing INSERT policy.
-- Narrow metadata access and deletion for the designated Firebase admin only.
create policy "ANDAZ admin reads own product image metadata"
on storage.objects for select to anon, authenticated
using (
  bucket_id = 'product-images'
  and (auth.jwt()->>'iss') = 'https://securetoken.google.com/andaz-development'
  and (auth.jwt()->>'aud') = 'andaz-development'
  and (auth.jwt()->>'sub') = '27m7IXTzMRaJ88ixFmYC4rM38dY2'
  and (storage.foldername(name))[1] = (auth.jwt()->>'sub')
);

create policy "ANDAZ admin deletes own product images"
on storage.objects for delete to anon, authenticated
using (
  bucket_id = 'product-images'
  and (auth.jwt()->>'iss') = 'https://securetoken.google.com/andaz-development'
  and (auth.jwt()->>'aud') = 'andaz-development'
  and (auth.jwt()->>'sub') = '27m7IXTzMRaJ88ixFmYC4rM38dY2'
  and (storage.foldername(name))[1] = (auth.jwt()->>'sub')
);
