-- Phase 4: Lifecycle & Archiving Schema

-- 1. Add columns to Trips
ALTER TABLE public.trips 
ADD COLUMN IF NOT EXISTS is_archived BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'upcoming';
