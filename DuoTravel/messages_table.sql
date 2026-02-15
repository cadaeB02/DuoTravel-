-- Create messages table
CREATE TABLE IF NOT EXISTS public.messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID NOT NULL REFERENCES public.trips(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

-- Policy: Users can view messages for trips they are members of
CREATE POLICY "Users can view messages for trips they belong to" 
ON public.messages FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM public.trip_members
        WHERE trip_members.trip_id = messages.trip_id
        AND trip_members.user_id = auth.uid()
        AND (trip_members.status = 'accepted' OR trip_members.role = 'owner')
    )
);

-- Policy: Users can insert messages for trips they are members of
CREATE POLICY "Users can insert messages for trips they belong to" 
ON public.messages FOR INSERT
WITH CHECK (
    EXISTS (
        SELECT 1 FROM public.trip_members
        WHERE trip_members.trip_id = trip_id
        AND trip_members.user_id = auth.uid()
        AND (trip_members.status = 'accepted' OR trip_members.role = 'owner')
    )
    AND auth.uid() = sender_id
);

-- Enable Realtime for messages
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
