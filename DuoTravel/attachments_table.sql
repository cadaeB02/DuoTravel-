-- Create attachments table for Ticket Wallet
-- Phase 3.5

create table if not exists attachments (
    id uuid default gen_random_uuid() primary key,
    trip_id uuid references trips(id) on delete cascade not null,
    file_path text not null, -- Path in Supabase Storage
    file_name text not null, -- Display name (e.g., "Boarding Pass.pdf")
    uploaded_by uuid references auth.users(id) not null,
    created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS
alter table attachments enable row level security;

-- Policy: View Attachments (Members Only)
create policy "Trip members can view attachments"
on attachments for select
using (
    exists (
        select 1 from trip_members
        where trip_members.trip_id = attachments.trip_id
        and trip_members.user_id = auth.uid()
        and trip_members.status = 'accepted'
    )
    or
    exists (
        select 1 from trips
        where trips.id = attachments.trip_id
        and trips.created_by = auth.uid()
    )
);

-- Policy: Upload Attachments (Members Only)
create policy "Trip members can upload attachments"
on attachments for insert
with check (
    (
        exists (
            select 1 from trip_members
            where trip_members.trip_id = attachments.trip_id
            and trip_members.user_id = auth.uid()
            and trip_members.status = 'accepted'
        )
        or
        exists (
            select 1 from trips
            where trips.id = attachments.trip_id
            and trips.created_by = auth.uid()
        )
    )
    and
    uploaded_by = auth.uid()
);

-- Enable Realtime
alter publication supabase_realtime add table attachments;
