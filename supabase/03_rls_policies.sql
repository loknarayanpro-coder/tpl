-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 03_rls_policies.sql
-- Comprehensive Row Level Security (RLS) & Secure Document Attachment RPC
-- ============================================================================

-- Helper RPC to securely link uploaded registration documents using the registration verification code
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
BEGIN
  v_pin_hash := encode(digest(upper(trim(p_verification_code)), 'sha256'), 'hex');

  IF p_bucket_name NOT IN ('player-photos', 'player-certificates') THEN
    RAISE EXCEPTION 'Invalid document bucket.';
  END IF;

  IF p_file_path NOT LIKE 'registrations/%' OR p_file_path LIKE '%..%' THEN
    RAISE EXCEPTION 'Invalid document path.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.players
    WHERE id = p_player_id
      AND tracking_token_hash = v_pin_hash
  ) AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Unauthorized document attachment.';
  END IF;

  INSERT INTO public.player_documents (
    player_id, doc_type, bucket_name, file_path, file_name, mime_type, file_size
  ) VALUES (
    p_player_id, p_doc_type, p_bucket_name, p_file_path, p_file_name, p_mime_type, p_file_size
  );

  IF p_doc_type = 'profile_photo' THEN
    UPDATE public.players SET photo_path = p_file_path WHERE id = p_player_id;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.attach_player_document TO anon, authenticated;

-- Enable RLS on ALL 20 tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.auction_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.innings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.batting_scorecards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bowling_scorecards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fielding_statistics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.points_table ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sponsors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tournament_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- 1. PROFILES
DROP POLICY IF EXISTS "profiles_select_own_or_admin" ON public.profiles;
CREATE POLICY "profiles_select_own_or_admin" ON public.profiles
  FOR SELECT USING (auth.uid() = id OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles
  FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- 2. USER_ROLES (Only super_admin can mutate; user can read own roles; admins can read all)
DROP POLICY IF EXISTS "user_roles_select" ON public.user_roles;
CREATE POLICY "user_roles_select" ON public.user_roles
  FOR SELECT USING (auth.uid() = user_id OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "user_roles_super_admin_all" ON public.user_roles;
CREATE POLICY "user_roles_super_admin_all" ON public.user_roles
  FOR ALL USING (public.has_role(auth.uid(), 'super_admin'))
  WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- 3. TEAMS
DROP POLICY IF EXISTS "teams_public_read_published" ON public.teams;
CREATE POLICY "teams_public_read_published" ON public.teams
  FOR SELECT USING (is_published = TRUE OR public.is_scorer_or_admin(auth.uid()));

DROP POLICY IF EXISTS "teams_admin_write" ON public.teams;
CREATE POLICY "teams_admin_write" ON public.teams
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 4. PLAYERS (Strict privacy: public MUST use v_public_players view; base table only for admins or own user_id)
DROP POLICY IF EXISTS "players_admin_or_own_read" ON public.players;
CREATE POLICY "players_admin_or_own_read" ON public.players
  FOR SELECT USING (public.is_admin(auth.uid()) OR (auth.uid() IS NOT NULL AND user_id = auth.uid()));

DROP POLICY IF EXISTS "players_admin_write" ON public.players;
CREATE POLICY "players_admin_write" ON public.players
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 5. PLAYER_DOCUMENTS (Private! Admins or owner only)
DROP POLICY IF EXISTS "player_docs_admin_or_own_read" ON public.player_documents;
CREATE POLICY "player_docs_admin_or_own_read" ON public.player_documents
  FOR SELECT USING (
    public.is_admin(auth.uid()) OR EXISTS (
      SELECT 1 FROM public.players p WHERE p.id = player_id AND p.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "player_docs_admin_write" ON public.player_documents;
CREATE POLICY "player_docs_admin_write" ON public.player_documents
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 6. TEAM_PLAYERS
DROP POLICY IF EXISTS "team_players_public_read" ON public.team_players;
CREATE POLICY "team_players_public_read" ON public.team_players
  FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "team_players_admin_write" ON public.team_players;
CREATE POLICY "team_players_admin_write" ON public.team_players
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 7. AUCTION_RESULTS
DROP POLICY IF EXISTS "auction_public_read_published" ON public.auction_results;
CREATE POLICY "auction_public_read_published" ON public.auction_results
  FOR SELECT USING (is_published = TRUE OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "auction_admin_write" ON public.auction_results;
CREATE POLICY "auction_admin_write" ON public.auction_results
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 8. MATCHES
DROP POLICY IF EXISTS "matches_public_read" ON public.matches;
CREATE POLICY "matches_public_read" ON public.matches
  FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "matches_admin_manage" ON public.matches;
CREATE POLICY "matches_admin_manage" ON public.matches
  FOR INSERT WITH CHECK (public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "matches_scorer_or_admin_update" ON public.matches;
CREATE POLICY "matches_scorer_or_admin_update" ON public.matches
  FOR UPDATE USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

DROP POLICY IF EXISTS "matches_admin_delete" ON public.matches;
CREATE POLICY "matches_admin_delete" ON public.matches
  FOR DELETE USING (public.is_admin(auth.uid()));

-- 9-12. INNINGS & SCORECARDS (Public read; Scorer + Admin write)
DROP POLICY IF EXISTS "innings_public_read" ON public.innings;
CREATE POLICY "innings_public_read" ON public.innings FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "innings_scorer_write" ON public.innings;
CREATE POLICY "innings_scorer_write" ON public.innings
  FOR ALL USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

DROP POLICY IF EXISTS "batting_public_read" ON public.batting_scorecards;
CREATE POLICY "batting_public_read" ON public.batting_scorecards FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "batting_scorer_write" ON public.batting_scorecards;
CREATE POLICY "batting_scorer_write" ON public.batting_scorecards
  FOR ALL USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

DROP POLICY IF EXISTS "bowling_public_read" ON public.bowling_scorecards;
CREATE POLICY "bowling_public_read" ON public.bowling_scorecards FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "bowling_scorer_write" ON public.bowling_scorecards;
CREATE POLICY "bowling_scorer_write" ON public.bowling_scorecards
  FOR ALL USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

DROP POLICY IF EXISTS "fielding_public_read" ON public.fielding_statistics;
CREATE POLICY "fielding_public_read" ON public.fielding_statistics FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "fielding_scorer_write" ON public.fielding_statistics;
CREATE POLICY "fielding_scorer_write" ON public.fielding_statistics
  FOR ALL USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

-- 13. POINTS_TABLE
DROP POLICY IF EXISTS "points_public_read" ON public.points_table;
CREATE POLICY "points_public_read" ON public.points_table FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "points_scorer_admin_write" ON public.points_table;
CREATE POLICY "points_scorer_admin_write" ON public.points_table
  FOR ALL USING (public.is_scorer_or_admin(auth.uid()))
  WITH CHECK (public.is_scorer_or_admin(auth.uid()));

-- 14. ANNOUNCEMENTS
DROP POLICY IF EXISTS "announcements_public_read" ON public.announcements;
CREATE POLICY "announcements_public_read" ON public.announcements
  FOR SELECT USING (is_published = TRUE OR public.is_admin(auth.uid()));
DROP POLICY IF EXISTS "announcements_admin_write" ON public.announcements;
CREATE POLICY "announcements_admin_write" ON public.announcements
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 15. NEWS
DROP POLICY IF EXISTS "news_public_read" ON public.news;
CREATE POLICY "news_public_read" ON public.news
  FOR SELECT USING (is_published = TRUE OR public.is_admin(auth.uid()));
DROP POLICY IF EXISTS "news_admin_write" ON public.news;
CREATE POLICY "news_admin_write" ON public.news
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 16. GALLERY
DROP POLICY IF EXISTS "gallery_public_read" ON public.gallery;
CREATE POLICY "gallery_public_read" ON public.gallery
  FOR SELECT USING (is_published = TRUE OR public.is_admin(auth.uid()));
DROP POLICY IF EXISTS "gallery_admin_write" ON public.gallery;
CREATE POLICY "gallery_admin_write" ON public.gallery
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 17. SPONSORS
DROP POLICY IF EXISTS "sponsors_public_read" ON public.sponsors;
CREATE POLICY "sponsors_public_read" ON public.sponsors
  FOR SELECT USING (is_active = TRUE OR public.is_admin(auth.uid()));
DROP POLICY IF EXISTS "sponsors_admin_write" ON public.sponsors;
CREATE POLICY "sponsors_admin_write" ON public.sponsors
  FOR ALL USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

-- 18. CONTACT_MESSAGES (Anyone can submit; ONLY admins can read/update/delete)
DROP POLICY IF EXISTS "contact_public_insert" ON public.contact_messages;
CREATE POLICY "contact_public_insert" ON public.contact_messages
  FOR INSERT WITH CHECK (TRUE);

DROP POLICY IF EXISTS "contact_admin_read_write" ON public.contact_messages;
CREATE POLICY "contact_admin_read_write" ON public.contact_messages
  FOR SELECT USING (public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "contact_admin_update" ON public.contact_messages;
CREATE POLICY "contact_admin_update" ON public.contact_messages
  FOR UPDATE USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));

DROP POLICY IF EXISTS "contact_admin_delete" ON public.contact_messages;
CREATE POLICY "contact_admin_delete" ON public.contact_messages
  FOR DELETE USING (public.is_admin(auth.uid()));

-- 19. TOURNAMENT_SETTINGS (Public read; Super Admin or Tournament Admin update)
DROP POLICY IF EXISTS "settings_public_read" ON public.tournament_settings;
CREATE POLICY "settings_public_read" ON public.tournament_settings FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "settings_super_admin_update" ON public.tournament_settings;
CREATE POLICY "settings_super_admin_update" ON public.tournament_settings
  FOR UPDATE USING (public.has_role(auth.uid(), 'super_admin') OR public.has_role(auth.uid(), 'tournament_admin'))
  WITH CHECK (public.has_role(auth.uid(), 'super_admin') OR public.has_role(auth.uid(), 'tournament_admin'));

-- 20. AUDIT_LOGS (Super Admin / Tournament Admin read; append via RPC/authenticated)
DROP POLICY IF EXISTS "audit_admin_read" ON public.audit_logs;
CREATE POLICY "audit_admin_read" ON public.audit_logs
  FOR SELECT USING (public.is_admin(auth.uid()));

-- 21. Server-side guards: prevent Scorers from altering fixture teams/dates, and rate-limit contact_messages
CREATE OR REPLACE FUNCTION public.enforce_scorer_match_scope()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT public.is_admin(auth.uid()) THEN
    IF NEW.match_number IS DISTINCT FROM OLD.match_number
      OR NEW.season IS DISTINCT FROM OLD.season
      OR NEW.stage IS DISTINCT FROM OLD.stage
      OR NEW.team_a_id IS DISTINCT FROM OLD.team_a_id
      OR NEW.team_b_id IS DISTINCT FROM OLD.team_b_id
      OR NEW.match_date IS DISTINCT FROM OLD.match_date
      OR NEW.match_time IS DISTINCT FROM OLD.match_time
      OR NEW.venue IS DISTINCT FROM OLD.venue
      OR NEW.overs_limit IS DISTINCT FROM OLD.overs_limit THEN
      RAISE EXCEPTION 'Scorers cannot modify fixture schedule, teams, or venue.';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_matches_scorer_scope ON public.matches;
CREATE TRIGGER trg_matches_scorer_scope
  BEFORE UPDATE ON public.matches
  FOR EACH ROW EXECUTE FUNCTION public.enforce_scorer_match_scope();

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
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contact_rate_limit ON public.contact_messages;
CREATE TRIGGER trg_contact_rate_limit
  BEFORE INSERT ON public.contact_messages
  FOR EACH ROW EXECUTE FUNCTION public.rate_limit_contact_message();
