-- Consolidated Fix for All Login Issues
-- Run this script to fix all known login problems

-- ============================================
-- 1. Fix RLS Policy for admin_activity_logs
-- ============================================
ALTER TABLE public.admin_activity_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow insert for all users" ON public.admin_activity_logs;
CREATE POLICY "Allow insert for all users" ON public.admin_activity_logs
FOR INSERT
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can view logs" ON public.admin_activity_logs;
CREATE POLICY "Admins can view logs" ON public.admin_activity_logs
FOR SELECT
USING (
  auth.uid() IN (
    SELECT id FROM public.users WHERE role = 'admin'
  )
);

-- ============================================
-- 2. Fix update_customer_data_in_orders Trigger
-- ============================================
CREATE OR REPLACE FUNCTION public.update_customer_data_in_orders()
    RETURNS trigger
    LANGUAGE plpgsql
    SECURITY DEFINER -- Run with owner privileges to bypass RLS
    AS $$
BEGIN
    -- อัปเดตข้อมูลลูกค้าในออเดอร์ทั้งหมดเมื่อข้อมูลผู้ใช้เปลี่ยน
    UPDATE orders 
    SET 
        customer_name = NEW.full_name,
        customer_phone = NEW.phone,
        customer_email = NEW.email,
        customer_line_id = NEW.line_id
    WHERE customer_id = NEW.id;
    
    RETURN NEW;
END;
$$;

-- ============================================
-- 3. Optimize Trigger to Only Fire on Profile Changes
-- ============================================
DROP TRIGGER IF EXISTS trigger_update_customer_data_in_orders ON public.users;

CREATE TRIGGER trigger_update_customer_data_in_orders
    AFTER UPDATE OF full_name, phone, email, line_id ON public.users
    FOR EACH ROW
    WHEN (
        OLD.full_name IS DISTINCT FROM NEW.full_name OR
        OLD.phone IS DISTINCT FROM NEW.phone OR
        OLD.email IS DISTINCT FROM NEW.email OR
        OLD.line_id IS DISTINCT FROM NEW.line_id
    )
    EXECUTE FUNCTION public.update_customer_data_in_orders();

-- Success message
DO $$
BEGIN
    RAISE NOTICE 'All login fixes applied successfully!';
END $$;
