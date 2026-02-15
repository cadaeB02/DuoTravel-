-- Phase 3: Duo Connection & Trip Engine Schema

-- 1. Extend Profiles table
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS duo_partner_id UUID REFERENCES public.profiles(id);
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS duo_id UUID;

-- 2. Duo Invites Table
CREATE TABLE IF NOT EXISTS public.duo_invites (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    inviter_id UUID NOT NULL REFERENCES auth.users(id),
    invitee_email TEXT NOT NULL,
    status TEXT DEFAULT 'pending', -- pending, accepted, rejected
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS for Duo Invites
ALTER TABLE public.duo_invites ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view invites sent to their email" ON public.duo_invites;
CREATE POLICY "Users can view invites sent to their email" ON public.duo_invites
    FOR SELECT USING (invitee_email = (SELECT email FROM auth.users WHERE id = auth.uid()));

DROP POLICY IF EXISTS "Users can view invites they sent" ON public.duo_invites;
CREATE POLICY "Users can view invites they sent" ON public.duo_invites
    FOR SELECT USING (inviter_id = auth.uid());

DROP POLICY IF EXISTS "Users can insert invites" ON public.duo_invites;
CREATE POLICY "Users can insert invites" ON public.duo_invites
    FOR INSERT WITH CHECK (inviter_id = auth.uid());

-- 3. Trips Table
CREATE TABLE IF NOT EXISTS public.trips (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title TEXT NOT NULL,
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ NOT NULL,
    duo_id UUID NOT NULL,
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS for Trips
ALTER TABLE public.trips ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Duo members can view their trips" ON public.trips;
CREATE POLICY "Duo members can view their trips" ON public.trips
    FOR SELECT USING (
        duo_id = (SELECT duo_id FROM public.profiles WHERE id = auth.uid())
    );

DROP POLICY IF EXISTS "Duo members can insert trips" ON public.trips;
CREATE POLICY "Duo members can insert trips" ON public.trips
    FOR INSERT WITH CHECK (
        duo_id = (SELECT duo_id FROM public.profiles WHERE id = auth.uid())
    );

DROP POLICY IF EXISTS "Duo members can update their trips" ON public.trips;
CREATE POLICY "Duo members can update their trips" ON public.trips
    FOR UPDATE USING (
        duo_id = (SELECT duo_id FROM public.profiles WHERE id = auth.uid())
    );

-- 4. Secure Accept Function
CREATE OR REPLACE FUNCTION public.accept_duo_invite(invite_id UUID)
RETURNS VOID AS $$
DECLARE
    v_inviter_id UUID;
    v_invitee_id UUID;
    v_duo_id UUID;
BEGIN
    -- Get IDs and verify status
    SELECT inviter_id, (SELECT id FROM auth.users WHERE email = invitee_email)
    INTO v_inviter_id, v_invitee_id
    FROM public.duo_invites
    WHERE id = invite_id AND status = 'pending';
    
    IF v_invitee_id IS NULL THEN
        RAISE EXCEPTION 'Invitee not found or invite not pending';
    END IF;
    
    -- Ensure the user executing is the invitee
    IF v_invitee_id != auth.uid() THEN
        RAISE EXCEPTION 'Unauthorized';
    END IF;
    
    v_duo_id := uuid_generate_v4();
    
    -- Update Profiles
    UPDATE public.profiles SET duo_partner_id = v_invitee_id, duo_id = v_duo_id WHERE id = v_inviter_id;
    UPDATE public.profiles SET duo_partner_id = v_inviter_id, duo_id = v_duo_id WHERE id = v_invitee_id;
    
    -- Update Invite
    UPDATE public.duo_invites SET status = 'accepted' WHERE id = invite_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
