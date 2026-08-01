-- RPC Functions for Secure Updates
-- Run this in Supabase SQL Editor

-- 1. Activate Premium Trial (Secure RPC)
-- Replaces direct client update of 'is_premium'
CREATE OR REPLACE FUNCTION activate_premium_trial()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE profiles
  SET is_premium = true, 
      premium_expiry = (NOW() + INTERVAL '30 days')
  WHERE id = auth.uid();
END;
$$;


-- 2. Connect Duo Partner via Code (Secure RPC)
-- Replaces direct client update of 'family_id'
CREATE OR REPLACE FUNCTION connect_partner_by_code(code_input text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  target_user_id uuid;
  target_family_id text;
  my_id uuid := auth.uid();
  new_family_id text;
BEGIN
  -- 1. Find partner by code
  SELECT id, family_id INTO target_user_id, target_family_id
  FROM profiles
  WHERE partner_code = code_input
  LIMIT 1;

  IF target_user_id IS NULL THEN
    RETURN false; -- Code invalid
  END IF;

  IF target_user_id = my_id THEN
    RETURN false; -- Cannot connect to self
  END IF;

  -- 2. Determine Family ID
  IF target_family_id IS NOT NULL THEN
     new_family_id := target_family_id;
  ELSE
     -- Create new Family ID
     new_family_id := 'family_' || gen_random_uuid();
     -- Set target user's family_id first (requires Security Definer to work if RLS blocks update)
     UPDATE profiles SET family_id = new_family_id WHERE id = target_user_id;
  END IF;

  -- 3. Update my family_id
  UPDATE profiles SET family_id = new_family_id WHERE id = my_id;

  RETURN true;
END;
$$;
