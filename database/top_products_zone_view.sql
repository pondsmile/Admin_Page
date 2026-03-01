-- =====================================================
-- Create view with zone filter for top products report
-- =====================================================
-- This view joins top_products_report with stores table
-- to include zone_id for filtering by zone
-- =====================================================

-- Drop the view if it exists
DROP VIEW IF EXISTS public.top_products_report_with_zone;

-- Create the new view
CREATE VIEW public.top_products_report_with_zone AS
SELECT 
    tpr.sale_date,
    tpr.product_name,
    tpr.product_id,
    tpr.total_orders,
    tpr.total_quantity,
    tpr.total_revenue,
    tpr.average_price,
    tpr.orders_with_discount,
    tpr.discount_usage_percentage,
    tpr.total_discount_amount,
    tpr.most_used_discount_code,
    tpr.most_used_discount_count,
    tpr.store_id,
    tpr.store_name,
    tpr.week_start,
    tpr.month_start,
    tpr.year,
    tpr.total_quantity_sold,
    tpr.avg_quantity_per_order,
    s.zone_id
FROM public.top_products_report tpr
LEFT JOIN public.stores s ON tpr.store_id = s.id;

-- Grant access (ถ้าจำเป็น)
-- GRANT SELECT ON public.top_products_report_with_zone TO authenticated;
-- GRANT SELECT ON public.top_products_report_with_zone TO anon;
