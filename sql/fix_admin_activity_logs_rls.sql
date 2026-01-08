-- Fix RLS Policy for admin_activity_logs table
-- This allows admin users to insert activity logs

-- Drop existing policies if any
DROP POLICY IF EXISTS "Allow admin insert activity logs" ON admin_activity_logs;
DROP POLICY IF EXISTS "Allow admin view activity logs" ON admin_activity_logs;

-- Create policy to allow admins to insert their own activity logs
CREATE POLICY "Allow admin insert activity logs" 
ON admin_activity_logs 
FOR INSERT 
TO authenticated 
WITH CHECK (
  auth.uid() IN (
    SELECT id FROM users WHERE role = 'admin'
  )
);

-- Create policy to allow admins to view all activity logs
CREATE POLICY "Allow admin view activity logs" 
ON admin_activity_logs 
FOR SELECT 
TO authenticated 
USING (
  auth.uid() IN (
    SELECT id FROM users WHERE role = 'admin'
  )
);

-- Verify policies
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies 
WHERE tablename = 'admin_activity_logs';
