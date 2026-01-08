-- Trigger: Auto-update deposit_status when status changes to deposit_confirmed
-- Run this SQL in your Supabase SQL Editor

-- Create the trigger function
CREATE OR REPLACE FUNCTION sync_deposit_status_on_status_change()
RETURNS TRIGGER AS $$
BEGIN
  -- When status changes to deposit_confirmed, set deposit_status to 'paid'
  IF NEW.status = 'deposit_confirmed' AND OLD.status != 'deposit_confirmed' THEN
    NEW.deposit_status := 'paid';
    NEW.deposit_paid_at := COALESCE(NEW.deposit_paid_at, now());
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Drop existing trigger if exists
DROP TRIGGER IF EXISTS trigger_sync_deposit_status ON preorder_orders;

-- Create the trigger
CREATE TRIGGER trigger_sync_deposit_status
  BEFORE UPDATE ON preorder_orders
  FOR EACH ROW
  EXECUTE FUNCTION sync_deposit_status_on_status_change();

-- Add comment for documentation
COMMENT ON FUNCTION sync_deposit_status_on_status_change() IS 
  'Automatically sets deposit_status to paid when status changes to deposit_confirmed';
