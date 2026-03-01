-- =====================================================
-- Sales Reports Views with Zone Filter
-- =====================================================
-- สร้าง views ที่มี zone_id สำหรับกรองข้อมูลตามโซน
-- =====================================================

-- =====================================================
-- 1. Daily Sales Report with Zone
-- =====================================================
DROP VIEW IF EXISTS public.daily_sales_report_with_zone;

CREATE VIEW public.daily_sales_report_with_zone AS
SELECT 
    dsr.*,
    s.zone_id
FROM public.daily_sales_report dsr
LEFT JOIN public.stores s ON dsr.store_id = s.id;

-- =====================================================
-- 2. Weekly Sales Report with Zone
-- =====================================================
DROP VIEW IF EXISTS public.weekly_sales_report_with_zone;

CREATE VIEW public.weekly_sales_report_with_zone AS
SELECT 
    wsr.*,
    s.zone_id
FROM public.weekly_sales_report wsr
LEFT JOIN public.stores s ON wsr.store_id = s.id;

-- =====================================================
-- 3. Monthly Sales Report with Zone
-- =====================================================
DROP VIEW IF EXISTS public.monthly_sales_report_with_zone;

CREATE VIEW public.monthly_sales_report_with_zone AS
SELECT 
    msr.*,
    s.zone_id
FROM public.monthly_sales_report msr
LEFT JOIN public.stores s ON msr.store_id = s.id;

-- =====================================================
-- 4. Yearly Sales Report with Zone
-- =====================================================
DROP VIEW IF EXISTS public.yearly_sales_report_with_zone;

CREATE VIEW public.yearly_sales_report_with_zone AS
SELECT 
    ysr.*,
    s.zone_id
FROM public.yearly_sales_report ysr
LEFT JOIN public.stores s ON ysr.store_id = s.id;

-- =====================================================
-- Grant permissions (uncomment if needed)
-- =====================================================
-- GRANT SELECT ON public.daily_sales_report_with_zone TO authenticated;
-- GRANT SELECT ON public.weekly_sales_report_with_zone TO authenticated;
-- GRANT SELECT ON public.monthly_sales_report_with_zone TO authenticated;
-- GRANT SELECT ON public.yearly_sales_report_with_zone TO authenticated;
