-- Create admin user in Supabase
-- Email: admin_pond@easysell.co.th
-- Password: admin123

-- Step 1: Create user in auth.users (this needs to be done via Supabase Dashboard or API)
-- You need to go to Supabase Dashboard > Authentication > Users > Add User
-- Or use the Supabase Admin API

-- Step 2: After creating the auth user, insert into public.users table
-- Replace 'USER_ID_FROM_AUTH' with the actual UUID from auth.users

INSERT INTO public.users (
    id,
    email,
    full_name,
    role,
    is_active,
    email_verified,
    is_super_admin,
    created_at,
    updated_at
) VALUES (
    'USER_ID_FROM_AUTH', -- Replace with actual user ID from auth.users
    'admin_pond@easysell.co.th',
    'Admin Pond',
    'admin',
    true,
    true,
    true, -- Set as Super Admin
    NOW(),
    NOW()
);

-- Alternative: If you want to create via SQL directly (requires Supabase service role key)
-- This is a template, you'll need to execute this via Supabase SQL Editor or API
