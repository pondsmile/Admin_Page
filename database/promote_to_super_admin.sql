-- Step 2: Promote User to Super Admin
-- Run this AFTER creating the user via Supabase Dashboard

-- Instructions:
-- 1. Go to Supabase Dashboard > Authentication > Users
-- 2. Click "Add User" (or "Invite User")
-- 3. Fill in:
--    - Email: hengheng2541@easysell.co.th
--    - Password: hengheng2541
--    - Auto Confirm User: YES (important!)
-- 4. Click "Create User"
-- 5. Copy the User ID from the dashboard
-- 6. Replace USER_ID_HERE below with the actual ID
-- 7. Run this script

DO $$
DECLARE
    target_email text := 'hengheng2541@easysell.co.th';
    v_user_id uuid;
BEGIN
    -- Find the user ID by email
    SELECT id INTO v_user_id FROM auth.users WHERE email = target_email;
    
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'User % not found. Please create via Dashboard first!', target_email;
    END IF;

    -- Update or insert into public.users
    INSERT INTO public.users (
        id,
        email,
        full_name,
        role,
        is_super_admin,
        is_active,
        email_verified,
        google_id, -- Dummy value to satisfy constraint
        created_at,
        updated_at
    ) VALUES (
        v_user_id,
        target_email,
        'HengHeng Super Admin',
        'admin',
        true,
        true,
        true,
        'manual_admin_' || v_user_id::text,
        now(),
        now()
    )
    ON CONFLICT (id) DO UPDATE SET
        is_super_admin = true,
        role = 'admin',
        is_active = true,
        full_name = 'HengHeng Super Admin',
        google_id = CASE 
            WHEN public.users.google_id IS NULL AND public.users.apple_id IS NULL 
            THEN 'manual_admin_' || EXCLUDED.id::text 
            ELSE public.users.google_id 
        END,
        updated_at = now();

    RAISE NOTICE 'Successfully promoted % to Super Admin!', target_email;
END $$;
