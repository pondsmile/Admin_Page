-- Migration: Add notification tracking columns to store_active_orders
-- Created: 2025-12-07
-- Purpose: เพิ่มคอลัมน์สำหรับติดตามการส่ง notification ซ้ำทุก 30 วินาที

-- 1. เพิ่มคอลัมน์ใหม่
ALTER TABLE public.store_active_orders
ADD COLUMN last_notification_sent_at TIMESTAMP WITH TIME ZONE,
ADD COLUMN notification_retry_count INTEGER DEFAULT 0 NOT NULL;

-- 2. เพิ่ม comment อธิบาย
COMMENT ON COLUMN public.store_active_orders.last_notification_sent_at 
IS 'เวลาที่ส่งการแจ้งเตือนครั้งล่าสุด';

COMMENT ON COLUMN public.store_active_orders.notification_retry_count 
IS 'จำนวนครั้งที่พยายามส่งการแจ้งเตือนซ้ำ';

-- 3. เพิ่ม index สำหรับ pending orders (สำคัญมาก!)
-- Index นี้จะช่วยให้ query หา pending orders ที่ต้องส่ง notification เร็วขึ้นมาก
CREATE INDEX store_active_orders_pending_notification_idx 
ON public.store_active_orders (last_notification_sent_at, created_at)
WHERE status = 'pending';

-- 4. เพิ่ม index สำหรับ orders ที่ยังไม่เคยส่ง notification
CREATE INDEX store_active_orders_never_notified_idx 
ON public.store_active_orders (created_at)
WHERE status = 'pending' AND last_notification_sent_at IS NULL;

-- Query ตัวอย่างสำหรับ Notification Service:
-- SELECT id, order_number, store_id, customer_name
-- FROM store_active_orders
-- WHERE status = 'pending'
--   AND (last_notification_sent_at IS NULL 
--        OR last_notification_sent_at < NOW() - INTERVAL '30 seconds')
-- ORDER BY created_at ASC
-- LIMIT 100;
