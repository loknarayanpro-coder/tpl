-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 02_views_and_functions.sql
-- Role helpers, Secure Registration & Tracking RPCs, Statistics Views & NRR
-- ============================================================================

-- 1. Role helper functions (SECURITY DEFINER so RLS policies avoid recursion)
CREATE OR REPLACE FUNCTION public.has_role(p_user_id UUID, p_role public.tpl_role)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = p_user_id AND role = p_role
  );
$$;

CREATE OR REPLACE FUNCTION public.is_admin(p_user_id UUID DEFAULT auth.uid())
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = p_user_id AND role IN ('super_admin', 'tournament_admin')
  );
$$;

CREATE OR REPLACE FUNCTION public.is_scorer_or_admin(p_user_id UUID DEFAULT auth.uid())
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = p_user_id AND role IN ('super_admin', 'tournament_admin', 'scorer')
  );
$$;

-- Auto-create profile and default 'player' role on auth signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.user_roles (user_id, role)
  VALUES (NEW.id, 'player')
  ON CONFLICT (user_id, role) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 2. Public Safe Player View (NEVER exposes email, mobile, dob, tracking hash, remarks, or unapproved rows)
CREATE OR REPLACE VIEW public.v_public_players AS
SELECT
  p.id,
  p.player_code,
  p.full_name,
  p.city,
  p.district,
  p.state,
  p.playing_role,
  p.batting_style,
  p.bowling_style,
  p.years_experience,
  p.previous_club,
  p.preferred_position,
  p.district_level,
  p.state_level,
  p.other_tournament,
  p.photo_path,
  p.current_team_id,
  t.name AS team_name,
  t.short_code AS team_short_code,
  t.slug AS team_slug,
  t.primary_color AS team_primary_color,
  p.jersey_number,
  p.is_featured,
  p.created_at
FROM public.players p
LEFT JOIN public.teams t ON t.id = p.current_team_id
WHERE p.application_status = 'approved'
  AND p.is_published = TRUE;

GRANT SELECT ON public.v_public_players TO anon, authenticated;

-- 3. Player Batting, Bowling, Fielding Aggregated Statistics Views (from verified matches)
CREATE OR REPLACE VIEW public.v_player_batting_stats AS
SELECT
  p.id AS player_id,
  p.full_name,
  p.player_code,
  p.playing_role,
  p.photo_path,
  p.current_team_id,
  t.name AS team_name,
  t.short_code AS team_short_code,
  COUNT(DISTINCT bs.match_id)::INTEGER AS matches,
  COUNT(bs.id)::INTEGER AS innings,
  COALESCE(SUM(bs.runs), 0)::INTEGER AS total_runs,
  COALESCE(MAX(bs.runs), 0)::INTEGER AS highest_score,
  COALESCE(SUM(bs.balls), 0)::INTEGER AS balls_faced,
  COALESCE(SUM(bs.fours), 0)::INTEGER AS fours,
  COALESCE(SUM(bs.sixes), 0)::INTEGER AS sixes,
  COUNT(*) FILTER (WHERE bs.runs >= 50 AND bs.runs < 100)::INTEGER AS fifties,
  COUNT(*) FILTER (WHERE bs.runs >= 100)::INTEGER AS hundreds,
  COUNT(*) FILTER (WHERE bs.is_not_out = TRUE)::INTEGER AS not_outs,
  CASE
    WHEN (COUNT(bs.id) - COUNT(*) FILTER (WHERE bs.is_not_out = TRUE)) > 0
      THEN ROUND(SUM(bs.runs)::NUMERIC / (COUNT(bs.id) - COUNT(*) FILTER (WHERE bs.is_not_out = TRUE)), 2)
    ELSE ROUND(COALESCE(SUM(bs.runs), 0)::NUMERIC, 2)
  END AS batting_average,
  CASE
    WHEN COALESCE(SUM(bs.balls), 0) > 0
      THEN ROUND((SUM(bs.runs)::NUMERIC * 100.0) / SUM(bs.balls), 2)
    ELSE 0.00
  END AS strike_rate
FROM public.players p
JOIN public.batting_scorecards bs ON bs.player_id = p.id
JOIN public.matches m ON m.id = bs.match_id AND m.is_verified = TRUE AND m.status = 'completed'
LEFT JOIN public.teams t ON t.id = p.current_team_id
WHERE p.application_status = 'approved' AND p.is_published = TRUE
GROUP BY p.id, p.full_name, p.player_code, p.playing_role, p.photo_path, p.current_team_id, t.name, t.short_code;

GRANT SELECT ON public.v_player_batting_stats TO anon, authenticated;

CREATE OR REPLACE VIEW public.v_player_bowling_stats AS
SELECT
  p.id AS player_id,
  p.full_name,
  p.player_code,
  p.playing_role,
  p.photo_path,
  p.current_team_id,
  t.name AS team_name,
  t.short_code AS team_short_code,
  COUNT(DISTINCT bw.match_id)::INTEGER AS matches,
  COUNT(bw.id)::INTEGER AS innings,
  COALESCE(SUM(bw.balls_bowled), 0)::INTEGER AS balls_bowled,
  ROUND((COALESCE(SUM(bw.balls_bowled), 0) / 6) + ((COALESCE(SUM(bw.balls_bowled), 0) % 6) / 10.0), 1) AS overs,
  COALESCE(SUM(bw.maidens), 0)::INTEGER AS maidens,
  COALESCE(SUM(bw.runs_conceded), 0)::INTEGER AS runs_conceded,
  COALESCE(SUM(bw.wickets), 0)::INTEGER AS wickets,
  CASE
    WHEN COALESCE(SUM(bw.balls_bowled), 0) > 0
      THEN ROUND((SUM(bw.runs_conceded)::NUMERIC * 6.0) / SUM(bw.balls_bowled), 2)
    ELSE 0.00
  END AS economy_rate,
  CASE
    WHEN COALESCE(SUM(bw.wickets), 0) > 0
      THEN ROUND(SUM(bw.runs_conceded)::NUMERIC / SUM(bw.wickets), 2)
    ELSE NULL
  END AS bowling_average,
  (
    SELECT bw2.wickets || '/' || bw2.runs_conceded
    FROM public.bowling_scorecards bw2
    JOIN public.matches m2 ON m2.id = bw2.match_id AND m2.is_verified = TRUE AND m2.status = 'completed'
    WHERE bw2.player_id = p.id
    ORDER BY bw2.wickets DESC, bw2.runs_conceded ASC
    LIMIT 1
  ) AS best_figures
FROM public.players p
JOIN public.bowling_scorecards bw ON bw.player_id = p.id
JOIN public.matches m ON m.id = bw.match_id AND m.is_verified = TRUE AND m.status = 'completed'
LEFT JOIN public.teams t ON t.id = p.current_team_id
WHERE p.application_status = 'approved' AND p.is_published = TRUE
GROUP BY p.id, p.full_name, p.player_code, p.playing_role, p.photo_path, p.current_team_id, t.name, t.short_code;

GRANT SELECT ON public.v_player_bowling_stats TO anon, authenticated;

CREATE OR REPLACE VIEW public.v_player_fielding_stats AS
SELECT
  p.id AS player_id,
  p.full_name,
  p.player_code,
  p.playing_role,
  p.photo_path,
  p.current_team_id,
  t.name AS team_name,
  t.short_code AS team_short_code,
  COUNT(DISTINCT fs.match_id)::INTEGER AS matches,
  COALESCE(SUM(fs.catches), 0)::INTEGER AS catches,
  COALESCE(SUM(fs.run_outs), 0)::INTEGER AS run_outs,
  COALESCE(SUM(fs.stumpings), 0)::INTEGER AS stumpings,
  (COALESCE(SUM(fs.catches), 0) + COALESCE(SUM(fs.run_outs), 0) + COALESCE(SUM(fs.stumpings), 0))::INTEGER AS total_dismissals
FROM public.players p
JOIN public.fielding_statistics fs ON fs.player_id = p.id
JOIN public.matches m ON m.id = fs.match_id AND m.is_verified = TRUE AND m.status = 'completed'
LEFT JOIN public.teams t ON t.id = p.current_team_id
WHERE p.application_status = 'approved' AND p.is_published = TRUE
GROUP BY p.id, p.full_name, p.player_code, p.playing_role, p.photo_path, p.current_team_id, t.name, t.short_code;

GRANT SELECT ON public.v_player_fielding_stats TO anon, authenticated;

-- 4. Server-Side Rate Limiting Table (Private, SECURITY DEFINER access only)
CREATE TABLE IF NOT EXISTS public.security_rate_limits (
  bucket_key TEXT PRIMARY KEY,
  attempts INTEGER NOT NULL DEFAULT 1,
  window_start TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.security_rate_limits ENABLE ROW LEVEL SECURITY;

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

CREATE OR REPLACE FUNCTION public.get_client_ip_hash()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT encode(
    digest(
      COALESCE(
        NULLIF(current_setting('request.headers', true)::jsonb->>'cf-connecting-ip', ''),
        NULLIF(split_part(current_setting('request.headers', true)::jsonb->>'x-forwarded-for', ',', 1), ''),
        'unknown'
      ),
      'sha256'
    ),
    'hex'
  );
$$;

-- 5. Secure Registration Submission RPC
-- Generates unpredictable registration_code + 16-char verification_pin (hashed in DB)
-- Enforces registration_open, server-side rate limiting, duplicate email/mobile prevention, and guardian_consent
CREATE SEQUENCE IF NOT EXISTS public.tpl_reg_seq START 1001;

CREATE OR REPLACE FUNCTION public.submit_player_registration(
  p_full_name TEXT,
  p_dob DATE,
  p_gender TEXT,
  p_mobile TEXT,
  p_email TEXT,
  p_city TEXT,
  p_district TEXT,
  p_state TEXT,
  p_playing_role public.playing_role_type,
  p_batting_style TEXT,
  p_bowling_style TEXT,
  p_years_experience NUMERIC,
  p_previous_club TEXT,
  p_preferred_position TEXT,
  p_district_level BOOLEAN,
  p_state_level BOOLEAN,
  p_other_tournament BOOLEAN,
  p_tournament_history JSONB,
  p_photo_path TEXT,
  p_declaration_accepted BOOLEAN,
  p_guardian_consent BOOLEAN
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_settings public.tournament_settings%ROWTYPE;
  v_age INTEGER;
  v_reg_code TEXT;
  v_pin TEXT;
  v_pin_hash TEXT;
  v_player_id UUID;
  v_norm_mobile TEXT;
  v_norm_email TEXT;
  v_ip_hash TEXT;
BEGIN
  v_ip_hash := public.get_client_ip_hash();
  IF NOT public.check_rate_limit('reg:' || v_ip_hash, 5, 900) THEN
    RAISE EXCEPTION 'Too many registration attempts. Please try again in 15 minutes.';
  END IF;

  SELECT * INTO v_settings FROM public.tournament_settings WHERE id = 1;
  IF NOT COALESCE(v_settings.registration_open, FALSE) THEN
    RAISE EXCEPTION 'Player registration is currently closed.';
  END IF;

  IF NOT COALESCE(p_declaration_accepted, FALSE) THEN
    RAISE EXCEPTION 'You must accept the registration declaration.';
  END IF;

  v_age := DATE_PART('year', AGE(CURRENT_DATE, p_dob));
  IF v_age < 10 OR v_age > 65 THEN
    RAISE EXCEPTION 'Invalid date of birth for tournament eligibility.';
  END IF;
  IF v_age < 18 AND NOT COALESCE(p_guardian_consent, FALSE) THEN
    RAISE EXCEPTION 'Guardian consent is mandatory for applicants under 18 years of age.';
  END IF;

  v_norm_email := lower(trim(p_email));
  IF v_norm_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RAISE EXCEPTION 'Please enter a valid email address.';
  END IF;

  v_norm_mobile := regexp_replace(p_mobile, '[^0-9]', '', 'g');
  IF length(v_norm_mobile) < 10 OR length(v_norm_mobile) > 15 THEN
    RAISE EXCEPTION 'Please enter a valid 10-digit mobile number.';
  END IF;

  IF p_photo_path IS NOT NULL AND (p_photo_path NOT LIKE 'registrations/%' OR p_photo_path LIKE '%..%') THEN
    RAISE EXCEPTION 'Invalid photo storage path.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.players
    WHERE application_status <> 'rejected'
      AND (lower(email) = v_norm_email OR regexp_replace(mobile, '[^0-9]', '', 'g') = v_norm_mobile)
  ) THEN
    RAISE EXCEPTION 'An active registration already exists for this email or mobile number.';
  END IF;

  -- Generate unpredictable registration code + 64-bit high-entropy verification PIN
  v_reg_code := 'TPL-' || v_settings.season_year || '-' || lpad(nextval('public.tpl_reg_seq')::TEXT, 4, '0') || '-' || upper(substr(encode(gen_random_bytes(3), 'hex'), 1, 5));
  v_pin := upper(encode(gen_random_bytes(8), 'hex')); -- 16 hex chars (64-bit)
  v_pin_hash := encode(digest(v_pin, 'sha256'), 'hex');

  INSERT INTO public.players (
    user_id, registration_code, tracking_token_hash,
    full_name, dob, gender, mobile, email, city, district, state,
    playing_role, batting_style, bowling_style, years_experience,
    previous_club, preferred_position,
    district_level, state_level, other_tournament, tournament_history,
    photo_path, application_status, declaration_accepted, guardian_consent
  ) VALUES (
    auth.uid(), v_reg_code, v_pin_hash,
    trim(p_full_name), p_dob, p_gender, trim(p_mobile), v_norm_email, trim(p_city), trim(p_district), trim(p_state),
    p_playing_role, p_batting_style, p_bowling_style, COALESCE(p_years_experience, 0),
    NULLIF(trim(COALESCE(p_previous_club, '')), ''), NULLIF(trim(COALESCE(p_preferred_position, '')), ''),
    COALESCE(p_district_level, FALSE), COALESCE(p_state_level, FALSE), COALESCE(p_other_tournament, FALSE), COALESCE(p_tournament_history, '[]'::jsonb),
    p_photo_path, 'pending', TRUE, COALESCE(p_guardian_consent, FALSE)
  )
  RETURNING id INTO v_player_id;

  RETURN jsonb_build_object(
    'player_id', v_player_id,
    'registration_code', v_reg_code,
    'verification_code', v_pin,
    'application_status', 'pending'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.submit_player_registration TO anon, authenticated;

-- 6. Secure Player Application Tracking RPC (Rate-limited against brute-force)
CREATE OR REPLACE FUNCTION public.track_player_application(
  p_registration_code TEXT,
  p_verification_code TEXT,
  p_dob DATE
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_pin_hash TEXT;
  v_row RECORD;
  v_ip_hash TEXT;
BEGIN
  v_ip_hash := public.get_client_ip_hash();
  IF NOT public.check_rate_limit('track:' || v_ip_hash || ':' || upper(trim(COALESCE(p_registration_code, ''))), 8, 900) THEN
    RAISE EXCEPTION 'Too many verification attempts. Please wait 15 minutes before trying again.';
  END IF;

  v_pin_hash := encode(digest(upper(trim(p_verification_code)), 'sha256'), 'hex');

  SELECT
    registration_code,
    full_name,
    playing_role,
    district,
    application_status,
    admin_remarks,
    player_code,
    created_at,
    reviewed_at
  INTO v_row
  FROM public.players
  WHERE upper(trim(registration_code)) = upper(trim(p_registration_code))
    AND tracking_token_hash = v_pin_hash
    AND dob = p_dob
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('found', FALSE);
  END IF;

  RETURN jsonb_build_object(
    'found', TRUE,
    'registration_code', v_row.registration_code,
    'full_name', v_row.full_name,
    'playing_role', v_row.playing_role,
    'district', v_row.district,
    'application_status', v_row.application_status,
    'admin_remarks', v_row.admin_remarks,
    'player_code', v_row.player_code,
    'submitted_at', v_row.created_at,
    'reviewed_at', v_row.reviewed_at
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.track_player_application TO anon, authenticated;

-- 6. Points Table & Net Run Rate Recalculation Function
-- Calculates official standings from VERIFIED league/group matches and innings data only.
-- Per ICC/IPL NRR rules: if a team is bowled out (wickets_lost = 10), balls faced counts as full match overs_limit * 6.
CREATE OR REPLACE FUNCTION public.recalculate_points_table(p_season INTEGER DEFAULT 2026)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_settings public.tournament_settings%ROWTYPE;
BEGIN
  IF current_user NOT IN ('postgres', 'supabase_admin')
    AND (auth.uid() IS NULL OR NOT public.is_scorer_or_admin(auth.uid())) THEN
    RAISE EXCEPTION 'Unauthorized: Only scorers or administrators can recalculate points.';
  END IF;

  SELECT * INTO v_settings FROM public.tournament_settings WHERE id = 1;

  DELETE FROM public.points_table WHERE season = p_season;

  INSERT INTO public.points_table (
    season, team_id, matches_played, won, lost, no_result, points,
    runs_for, balls_faced, runs_against, balls_bowled, net_run_rate, is_qualified
  )
  WITH league_matches AS (
    SELECT *
    FROM public.matches
    WHERE season = p_season
      AND is_verified = TRUE
      AND stage IN ('league', 'group_a', 'group_b')
      AND status IN ('completed', 'no_result')
  ),
  team_match_stats AS (
    SELECT
      t.id AS team_id,
      COUNT(m.id)::INTEGER AS played,
      COUNT(m.id) FILTER (WHERE m.status = 'completed' AND m.winner_team_id = t.id)::INTEGER AS won,
      COUNT(m.id) FILTER (WHERE m.status = 'completed' AND m.winner_team_id IS NOT NULL AND m.winner_team_id <> t.id)::INTEGER AS lost,
      COUNT(m.id) FILTER (WHERE m.status = 'no_result' OR (m.status = 'completed' AND m.winner_team_id IS NULL))::INTEGER AS nr
    FROM public.teams t
    LEFT JOIN league_matches m ON (m.team_a_id = t.id OR m.team_b_id = t.id)
    WHERE t.is_published = TRUE
    GROUP BY t.id
  ),
  team_innings_agg AS (
    SELECT
      t.id AS team_id,
      COALESCE(SUM(CASE WHEN i.batting_team_id = t.id THEN i.total_runs ELSE 0 END), 0)::INTEGER AS runs_for,
      COALESCE(SUM(
        CASE WHEN i.batting_team_id = t.id THEN
          CASE WHEN i.wickets_lost >= 10 THEN (m.overs_limit * 6) ELSE i.balls_bowled END
        ELSE 0 END
      ), 0)::INTEGER AS balls_faced,
      COALESCE(SUM(CASE WHEN i.bowling_team_id = t.id THEN i.total_runs ELSE 0 END), 0)::INTEGER AS runs_against,
      COALESCE(SUM(
        CASE WHEN i.bowling_team_id = t.id THEN
          CASE WHEN i.wickets_lost >= 10 THEN (m.overs_limit * 6) ELSE i.balls_bowled END
        ELSE 0 END
      ), 0)::INTEGER AS balls_bowled
    FROM public.teams t
    LEFT JOIN league_matches m ON (m.team_a_id = t.id OR m.team_b_id = t.id) AND m.status = 'completed'
    LEFT JOIN public.innings i ON i.match_id = m.id AND i.innings_number IN (1, 2)
    WHERE t.is_published = TRUE
    GROUP BY t.id
  ),
  computed AS (
    SELECT
      s.team_id,
      s.played,
      s.won,
      s.lost,
      s.nr,
      (s.won * v_settings.points_win) + (s.lost * v_settings.points_loss) + (s.nr * v_settings.points_no_result) AS pts,
      a.runs_for,
      a.balls_faced,
      a.runs_against,
      a.balls_bowled,
      CASE
        WHEN a.balls_faced > 0 AND a.balls_bowled > 0 THEN
          ROUND(((a.runs_for::NUMERIC * 6.0) / a.balls_faced) - ((a.runs_against::NUMERIC * 6.0) / a.balls_bowled), 3)
        ELSE 0.000
      END AS nrr
    FROM team_match_stats s
    JOIN team_innings_agg a ON a.team_id = s.team_id
  ),
  ranked AS (
    SELECT *,
      ROW_NUMBER() OVER (ORDER BY pts DESC, won DESC, nrr DESC) AS pos
    FROM computed
  )
  SELECT
    p_season,
    team_id,
    played,
    won,
    lost,
    nr,
    pts,
    runs_for,
    balls_faced,
    runs_against,
    balls_bowled,
    nrr,
    (played > 0 AND pos <= v_settings.playoff_spots) AS is_qualified
  FROM ranked;
END;
$$;

REVOKE ALL ON FUNCTION public.recalculate_points_table(INTEGER) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.recalculate_points_table(INTEGER) FROM anon;
GRANT EXECUTE ON FUNCTION public.recalculate_points_table(INTEGER) TO authenticated;

-- 7. Audit Log Helper RPC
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
  IF auth.uid() IS NULL THEN
    RETURN;
  END IF;

  SELECT email INTO v_email FROM public.profiles WHERE id = auth.uid();
  SELECT role::TEXT INTO v_role FROM public.user_roles WHERE user_id = auth.uid()
  ORDER BY CASE role
    WHEN 'super_admin' THEN 1
    WHEN 'tournament_admin' THEN 2
    WHEN 'scorer' THEN 3
    ELSE 4
  END
  LIMIT 1;

  INSERT INTO public.audit_logs (actor_id, actor_email, actor_role, action, entity_table, entity_id, details)
  VALUES (auth.uid(), v_email, v_role, p_action, p_entity_table, p_entity_id, COALESCE(p_details, '{}'::jsonb));
END;
$$;

GRANT EXECUTE ON FUNCTION public.log_audit_event TO authenticated;

-- 8. Sequential Player Code & Reviewer Audit Trigger (prevents random code collisions)
CREATE SEQUENCE IF NOT EXISTS public.tpl_player_seq START 1001;

CREATE OR REPLACE FUNCTION public.assign_player_code_and_reviewer()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  IF NEW.application_status = 'approved' AND (NEW.player_code IS NULL OR trim(NEW.player_code) = '') THEN
    NEW.player_code := 'TPL-' || EXTRACT(YEAR FROM NOW())::INT || '-' || lpad(nextval('public.tpl_player_seq')::TEXT, 4, '0');
  END IF;

  IF TG_OP = 'UPDATE' AND NEW.application_status IS DISTINCT FROM OLD.application_status THEN
    IF auth.uid() IS NOT NULL AND NEW.reviewed_by IS NULL THEN
      NEW.reviewed_by := auth.uid();
    END IF;
    IF NEW.reviewed_at IS NULL THEN
      NEW.reviewed_at := NOW();
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_players_assign_code ON public.players;
CREATE TRIGGER trg_players_assign_code
  BEFORE INSERT OR UPDATE ON public.players
  FOR EACH ROW EXECUTE FUNCTION public.assign_player_code_and_reviewer();

-- 9. Keep players.current_team_id synchronized with auction_results
CREATE OR REPLACE FUNCTION public.sync_player_team_on_auction()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.status = 'sold' AND OLD.team_id IS NOT NULL THEN
      UPDATE public.players
      SET current_team_id = NULL
      WHERE id = OLD.player_id AND current_team_id = OLD.team_id;
    END IF;
    RETURN OLD;
  END IF;

  IF NEW.status = 'sold' AND NEW.team_id IS NOT NULL THEN
    UPDATE public.players
    SET current_team_id = NEW.team_id
    WHERE id = NEW.player_id;
  ELSIF NEW.status IN ('unsold', 'shortlisted') THEN
    UPDATE public.players
    SET current_team_id = NULL
    WHERE id = NEW.player_id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auction_sync_player_team ON public.auction_results;
CREATE TRIGGER trg_auction_sync_player_team
  AFTER INSERT OR UPDATE OR DELETE ON public.auction_results
  FOR EACH ROW EXECUTE FUNCTION public.sync_player_team_on_auction();

-- 10. Atomic Transactional Innings Scorecard Save RPC
CREATE OR REPLACE FUNCTION public.save_innings_scorecard_tx(
  p_match_id UUID,
  p_innings_number SMALLINT,
  p_batting_team_id UUID,
  p_bowling_team_id UUID,
  p_total_runs INTEGER,
  p_wickets_lost SMALLINT,
  p_overs_bowled NUMERIC,
  p_balls_bowled INTEGER,
  p_extras_byes INTEGER DEFAULT 0,
  p_extras_leg_byes INTEGER DEFAULT 0,
  p_extras_wides INTEGER DEFAULT 0,
  p_extras_no_balls INTEGER DEFAULT 0,
  p_extras_penalty INTEGER DEFAULT 0,
  p_fall_of_wickets JSONB DEFAULT '[]'::jsonb,
  p_partnerships JSONB DEFAULT '[]'::jsonb,
  p_is_completed BOOLEAN DEFAULT TRUE,
  p_batting_rows JSONB DEFAULT '[]'::jsonb,
  p_bowling_rows JSONB DEFAULT '[]'::jsonb,
  p_fielding_rows JSONB DEFAULT '[]'::jsonb
)
RETURNS public.innings
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_inn public.innings%ROWTYPE;
BEGIN
  IF current_user NOT IN ('postgres', 'supabase_admin')
    AND (auth.uid() IS NULL OR NOT public.is_scorer_or_admin(auth.uid())) THEN
    RAISE EXCEPTION 'Unauthorized: Only scorers or administrators can save scorecards.';
  END IF;

  INSERT INTO public.innings (
    match_id, innings_number, batting_team_id, bowling_team_id,
    total_runs, wickets_lost, overs_bowled, balls_bowled,
    extras_byes, extras_leg_byes, extras_wides, extras_no_balls, extras_penalty,
    fall_of_wickets, partnerships, is_completed
  ) VALUES (
    p_match_id, p_innings_number, p_batting_team_id, p_bowling_team_id,
    COALESCE(p_total_runs, 0), COALESCE(p_wickets_lost, 0), COALESCE(p_overs_bowled, 0), COALESCE(p_balls_bowled, 0),
    COALESCE(p_extras_byes, 0), COALESCE(p_extras_leg_byes, 0), COALESCE(p_extras_wides, 0), COALESCE(p_extras_no_balls, 0), COALESCE(p_extras_penalty, 0),
    COALESCE(p_fall_of_wickets, '[]'::jsonb), COALESCE(p_partnerships, '[]'::jsonb), COALESCE(p_is_completed, TRUE)
  )
  ON CONFLICT (match_id, innings_number) DO UPDATE SET
    batting_team_id = EXCLUDED.batting_team_id,
    bowling_team_id = EXCLUDED.bowling_team_id,
    total_runs = EXCLUDED.total_runs,
    wickets_lost = EXCLUDED.wickets_lost,
    overs_bowled = EXCLUDED.overs_bowled,
    balls_bowled = EXCLUDED.balls_bowled,
    extras_byes = EXCLUDED.extras_byes,
    extras_leg_byes = EXCLUDED.extras_leg_byes,
    extras_wides = EXCLUDED.extras_wides,
    extras_no_balls = EXCLUDED.extras_no_balls,
    extras_penalty = EXCLUDED.extras_penalty,
    fall_of_wickets = EXCLUDED.fall_of_wickets,
    partnerships = EXCLUDED.partnerships,
    is_completed = EXCLUDED.is_completed
  RETURNING * INTO v_inn;

  DELETE FROM public.batting_scorecards WHERE innings_id = v_inn.id;
  IF jsonb_array_length(COALESCE(p_batting_rows, '[]'::jsonb)) > 0 THEN
    INSERT INTO public.batting_scorecards (
      innings_id, match_id, player_id, batting_position,
      runs, balls, fours, sixes, dismissal_type, dismissal_text, is_not_out
    )
    SELECT
      v_inn.id,
      p_match_id,
      (row_elem->>'player_id')::UUID,
      ord::SMALLINT,
      COALESCE((row_elem->>'runs')::INTEGER, 0),
      COALESCE((row_elem->>'balls')::INTEGER, 0),
      COALESCE((row_elem->>'fours')::INTEGER, 0),
      COALESCE((row_elem->>'sixes')::INTEGER, 0),
      COALESCE(NULLIF(row_elem->>'dismissal_type', ''), 'not_out'),
      COALESCE(NULLIF(row_elem->>'dismissal_text', ''), 'not out'),
      COALESCE(NULLIF(row_elem->>'dismissal_type', ''), 'not_out') = 'not_out'
    FROM jsonb_array_elements(p_batting_rows) WITH ORDINALITY AS t(row_elem, ord)
    WHERE NULLIF(row_elem->>'player_id', '') IS NOT NULL;
  END IF;

  DELETE FROM public.bowling_scorecards WHERE innings_id = v_inn.id;
  IF jsonb_array_length(COALESCE(p_bowling_rows, '[]'::jsonb)) > 0 THEN
    INSERT INTO public.bowling_scorecards (
      innings_id, match_id, player_id, bowling_order,
      overs_decimal, balls_bowled, maidens, runs_conceded, wickets, wides, no_balls
    )
    SELECT
      v_inn.id,
      p_match_id,
      (row_elem->>'player_id')::UUID,
      ord::SMALLINT,
      COALESCE((row_elem->>'overs_decimal')::NUMERIC, 0),
      COALESCE((row_elem->>'balls_bowled')::INTEGER, 0),
      COALESCE((row_elem->>'maidens')::INTEGER, 0),
      COALESCE((row_elem->>'runs_conceded')::INTEGER, 0),
      COALESCE((row_elem->>'wickets')::SMALLINT, 0),
      COALESCE((row_elem->>'wides')::INTEGER, 0),
      COALESCE((row_elem->>'no_balls')::INTEGER, 0)
    FROM jsonb_array_elements(p_bowling_rows) WITH ORDINALITY AS t(row_elem, ord)
    WHERE NULLIF(row_elem->>'player_id', '') IS NOT NULL;
  END IF;

  DELETE FROM public.fielding_statistics WHERE innings_id = v_inn.id;
  IF jsonb_array_length(COALESCE(p_fielding_rows, '[]'::jsonb)) > 0 THEN
    INSERT INTO public.fielding_statistics (
      match_id, innings_id, player_id, catches, run_outs, stumpings
    )
    SELECT
      p_match_id,
      v_inn.id,
      (row_elem->>'player_id')::UUID,
      COALESCE((row_elem->>'catches')::INTEGER, 0),
      COALESCE((row_elem->>'run_outs')::INTEGER, 0),
      COALESCE((row_elem->>'stumpings')::INTEGER, 0)
    FROM jsonb_array_elements(p_fielding_rows) AS row_elem
    WHERE NULLIF(row_elem->>'player_id', '') IS NOT NULL
    ON CONFLICT (match_id, player_id) DO UPDATE SET
      innings_id = EXCLUDED.innings_id,
      catches = EXCLUDED.catches,
      run_outs = EXCLUDED.run_outs,
      stumpings = EXCLUDED.stumpings;
  END IF;

  RETURN v_inn;
END;
$$;

REVOKE ALL ON FUNCTION public.save_innings_scorecard_tx(UUID, SMALLINT, UUID, UUID, INTEGER, SMALLINT, NUMERIC, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, JSONB, JSONB, BOOLEAN, JSONB, JSONB, JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.save_innings_scorecard_tx(UUID, SMALLINT, UUID, UUID, INTEGER, SMALLINT, NUMERIC, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, JSONB, JSONB, BOOLEAN, JSONB, JSONB, JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.save_innings_scorecard_tx(UUID, SMALLINT, UUID, UUID, INTEGER, SMALLINT, NUMERIC, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, INTEGER, JSONB, JSONB, BOOLEAN, JSONB, JSONB, JSONB) TO authenticated;
