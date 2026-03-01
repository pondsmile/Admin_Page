-- Force Delete User: hengheng2541@easysell.co.th
-- This bypasses all constraints and removes the user completely

DO $$
DECLARE
    target_email text := 'hengheng2541@easysell.co.th';
    v_user_id uuid;
BEGIN
    -- Find user ID from either auth or public
    SELECT id INTO v_user_id FROM auth.users WHERE email = target_email;
    
    IF v_user_id IS NULL THEN
        SELECT id INTO v_user_id FROM public.users WHERE email = target_email;
    END IF;

    IF v_user_id IS NOT NULL THEN
        RAISE NOTICE 'Deleting user % (ID: %)', target_email, v_user_id;

        -- Disable triggers temporarily to avoid cascade issues
        SET session_replication_role = replica;

        -- Delete from all related tables
        DELETE FROM public.admin_zones WHERE admin_id = v_user_id;
        DELETE FROM public.admin_activity_logs WHERE admin_id = v_user_id;
        DELETE FROM public.admin_export_logs WHERE admin_id = v_user_id;
        
        -- Delete from public.users first
        DELETE FROM public.users WHERE id = v_user_id;
        
        -- Delete from auth schema
        DELETE FROM auth.identities WHERE user_id = v_user_id;
        DELETE FROM auth.sessions WHERE user_id = v_user_id;
        DELETE FROM auth.refresh_tokens WHERE user_id::uuid = v_user_id;
        DELETE FROM auth.users WHERE id = v_user_id;

        -- Re-enable triggers
        SET session_replication_role = DEFAULT;

        RAISE NOTICE 'Successfully deleted user %', target_email;
    ELSE
        RAISE NOTICE 'User % not found', target_email;
    END IF;
END $$;
