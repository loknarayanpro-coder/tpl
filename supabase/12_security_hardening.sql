-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 12_security_hardening.sql
-- Idempotent security & performance hardening migration
-- Safe to run in Supabase SQL Editor (zero destructive data changes)
--
-- What this does:
--   1. Restricts public.log_audit_event() to scorers and administrators only
--      so non-admin authenticated accounts cannot spoof admin audit logs.
--   2. Adds automatic expired-window pruning in public.check_rate_limit()
--      so public.security_rate_limits stays compact over time.
--   3. Adds composite performance indexes on matches, points_table, and players.
--
-- Rollback plan (if ever needed):
--   - Re-run lines 579-613 of supabase/02_views_and_functions.sql to restore
--     the previous log_audit_event / check_rate_limit definitions.
--   - DROP INDEX IF EXISTS public.idx_matches_season_verified_stage;
--   - DROP INDEX IF EXISTS public.idx_points_table_season_rank;
--   - DROP INDEX IF EXISTS public.idx_players_created_at;
-- ============================================================================

-- 1. Restrict audit log RPC to authenticated scorers & administrators
CREATE OR REPLACE FUNCTION public.log_audit_event(
  p_action TEXT,
  p_entity_table TEXT,
  p_entity_id TEXT,
  p_details JSONB DEFAULT '{}'::jsonb
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_email TEXT;
  v_role TEXT;
BEGIN
  IF current_user NOT IN ('postgres', 'supabase_admin') THEN
    IF auth.uid() IS NULL OR NOT public.is_scorer_or_admin(auth.uid()) THEN
      RAISE EXCEPTION 'Unauthorized: Only scorers or administrators can write audit logs.';
    END IF;
  END IF;

  IF auth.uid() IS NOT NULL THEN
    SELECT email INTO v_email FROM public.profiles WHERE id = auth.uid();
    SELECT role::TEXT INTO v_role FROM public.user_roles WHERE user_id = auth.uid()
    ORDER BY CASE role
      WHEN 'super_admin' THEN 1
      WHEN 'tournament_admin' THEN 2
      WHEN 'scorer' THEN 3
      ELSE 4
    END
    LIMIT 1;
  END IF;

  INSERT INTO public.audit_logs (actor_id, actor_email, actor_role, action, entity_table, entity_id, details)
  VALUES (
    auth.uid(),
    COALESCE(v_email, current_user),
    COALESCE(v_role, 'system'),
    left(trim(COALESCE(p_action, 'UNKNOWN')), 120),
    left(trim(COALESCE(p_entity_table, 'unknown')), 120),
    left(trim(COALESCE(p_entity_id, '')), 120),
    COALESCE(p_details, '{}'::jsonb)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.log_audit_event(TEXT, TEXT, TEXT, JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.log_audit_event(TEXT, TEXT, TEXT, JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.log_audit_event(TEXT, TEXT, TEXT, JSONB) TO authenticated;

-- 2. Prune expired rate-limit buckets automatically to prevent unbounded growth
CREATE OR REPLACE FUNCTION public.check_rate_limit(
  p_bucket_key TEXT,
  p_max_attempts INTEGER,
  p_window_seconds INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_row public.security_rate_limits%ROWTYPE;
BEGIN
  DELETE FROM public.security_rate_limits
  WHERE window_start < NOW() - INTERVAL '2 hours';

  SELECT * INTO v_row FROM public.security_rate_limits WHERE bucket_key = p_bucket_key FOR UPDATE;
  IF NOT FOUND THEN
    INSERT INTO public.security_rate_limits (bucket_key, attempts, window_start)
    VALUES (p_bucket_key, 1, NOW());
    RETURN TRUE;
  END IF;

  IF v_row.window_start + make_interval(secs => p_window_seconds) < NOW() THEN
    UPDATE public.security_rate_limits
    SET attempts = 1, window_start = NOW()
    WHERE bucket_key = p_bucket_key;
    RETURN TRUE;
  END IF;

  IF v_row.attempts >= p_max_attempts THEN
    RETURN FALSE;
  END IF;

  UPDATE public.security_rate_limits
  SET attempts = attempts + 1
  WHERE bucket_key = p_bucket_key;
  RETURN TRUE;
END;
$$;

-- 3. Performance indexes for leaderboard, match filtering, and admin queues
CREATE INDEX IF NOT EXISTS idx_matches_season_verified_stage
  ON public.matches(season, is_verified, stage, status);

CREATE INDEX IF NOT EXISTS idx_points_table_season_rank
  ON public.points_table(season, points DESC, won DESC, net_run_rate DESC);

CREATE INDEX IF NOT EXISTS idx_players_created_at
  ON public.players(created_at DESC);
