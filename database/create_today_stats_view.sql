-- View to get today's order statistics grouped by zone and status
CREATE OR REPLACE VIEW public.order_status_statistics_today_zone AS
 SELECT
    o.zone_id,
    o.status,
    count(o.id) AS order_count,
    string_agg(DISTINCT s.name, ', ' ORDER BY s.name) AS store_names
   FROM public.orders o
     LEFT JOIN public.stores s ON s.id = o.store_id
  WHERE (o.created_at AT TIME ZONE 'Asia/Bangkok')::date = (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Bangkok')::date
  GROUP BY o.zone_id, o.status;
