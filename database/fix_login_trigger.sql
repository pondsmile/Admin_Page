-- Fix for 500 Error on Login
-- The trigger 'trigger_update_customer_data_in_orders' fires on public.users update (login).
-- It calls 'update_customer_data_in_orders' which updates 'orders' table.
-- If the logged-in user (Admin) doesn't have permission to UPDATE 'orders', this fails.
-- We fix this by making the function SECURITY DEFINER (run as superuser/owner).

CREATE OR REPLACE FUNCTION public.update_customer_data_in_orders()
    RETURNS trigger
    LANGUAGE plpgsql
    SECURITY DEFINER -- Added SECURITY DEFINER to bypass RLS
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
