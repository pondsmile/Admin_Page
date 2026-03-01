-- Allow anon and authenticated to INSERT into admin_activity_logs (for logging login failures)
ALTER TABLE public.admin_activity_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow insert for all users" ON public.admin_activity_logs
FOR INSERT
WITH CHECK (true);

-- Allow admins to view logs
CREATE POLICY "Admins can view logs" ON public.admin_activity_logs
FOR SELECT
USING (
  auth.uid() IN (
    SELECT id FROM public.users WHERE role = 'admin'
  )
);
