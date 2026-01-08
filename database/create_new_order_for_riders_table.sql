-- สร้างตาราง new_order_for_riders
-- ตารางนี้จะเก็บข้อมูลออเดอร์ที่พร้อมให้ไรเดอร์รับงาน (เฉพาะข้อมูลสำคัญ)

CREATE TABLE IF NOT EXISTS public.new_order_for_riders (
    order_id uuid NOT NULL,
    store_name text NOT NULL,
    delivery_fee numeric(10,2) DEFAULT 0,
    status text NOT NULL,
    
    -- Constraints
    PRIMARY KEY (order_id)
);

-- สร้าง index เพื่อเพิ่มประสิทธิภาพการค้นหา
CREATE INDEX IF NOT EXISTS idx_new_order_for_riders_store_name ON public.new_order_for_riders(store_name);
CREATE INDEX IF NOT EXISTS idx_new_order_for_riders_delivery_fee ON public.new_order_for_riders(delivery_fee);
CREATE INDEX IF NOT EXISTS idx_new_order_for_riders_status ON public.new_order_for_riders(status);

-- เพิ่ม comment อธิบายตาราง
COMMENT ON TABLE public.new_order_for_riders IS 'ตารางเก็บข้อมูลออเดอร์ที่พร้อมให้ไรเดอร์รับงาน (สถานะ ready - พร้อมส่งเท่านั้น) เก็บเฉพาะข้อมูลสำคัญ';
COMMENT ON COLUMN public.new_order_for_riders.order_id IS 'ID ของออเดอร์ (Primary Key)';
COMMENT ON COLUMN public.new_order_for_riders.store_name IS 'ชื่อร้านค้า';
COMMENT ON COLUMN public.new_order_for_riders.delivery_fee IS 'ค่าจัดส่ง';
COMMENT ON COLUMN public.new_order_for_riders.status IS 'สถานะออเดอร์';

-- ===================================================================
-- TRIGGER FUNCTION: อัปเดตตาราง new_order_for_riders อัตโนมัติ
-- ===================================================================

CREATE OR REPLACE FUNCTION public.sync_new_order_for_riders() 
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_store_name text;
    v_store_active boolean;
BEGIN
    -- ถ้าเป็น INSERT หรือ UPDATE และสถานะเป็น 'ready' และยังไม่มีไรเดอร์รับงาน
    IF (TG_OP = 'INSERT' OR TG_OP = 'UPDATE') AND 
       NEW.status = 'ready' AND 
       NEW.rider_id IS NULL THEN
        
        -- ดึงข้อมูลร้านค้า
        SELECT name, is_active
        INTO v_store_name, v_store_active
        FROM public.stores
        WHERE id = NEW.store_id;
        
        -- ตรวจสอบว่าร้านค้ายังเปิดใช้งานอยู่
        IF v_store_active = true THEN
            -- INSERT หรือ UPDATE ข้อมูลในตาราง new_order_for_riders
            INSERT INTO public.new_order_for_riders (
                order_id,
                store_name,
                delivery_fee,
                status
            ) VALUES (
                NEW.id,
                v_store_name,
                NEW.delivery_fee,
                NEW.status
            )
            ON CONFLICT (order_id) DO UPDATE
            SET 
                store_name = EXCLUDED.store_name,
                delivery_fee = EXCLUDED.delivery_fee,
                status = EXCLUDED.status;
        END IF;
        
        RETURN NEW;
    END IF;
    
    -- ถ้า UPDATE และสถานะไม่ใช่ 'ready' หรือมีไรเดอร์รับงานแล้ว ให้ลบออก
    IF TG_OP = 'UPDATE' AND 
       (NEW.status != 'ready' OR NEW.rider_id IS NOT NULL) THEN
        DELETE FROM public.new_order_for_riders WHERE order_id = NEW.id;
        RETURN NEW;
    END IF;
    
    -- ถ้า DELETE ให้ลบออกจาก new_order_for_riders ด้วย
    IF TG_OP = 'DELETE' THEN
        DELETE FROM public.new_order_for_riders WHERE order_id = OLD.id;
        RETURN OLD;
    END IF;
    
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.sync_new_order_for_riders() IS 'Trigger function เพื่ออัปเดตตาราง new_order_for_riders อัตโนมัติเมื่อมีการเปลี่ยนแปลงในตาราง orders';

-- ===================================================================
-- TRIGGER: เรียกใช้ function sync_new_order_for_riders
-- ===================================================================

DROP TRIGGER IF EXISTS trigger_sync_new_order_for_riders ON public.orders;

CREATE TRIGGER trigger_sync_new_order_for_riders
    AFTER INSERT OR UPDATE OR DELETE ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.sync_new_order_for_riders();

COMMENT ON TRIGGER trigger_sync_new_order_for_riders ON public.orders IS 'Trigger สำหรับ sync ข้อมูลไปยัง new_order_for_riders อัตโนมัติ';
