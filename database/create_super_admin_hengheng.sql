-- Create Super Admin User: hengheng2541@easysell.co.th
-- Password: hengheng2541

-- Enable pgcrypto for password hashing if not already enabled
CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
DECLARE
  new_uid uuid := gen_random_uuid();
  user_email text := 'hengheng2541@easysell.co.th';
  user_password text := 'hengheng2541';
  encrypted_pw text;
BEGIN
  -- Generate bcrypt password hash
  encrypted_pw := crypt(user_password, gen_salt('bf'));
  
  ---------------------------------------------------------
  -- 1. Try to create user in auth.users
  ---------------------------------------------------------
  BEGIN
    INSERT INTO auth.users (
      instance_id,
      id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_app_meta_data,
      raw_user_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token
    ) VALUES (
      '00000000-0000-0000-0000-000000000000',
      new_uid,
      'authenticated',
      'authenticated',
      user_email,
      encrypted_pw,
      now(),
      '{"provider": "email", "providers": ["email"]}',
      '{}',
      now(),
      now(),
      '',
      ''
    );
    
    -- IMPORTANT: Create Identity for Email Provider
    -- Without this, Supabase Auth won't recognize the provider properly in the dashboard
    INSERT INTO auth.identities (
      id,
      user_id,
      identity_data,
      provider,
      provider_id,
      last_sign_in_at,
      created_at,
      updated_at
    ) VALUES (
      new_uid, -- For email provider, identity_id is usually same as user_id
      new_uid,
      jsonb_build_object('sub', new_uid, 'email', user_email),
      'email',
      new_uid::text,
      now(),
      now(),
      now()
    );

  EXCEPTION WHEN unique_violation THEN
    -- User already exists in auth, retrieve ID
    SELECT id INTO new_uid FROM auth.users WHERE email = user_email;
    RAISE NOTICE 'Auth user % already exists (ID: %).', user_email, new_uid;
    
    -- Ensure identity exists even if user exists
    BEGIN
      INSERT INTO auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
      VALUES (new_uid, new_uid, jsonb_build_object('sub', new_uid, 'email', user_email), 'email', new_uid::text, now(), now(), now());
    EXCEPTION WHEN unique_violation THEN
      RAISE NOTICE 'Identity already exists for user %', user_email;
    END;
    
  END;

  ---------------------------------------------------------
  -- 2. Create or Update public.users
  ---------------------------------------------------------
  -- Note: We provide a dummy google_id to satisfy the constraint if needed, 
  -- BUT since we are now a proper email user, we might not strictly need it if the constraint allows ONLY google/apple?
  -- Checking schema: CONSTRAINT users_auth_provider_check CHECK (((google_id IS NOT NULL) OR (apple_id IS NOT NULL)))
  -- Ah, the constraint REQUIRES google_id OR apple_id. So regular email users are technically not allowed by this constraint?
  -- That seems like a design choice in the existing schema. We must respect it by keeping the dummy ID.
  
  INSERT INTO public.users (
    id,
    email,
    full_name,
    role,
    is_super_admin,
    is_active,
    email_verified,
    google_id,
    created_at,
    updated_at
  ) VALUES (
    new_uid,
    user_email,
    'HengHeng Super Admin',
    'admin',
    true,
    true,
    true,
    'manual_admin_' || new_uid::text, -- Dummy ID to satisfy current table constraints
    now(),
    now()
  )
  ON CONFLICT (id) DO UPDATE SET
    is_super_admin = true,
    role = 'admin',
    is_active = true,
    -- Ensure we satisfy constraint if both are null
    google_id = CASE 
      WHEN public.users.google_id IS NULL AND public.users.apple_id IS NULL 
      THEN 'manual_admin_' || EXCLUDED.id::text 
      ELSE public.users.google_id 
    END,
    updated_at = now();
    
    RAISE NOTICE 'Successfully configured Super Admin for %', user_email;

END $$;
