-- Delete User Script for: hengheng2541@easysell.co.th
-- Use this if you cannot delete via Supabase Dashboard

DO $$
DECLARE
    target_email text := 'hengheng2541@easysell.co.th';
    v_user_id uuid;
BEGIN
    -- 1. Find the User ID
    SELECT id INTO v_user_id FROM auth.users WHERE email = target_email;
    
    -- Try to find in public.users if not found in auth
    IF v_user_id IS NULL THEN
        SELECT id INTO v_user_id FROM public.users WHERE email = target_email;
    END IF;

    IF v_user_id IS NOT NULL THEN
        RAISE NOTICE 'Found user % with ID: %', target_email, v_user_id;

        -- 2. Remove references (dependencies) that might block deletion
        -- Delete from admin_zones
        DELETE FROM public.admin_zones WHERE admin_id = v_user_id;
        
        -- Delete from admin_activity_logs (optional, but good for cleanup)
        DELETE FROM public.admin_activity_logs WHERE admin_id = v_user_id;

        -- 3. Delete from public.users
        DELETE FROM public.users WHERE id = v_user_id;

        -- 4. Delete from auth.identities
        DELETE FROM auth.identities WHERE user_id = v_user_id;

        -- 5. Delete from auth.users (Core Auth User)
        DELETE FROM auth.users WHERE id = v_user_id;

        RAISE NOTICE 'Successfully deleted user %', target_email;
    ELSE
        RAISE NOTICE 'User % not found in auth.users or public.users', target_email;
    END IF;
END $$;
