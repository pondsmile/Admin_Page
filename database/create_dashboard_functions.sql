-- Function to get dashboard summary with optional zone filter
CREATE OR REPLACE FUNCTION get_dashboard_summary_v2(filter_zone_id uuid DEFAULT null)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    result json;
BEGIN
    SELECT json_build_object(
        'total_orders', count(id),
        'total_revenue', COALESCE(sum(total_amount), 0),
        'completed_orders', count(id) FILTER (WHERE status IN ('delivered', 'completed')),
        'cancelled_orders', count(id) FILTER (WHERE status = 'cancelled'),
        'active_stores', (
            SELECT count(*) 
            FROM public.stores s 
            WHERE (s.is_active = true OR s.is_active IS NULL) 
            AND (s.is_suspended = false OR s.is_suspended IS NULL)
            AND (filter_zone_id IS NULL OR s.zone_id = filter_zone_id)
        )
    ) INTO result
    FROM public.orders o
    WHERE (filter_zone_id IS NULL OR o.zone_id = filter_zone_id);

    RETURN result;
END;
$$;

-- Function to get sales chart data (Daily) with optional zone filter
CREATE OR REPLACE FUNCTION get_daily_sales_stats_v2(filter_zone_id uuid DEFAULT null)
RETURNS TABLE (
    sale_date date,
    daily_revenue numeric,
    order_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        (created_at AT TIME ZONE 'Asia/Bangkok')::date AS sale_date,
        COALESCE(sum(total_amount), 0) AS daily_revenue,
        count(id) AS order_count
    FROM public.orders
    WHERE status != 'cancelled'
    AND (filter_zone_id IS NULL OR zone_id = filter_zone_id)
    GROUP BY 1
    ORDER BY 1 DESC
    LIMIT 30;
END;
$$;

-- Function to get sales chart data (Monthly) with optional zone filter
CREATE OR REPLACE FUNCTION get_monthly_sales_stats_v2(filter_zone_id uuid DEFAULT null)
RETURNS TABLE (
    month_start date,
    monthly_revenue numeric,
    order_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        date_trunc('month', created_at AT TIME ZONE 'Asia/Bangkok')::date AS month_start,
        COALESCE(sum(total_amount), 0) AS monthly_revenue,
        count(id) AS order_count
    FROM public.orders
    WHERE status != 'cancelled'
    AND (filter_zone_id IS NULL OR zone_id = filter_zone_id)
    GROUP BY 1
    ORDER BY 1 DESC
    LIMIT 12;
END;
$$;
