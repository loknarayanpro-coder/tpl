-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 11_production_audit_fixes.sql
-- Idempotent pre-production hardening script (safe to re-run in Supabase SQL Editor)
-- 1. Gates anonymous storage uploads behind tournament_settings.registration_open
-- 2. Adds sequential player_code + reviewer audit trigger (no Math.random collisions)
-- 3. Keeps players.current_team_id synced automatically on auction_results writes
-- 4. Adds atomic transactional save_innings_scorecard_tx RPC
-- ============================================================================

-- 1. Storage upload gate: anonymous registrations only when registration_open = TRUE
DROP POLICY IF EXISTS "registration_upload_photos" ON storage.objects;
CREATE POLICY "registration_upload_photos" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id IN ('player-photos', 'player-certificates')
    AND (
      public.is_admin(auth.uid())
      OR (
        name LIKE 'registrations/%'
        AND name NOT LIKE '%..%'
        AND octet_length(name) < 256
        AND EXISTS (
          SELECT 1 FROM public.tournament_settings ts
          WHERE ts.id = 1 AND ts.registration_open = TRUE
        )
      )
    )
  );

-- 2. Sequential player_code & reviewer audit trigger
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

-- 3. Sync players.current_team_id on auction_results INSERT / UPDATE / DELETE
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

-- 4. Atomic Transactional Innings Scorecard Save RPC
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

-- 5. Lock recalculate_points_table against anonymous callers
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
