-- Create packing_items table
create table public.packing_items (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid references public.trips(id) on delete cascade not null,
  item_name text not null,
  is_checked boolean default false,
  category text default 'General',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable Row Level Security
alter table public.packing_items enable row level security;

-- Policies

-- Select: Members of the trip can view items
create policy "Trip members can view packing items"
on public.packing_items for select
using (
  exists (
    select 1 from public.trip_members
    where trip_members.trip_id = packing_items.trip_id
    and trip_members.user_id = auth.uid()
  )
);

-- Insert: Members of the trip can add items
create policy "Trip members can add packing items"
on public.packing_items for insert
with check (
  exists (
    select 1 from public.trip_members
    where trip_members.trip_id = packing_items.trip_id
    and trip_members.user_id = auth.uid()
  )
);

-- Update: Members of the trip can update items (check/uncheck)
create policy "Trip members can update packing items"
on public.packing_items for update
using (
  exists (
    select 1 from public.trip_members
    where trip_members.trip_id = packing_items.trip_id
    and trip_members.user_id = auth.uid()
  )
);

-- Delete: Members of the trip can delete items
create policy "Trip members can delete packing items"
on public.packing_items for delete
using (
  exists (
    select 1 from public.trip_members
    where trip_members.trip_id = packing_items.trip_id
    and trip_members.user_id = auth.uid()
  )
);
