-- ============================================================
-- DuoTravel Supabase Schema
-- Complete PostgreSQL schema with Row Level Security (RLS)
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- 1. PROFILES TABLE
-- Stores user metadata, linked to Supabase Auth
-- ============================================================
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username TEXT UNIQUE NOT NULL,
    avatar_url TEXT,
    bio TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- RLS for profiles
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own profile"
    ON profiles FOR SELECT
    USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
    ON profiles FOR UPDATE
    USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile"
    ON profiles FOR INSERT
    WITH CHECK (auth.uid() = id);

-- ============================================================
-- 2. TRIPS TABLE
-- Core planning unit - the trip itself
-- ============================================================
CREATE TABLE trips (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    destination TEXT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    total_budget NUMERIC DEFAULT 0.00,
    cover_image_name TEXT DEFAULT 'airplane',
    is_active BOOLEAN DEFAULT false,
    is_archived BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- ============================================================
-- 3. TRIP_MEMBERS TABLE
-- Links users to trips (Many-to-Many with roles)
-- ============================================================
CREATE TABLE trip_members (
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE,
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT CHECK (role IN ('owner', 'editor', 'viewer')) DEFAULT 'editor',
    joined_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (trip_id, user_id)
);

-- RLS for trip_members
ALTER TABLE trip_members ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view trip memberships they belong to"
    ON trip_members FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert themselves into trips"
    ON trip_members FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own membership"
    ON trip_members FOR DELETE
    USING (auth.uid() = user_id);

-- RLS for trips (depends on trip_members)
ALTER TABLE trips ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view trips they are members of"
    ON trips FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = trips.id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can insert trips (and become owner)"
    ON trips FOR INSERT
    WITH CHECK (true);

CREATE POLICY "Owners and editors can update trips"
    ON trips FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = trips.id
            AND trip_members.user_id = auth.uid()
            AND trip_members.role IN ('owner', 'editor')
        )
    );

CREATE POLICY "Only owners can delete trips"
    ON trips FOR DELETE
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = trips.id
            AND trip_members.user_id = auth.uid()
            AND trip_members.role = 'owner'
        )
    );

-- ============================================================
-- 4. EXPENSES TABLE
-- Track spending per trip
-- ============================================================
CREATE TABLE expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    title TEXT NOT NULL,
    amount NUMERIC NOT NULL,
    category TEXT CHECK (category IN ('Food', 'Transport', 'Lodging', 'Activities', 'Shopping', 'Other')) DEFAULT 'Other',
    date TIMESTAMPTZ DEFAULT now(),
    created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS for expenses
ALTER TABLE expenses ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Trip members can view expenses"
    ON expenses FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = expenses.trip_id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Trip members can insert expenses"
    ON expenses FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = expenses.trip_id
            AND trip_members.user_id = auth.uid()
            AND trip_members.role IN ('owner', 'editor')
        )
    );

CREATE POLICY "Users can update their own expenses"
    ON expenses FOR UPDATE
    USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own expenses"
    ON expenses FOR DELETE
    USING (auth.uid() = user_id);

-- ============================================================
-- 5. TRIP_NOTES TABLE
-- Wishlist items, local gems, logistics notes
-- ============================================================
CREATE TABLE trip_notes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    content TEXT NOT NULL,
    type TEXT CHECK (type IN ('wishlist', 'gem', 'logistic')) DEFAULT 'wishlist',
    date TIMESTAMPTZ DEFAULT now(),
    created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS for trip_notes
ALTER TABLE trip_notes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Trip members can view notes"
    ON trip_notes FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = trip_notes.trip_id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Trip members can insert notes"
    ON trip_notes FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = trip_notes.trip_id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can update their own notes"
    ON trip_notes FOR UPDATE
    USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own notes"
    ON trip_notes FOR DELETE
    USING (auth.uid() = user_id);

-- ============================================================
-- 6. MESSAGES TABLE
-- Real-time trip-specific chat
-- ============================================================
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS for messages
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Trip members can view messages"
    ON messages FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = messages.trip_id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Trip members can send messages"
    ON messages FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM trip_members
            WHERE trip_members.trip_id = messages.trip_id
            AND trip_members.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can delete their own messages"
    ON messages FOR DELETE
    USING (auth.uid() = user_id);

-- ============================================================
-- 7. WIDGET_CONFIGS TABLE
-- Dashboard widget preferences per trip per user
-- ============================================================
CREATE TABLE widget_configs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID REFERENCES trips(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES profiles(id) NOT NULL,
    active_widgets TEXT[] DEFAULT ARRAY['weather', 'currency', 'time', 'tickets'],
    temperature_unit TEXT CHECK (temperature_unit IN ('F', 'C')) DEFAULT 'F',
    target_currency TEXT DEFAULT 'USD',
    UNIQUE (trip_id, user_id)
);

-- RLS for widget_configs
ALTER TABLE widget_configs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own widget configs"
    ON widget_configs FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own widget configs"
    ON widget_configs FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own widget configs"
    ON widget_configs FOR UPDATE
    USING (auth.uid() = user_id);

-- ============================================================
-- HELPER FUNCTION: Auto-create profile on signup
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, username)
    VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'username', NEW.email));
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-create profile
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- HELPER FUNCTION: Auto-add creator as trip owner
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_trip()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.trip_members (trip_id, user_id, role)
    VALUES (NEW.id, auth.uid(), 'owner');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-add owner
CREATE TRIGGER on_trip_created
    AFTER INSERT ON trips
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_trip();

-- ============================================================
-- INDEXES for performance
-- ============================================================
CREATE INDEX idx_trip_members_user_id ON trip_members(user_id);
CREATE INDEX idx_trip_members_trip_id ON trip_members(trip_id);
CREATE INDEX idx_expenses_trip_id ON expenses(trip_id);
CREATE INDEX idx_trip_notes_trip_id ON trip_notes(trip_id);
CREATE INDEX idx_messages_trip_id ON messages(trip_id);
CREATE INDEX idx_messages_created_at ON messages(created_at DESC);
