-- 1. ดูรายชื่อโซนทั้งหมดเพื่อเอา ID
SELECT id, name, code, province FROM public.zones WHERE is_active = true;

-- 2. ปลด Super Admin (เพื่อให้เห็นเฉพาะโซนที่กำหนด)
UPDATE public.users 
SET is_super_admin = false 
WHERE id = '857aa020-5081-4de7-b390-a2890a6932d1';

-- 3. กำหนดโซนให้แอดมิน (แทนที่ ZONE_ID_HERE ด้วย ID จากข้อ 1)
-- ตัวอย่าง: กำหนดให้ดูแลโซนแรกที่เจอ
WITH first_zone AS (
    SELECT id FROM public.zones WHERE is_active = true LIMIT 1
)
INSERT INTO public.admin_zones (
    admin_id,
    zone_id,
    can_view,
    can_edit,
    can_manage_stores,
    can_manage_riders,
    can_manage_orders
) 
SELECT 
    '857aa020-5081-4de7-b390-a2890a6932d1', -- Admin ID
    id, -- Zone ID from first_zone
    true, -- can_view
    true, -- can_edit
    true, -- can_manage_stores
    true, -- can_manage_riders
    true  -- can_manage_orders
FROM first_zone;

-- ถ้าต้องการกำหนดโซนระบุเอง ให้ใช้คำสั่งนี้แทน:
/*
INSERT INTO public.admin_zones (
    admin_id,
    zone_id,
    can_view,
    can_edit,
    can_manage_stores,
    can_manage_riders,
    can_manage_orders
) VALUES (
    '857aa020-5081-4de7-b390-a2890a6932d1',
    'ใส่-ZONE-ID-ที่ต้องการตรงนี้', 
    true,
    true,
    true,
    true,
    true
);
*/
