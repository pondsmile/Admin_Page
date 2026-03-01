-- Optimize trigger to ONLY run when profile info actually changes.
-- Prevents it from running on login (when only last_login_at changes), 
-- which saves performance and avoids unnecessary permission checks.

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
