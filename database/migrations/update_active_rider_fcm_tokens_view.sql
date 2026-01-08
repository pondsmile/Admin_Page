-- Migration: Update active_rider_fcm_tokens view to filter only available riders
-- Created: 2025-12-06
-- Description: แก้ไข view active_rider_fcm_tokens ให้กรองเฉพาะไรเดอร์ที่เปิดรับงานอยู่ (is_available = true)

-- Drop existing view
DROP VIEW IF EXISTS public.active_rider_fcm_tokens;

-- Create updated view with is_available filter
CREATE VIEW public.active_rider_fcm_tokens AS
 SELECT rt.id,
    rt.rider_id,
    rt.fcm_token,
    rt.device_type,
    rt.is_active,
    rt.created_at,
    rt.updated_at,
    r.user_id,
    r.is_available,
    u.full_name AS rider_name
   FROM ((public.rider_fcm_tokens rt
     JOIN public.riders r ON ((rt.rider_id = r.id)))
     JOIN public.users u ON ((r.user_id = u.id)))
  WHERE (rt.is_active = true)
    AND (r.is_available = true);

-- Add comment to explain the view
COMMENT ON VIEW public.active_rider_fcm_tokens IS 
'View สำหรับดึง FCM tokens ของไรเดอร์ที่ยังใช้งานอยู่ (is_active = true) และกำลังเปิดรับงานอยู่ (is_available = true)';
