-- Allow members to UPDATE attachments (e.g. rename)
create policy "Trip members can update attachments"
on attachments for update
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

-- Allow members to DELETE attachments
create policy "Trip members can delete attachments"
on attachments for delete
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
