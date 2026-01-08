-- Server Monitoring Database Functions
-- Run these in Supabase SQL Editor

-- 1. Get Database Overview
CREATE OR REPLACE FUNCTION get_database_overview()
RETURNS JSON AS $$
SELECT json_build_object(
  'database_name', current_database(),
  'database_size_bytes', pg_database_size(current_database()),
  'active_connections', (SELECT count(*) FROM pg_stat_activity WHERE state = 'active' AND datname = current_database()),
  'idle_connections', (SELECT count(*) FROM pg_stat_activity WHERE state = 'idle' AND datname = current_database()),
  'total_connections', (SELECT count(*) FROM pg_stat_activity WHERE datname = current_database()),
  'stats_reset', (SELECT stats_reset FROM pg_stat_database WHERE datname = current_database())
);
$$ LANGUAGE SQL SECURITY DEFINER;

-- 2. Get Active Connections
CREATE OR REPLACE FUNCTION get_active_connections()
RETURNS TABLE (
  pid integer,
  usename text,
  application_name text,
  client_addr text,
  state text,
  query text,
  query_start timestamp with time zone,
  state_change timestamp with time zone,
  duration_seconds numeric
) AS $$
SELECT 
  pid,
  usename,
  application_name,
  client_addr::text,
  state,
  CASE 
    WHEN length(query) > 100 THEN substring(query from 1 for 100) || '...'
    ELSE query
  END as query,
  query_start,
  state_change,
  EXTRACT(EPOCH FROM (now() - query_start))::numeric(10,2) as duration_seconds
FROM pg_stat_activity
WHERE datname = current_database()
  AND pid <> pg_backend_pid()
ORDER BY query_start DESC
LIMIT 50;
$$ LANGUAGE SQL SECURITY DEFINER;

-- 3. Get Table Statistics
CREATE OR REPLACE FUNCTION get_table_statistics()
RETURNS TABLE (
  schema_name text,
  table_name text,
  total_size_bytes bigint,
  table_size_bytes bigint,
  indexes_size_bytes bigint,
  row_count bigint,
  last_vacuum timestamp with time zone,
  last_analyze timestamp with time zone
) AS $$
SELECT 
  t.schemaname::text,
  t.relname::text,
  pg_total_relation_size(quote_ident(t.schemaname)||'.'||quote_ident(t.relname))::bigint as total_size_bytes,
  pg_relation_size(quote_ident(t.schemaname)||'.'||quote_ident(t.relname))::bigint as table_size_bytes,
  (pg_total_relation_size(quote_ident(t.schemaname)||'.'||quote_ident(t.relname)) - pg_relation_size(quote_ident(t.schemaname)||'.'||quote_ident(t.relname)))::bigint as indexes_size_bytes,
  t.n_live_tup::bigint,
  t.last_vacuum,
  t.last_analyze
FROM pg_stat_user_tables t
ORDER BY pg_total_relation_size(quote_ident(t.schemaname)||'.'||quote_ident(t.relname)) DESC
LIMIT 20;
$$ LANGUAGE SQL SECURITY DEFINER;

-- 4. Get Performance Metrics
CREATE OR REPLACE FUNCTION get_performance_metrics()
RETURNS JSON AS $$
SELECT json_build_object(
  'transactions_committed', xact_commit,
  'transactions_rolled_back', xact_rollback,
  'blocks_read', blks_read,
  'blocks_hit', blks_hit,
  'cache_hit_ratio', 
    CASE WHEN (blks_hit + blks_read) > 0 
    THEN round((blks_hit::numeric / (blks_hit + blks_read)) * 100, 2)
    ELSE 0 
    END,
  'tuples_returned', tup_returned,
  'tuples_fetched', tup_fetched,
  'tuples_inserted', tup_inserted,
  'tuples_updated', tup_updated,
  'tuples_deleted', tup_deleted,
  'temp_files', temp_files,
  'temp_bytes', temp_bytes,
  'deadlocks', deadlocks,
  'block_read_time', blk_read_time,
  'block_write_time', blk_write_time
)
FROM pg_stat_database
WHERE datname = current_database();
$$ LANGUAGE SQL SECURITY DEFINER;

-- Grant execute permissions to authenticated users
GRANT EXECUTE ON FUNCTION get_database_overview() TO authenticated;
GRANT EXECUTE ON FUNCTION get_active_connections() TO authenticated;
GRANT EXECUTE ON FUNCTION get_table_statistics() TO authenticated;
GRANT EXECUTE ON FUNCTION get_performance_metrics() TO authenticated;
