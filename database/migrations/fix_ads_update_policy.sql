-- Enable RLS on the table (if not already enabled)
ALTER TABLE ads ENABLE ROW LEVEL SECURITY;

-- Create policy to allow update for authenticated users
-- This allows logged-in users to update any ad
CREATE POLICY "Enable update for authenticated users only"
ON ads
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

-- Optional: If you want to allow update for everyone (not recommended for production but good for testing)
-- CREATE POLICY "Enable update for all users"
-- ON ads
-- FOR UPDATE
-- USING (true)
-- WITH CHECK (true);
