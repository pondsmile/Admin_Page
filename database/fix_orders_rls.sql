-- Enable RLS on orders table (returns successful even if already enabled)
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Drop existing policies to avoid conflicts
DROP POLICY IF EXISTS "Admins can view all orders" ON public.orders;
DROP POLICY IF EXISTS "Admins can update orders" ON public.orders;
DROP POLICY IF EXISTS "Store owners can view their store orders" ON public.orders;
DROP POLICY IF EXISTS "Customers can view own orders" ON public.orders;
DROP POLICY IF EXISTS "Riders can view assigned orders" ON public.orders;

-- 1. Admins can view ALL orders
-- Checks if the user has 'admin' role OR is_super_admin flag
CREATE POLICY "Admins can view all orders" ON public.orders
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND (users.role = 'admin' OR users.is_super_admin = true)
    )
  );

-- 2. Admins can update orders (e.g. changing status)
CREATE POLICY "Admins can update orders" ON public.orders
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND (users.role = 'admin' OR users.is_super_admin = true)
    )
  );

-- 3. Store Owners can view orders for their own stores
CREATE POLICY "Store owners can view their store orders" ON public.orders
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.stores
      WHERE stores.id = orders.store_id
      AND stores.owner_id = auth.uid()
    )
  );

-- 4. Customers can view their own orders
CREATE POLICY "Customers can view own orders" ON public.orders
  FOR SELECT
  USING (auth.uid() = customer_id);

-- 5. Riders can view orders assigned to them
CREATE POLICY "Riders can view assigned orders" ON public.orders
  FOR SELECT
  USING (
    rider_id IS NOT NULL 
    AND 
    EXISTS (
      SELECT 1 FROM public.riders
      WHERE riders.id = orders.rider_id
      AND riders.user_id = auth.uid()
    )
  );
