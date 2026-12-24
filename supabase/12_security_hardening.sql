-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 12_security_hardening.sql
-- Idempotent security & performance hardening migration
-- Safe to run in Supabase SQL Editor (zero destructive data changes)
--
-- What this does:
--   1. Restricts public.log_audit_event() to scorers and administrators only
--      so non-admin authenticated accounts cannot spoof admin audit logs.
--   2. Adds automatic expired-window pruning in public.check_rate_limit()
--      and revokes direct RPC EXECUTE on internal rate-limit/trigger helpers.
--   3. Hardens attach_player_document() with rate limiting, MIME allowlist,
--      and a per-applicant document cap (max 6 files).
--   4. Sanitizes & bounds contact_messages length server-side on INSERT.
--   5. Adds composite performance indexes on matches, points_table, and players.
--
-- Rollback plan (if ever needed):
--   - Re-run supabase/02_views_and_functions.sql and supabase/03_rls_policies.sql
--     to restore original function definitions & grants.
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

-- 4. Revoke direct PostgREST RPC access from internal helpers & trigger functions
REVOKE ALL ON FUNCTION public.check_rate_limit(TEXT, INTEGER, INTEGER) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_client_ip_hash() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.assign_player_code_and_reviewer() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.sync_player_team_on_auction() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enforce_scorer_match_scope() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.rate_limit_contact_message() FROM PUBLIC, anon, authenticated;

-- 5. Harden attach_player_document with rate limiting, MIME/size validation & document cap
CREATE OR REPLACE FUNCTION public.attach_player_document(
  p_player_id UUID,
  p_verification_code TEXT,
  p_doc_type TEXT,
  p_bucket_name TEXT,
  p_file_path TEXT,
  p_file_name TEXT,
  p_mime_type TEXT,
  p_file_size INTEGER
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_pin_hash TEXT;
  v_doc_count INTEGER;
BEGIN
  IF NOT public.is_admin(auth.uid()) THEN
    IF NOT public.check_rate_limit('attach:' || public.get_client_ip_hash(), 12, 900) THEN
      RAISE EXCEPTION 'Too many document uploads. Please wait 15 minutes.';
    END IF;
  END IF;

  v_pin_hash := encode(digest(upper(trim(COALESCE(p_verification_code, ''))), 'sha256'), 'hex');

  IF p_bucket_name NOT IN ('player-photos', 'player-certificates') THEN
    RAISE EXCEPTION 'Invalid document bucket.';
  END IF;

  IF p_doc_type NOT IN ('profile_photo', 'certificate', 'tournament_photo', 'supporting_doc') THEN
    RAISE EXCEPTION 'Invalid document type.';
  END IF;

  IF p_mime_type NOT IN ('image/jpeg', 'image/png', 'image/webp', 'application/pdf') THEN
    RAISE EXCEPTION 'Unsupported file MIME type.';
  END IF;

  IF p_file_size IS NULL OR p_file_size <= 0 OR p_file_size > 10485760 THEN
    RAISE EXCEPTION 'Invalid document file size.';
  END IF;

  IF p_file_path IS NULL OR p_file_path NOT LIKE 'registrations/%' OR p_file_path LIKE '%..%' OR char_length(p_file_path) > 255 THEN
    RAISE EXCEPTION 'Invalid document path.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.players
    WHERE id = p_player_id
      AND tracking_token_hash = v_pin_hash
  ) AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Unauthorized document attachment.';
  END IF;

  IF NOT public.is_admin(auth.uid()) THEN
    SELECT COUNT(*)::INTEGER INTO v_doc_count
    FROM public.player_documents
    WHERE player_id = p_player_id;
    IF v_doc_count >= 6 THEN
      RAISE EXCEPTION 'Maximum document attachment limit reached for this registration.';
    END IF;
  END IF;

  INSERT INTO public.player_documents (
    player_id, doc_type, bucket_name, file_path, file_name, mime_type, file_size
  ) VALUES (
    p_player_id,
    p_doc_type,
    p_bucket_name,
    p_file_path,
    left(regexp_replace(COALESCE(p_file_name, 'file'), '[\x00-\x1F\x7F]', '', 'g'), 180),
    p_mime_type,
    p_file_size
  );

  IF p_doc_type = 'profile_photo' THEN
    UPDATE public.players SET photo_path = p_file_path WHERE id = p_player_id;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.attach_player_document(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.attach_player_document(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER) TO anon, authenticated;

-- 6. Server-side sanitization + rate limit on contact_messages inserts
CREATE OR REPLACE FUNCTION public.rate_limit_contact_message()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  IF NOT public.check_rate_limit('contact:' || public.get_client_ip_hash(), 5, 900) THEN
    RAISE EXCEPTION 'Too many contact submissions. Please wait 15 minutes.';
  END IF;

  NEW.name := left(trim(regexp_replace(COALESCE(NEW.name, ''), '[\x00-\x1F\x7F]', '', 'g')), 120);
  NEW.email := left(lower(trim(regexp_replace(COALESCE(NEW.email, ''), '[\x00-\x1F\x7F]', '', 'g'))), 180);
  NEW.phone := NULLIF(left(trim(regexp_replace(COALESCE(NEW.phone, ''), '[\x00-\x1F\x7F]', '', 'g')), 30), '');
  NEW.subject := left(trim(regexp_replace(COALESCE(NEW.subject, ''), '[\x00-\x1F\x7F]', '', 'g')), 160);
  NEW.message := left(trim(regexp_replace(COALESCE(NEW.message, ''), '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', '', 'g')), 3000);

  IF NEW.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RAISE EXCEPTION 'Please provide a valid email address.';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.rate_limit_contact_message() FROM PUBLIC, anon, authenticated;
