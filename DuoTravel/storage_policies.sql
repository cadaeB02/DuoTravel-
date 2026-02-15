-- Allow authenticated uploads to the "trip_attachments" bucket
create policy "Allow authenticated uploads"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'trip_attachments'
);

-- Allow public read access (if not already covered by "Public Bucket" setting)
create policy "Allow public read access"
on storage.objects for select
to public
using (
  bucket_id = 'trip_attachments'
);
