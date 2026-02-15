-- Add message_type column to messages table
ALTER TABLE public.messages 
ADD COLUMN IF NOT EXISTS message_type TEXT NOT NULL DEFAULT 'text';

-- Update existing messages to be 'text' (redundant with DEFAULT but safe)
UPDATE public.messages SET message_type = 'text' WHERE message_type IS NULL;
