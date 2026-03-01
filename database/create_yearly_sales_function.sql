-- Function to get yearly sales statistics with optional zone filter
CREATE OR REPLACE FUNCTION get_yearly_sales_stats_v2(filter_zone_id uuid DEFAULT null)
RETURNS TABLE (
    year numeric,
    store_id uuid,
    store_name text,
    yearly_revenue numeric,
    total_orders bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        EXTRACT(year FROM (o.created_at AT TIME ZONE 'Asia/Bangkok'))::numeric AS year,
        o.store_id,
        s.name AS store_name,
        COALESCE(sum(
            CASE
                WHEN o.status != 'cancelled' THEN o.subtotal
                ELSE 0
            END), 0) AS yearly_revenue,
        count(o.id) AS total_orders
    FROM public.orders o
    LEFT JOIN public.stores s ON s.id = o.store_id
    WHERE o.created_at IS NOT NULL
    AND (filter_zone_id IS NULL OR o.zone_id = filter_zone_id)
    GROUP BY 1, o.store_id, s.name
    ORDER BY yearly_revenue DESC;
END;
$$;
