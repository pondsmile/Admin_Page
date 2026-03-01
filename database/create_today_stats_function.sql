-- Function to get today's order statistics with optional zone filter
CREATE OR REPLACE FUNCTION get_today_order_stats_v2(filter_zone_id uuid DEFAULT null)
RETURNS TABLE (
    status text,
    order_count bigint,
    store_names text
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        o.status,
        count(o.id) as order_count,
        string_agg(DISTINCT s.name, ', ' ORDER BY s.name) as store_names
    FROM public.orders o
    LEFT JOIN public.stores s ON s.id = o.store_id
    WHERE (o.created_at AT TIME ZONE 'Asia/Bangkok')::date = (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Bangkok')::date
    AND (filter_zone_id IS NULL OR o.zone_id = filter_zone_id)
    GROUP BY o.status
    ORDER BY order_count DESC;
END;
$$;
