-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 01_schema.sql
-- Normalized PostgreSQL Schema (20 Core Tables + Indexes + Constraints)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Custom Enum Types
DO $$ BEGIN
  CREATE TYPE public.tpl_role AS ENUM ('super_admin', 'tournament_admin', 'scorer', 'player');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE public.playing_role_type AS ENUM ('Batsman', 'Bowler', 'All-rounder', 'Wicketkeeper');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE public.application_status_type AS ENUM ('pending', 'shortlisted', 'approved', 'rejected');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE public.auction_status_type AS ENUM ('shortlisted', 'sold', 'unsold');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE public.match_status_type AS ENUM ('upcoming', 'live', 'completed', 'postponed', 'cancelled', 'no_result');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE public.match_stage_type AS ENUM ('league', 'group_a', 'group_b', 'qualifier_1', 'eliminator', 'qualifier_2', 'semi_final', 'final');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Shared updated_at trigger function
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- 1. PROFILES
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  phone TEXT,
  avatar_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. USER_ROLES
CREATE TABLE IF NOT EXISTS public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.tpl_role NOT NULL DEFAULT 'player',
  assigned_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, role)
);
CREATE INDEX IF NOT EXISTS idx_user_roles_user_id ON public.user_roles(user_id);

-- 3. TEAMS (Created before players/team_players references)
CREATE TABLE IF NOT EXISTS public.teams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  short_code TEXT NOT NULL UNIQUE CHECK (char_length(short_code) BETWEEN 2 AND 5),
  slug TEXT NOT NULL UNIQUE,
  logo_url TEXT,
  banner_url TEXT,
  primary_color TEXT NOT NULL DEFAULT '#12327a',
  secondary_color TEXT NOT NULL DEFAULT '#f59e0b',
  jersey_design JSONB NOT NULL DEFAULT '{"pattern":"stripes","accent":"#f59e0b"}'::jsonb,
  description TEXT,
  owner_name TEXT,
  management_details TEXT,
  head_coach TEXT,
  home_ground TEXT DEFAULT 'Tirupati TPL Cricket Ground',
  captain_player_id UUID,
  vice_captain_player_id UUID,
  is_published BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_teams_slug ON public.teams(slug);

-- 4. PLAYERS (Registrations & Approved Player Profiles)
CREATE TABLE IF NOT EXISTS public.players (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  registration_code TEXT NOT NULL UNIQUE,
  tracking_token_hash TEXT NOT NULL,
  player_code TEXT UNIQUE,
  full_name TEXT NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  dob DATE NOT NULL,
  gender TEXT NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
  mobile TEXT NOT NULL,
  email TEXT NOT NULL,
  city TEXT NOT NULL,
  district TEXT NOT NULL,
  state TEXT NOT NULL DEFAULT 'Andhra Pradesh',
  playing_role public.playing_role_type NOT NULL,
  batting_style TEXT NOT NULL CHECK (batting_style IN ('Right hand', 'Left hand')),
  bowling_style TEXT NOT NULL CHECK (bowling_style IN (
    'Right-arm fast', 'Right-arm medium', 'Right-arm spin',
    'Left-arm fast', 'Left-arm medium', 'Left-arm spin', 'Not applicable'
  )),
  years_experience NUMERIC(4,1) NOT NULL DEFAULT 0 CHECK (years_experience >= 0 AND years_experience <= 50),
  previous_club TEXT,
  preferred_position TEXT,
  district_level BOOLEAN NOT NULL DEFAULT FALSE,
  state_level BOOLEAN NOT NULL DEFAULT FALSE,
  other_tournament BOOLEAN NOT NULL DEFAULT FALSE,
  tournament_history JSONB NOT NULL DEFAULT '[]'::jsonb,
  photo_path TEXT,
  application_status public.application_status_type NOT NULL DEFAULT 'pending',
  admin_remarks TEXT,
  current_team_id UUID REFERENCES public.teams(id) ON DELETE SET NULL,
  jersey_number INTEGER CHECK (jersey_number IS NULL OR (jersey_number BETWEEN 0 AND 999)),
  is_published BOOLEAN NOT NULL DEFAULT FALSE,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  declaration_accepted BOOLEAN NOT NULL DEFAULT FALSE CHECK (declaration_accepted = TRUE),
  guardian_consent BOOLEAN NOT NULL DEFAULT FALSE,
  reviewed_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Duplicate registration protection for active (non-rejected) applications
CREATE UNIQUE INDEX IF NOT EXISTS idx_players_unique_active_email
  ON public.players (lower(email))
  WHERE application_status <> 'rejected';
CREATE UNIQUE INDEX IF NOT EXISTS idx_players_unique_active_mobile
  ON public.players (regexp_replace(mobile, '[^0-9]', '', 'g'))
  WHERE application_status <> 'rejected';
CREATE INDEX IF NOT EXISTS idx_players_status ON public.players(application_status);
CREATE INDEX IF NOT EXISTS idx_players_published ON public.players(is_published, playing_role, district);
CREATE INDEX IF NOT EXISTS idx_players_team ON public.players(current_team_id);

-- Add foreign keys for team captains now that players exists
DO $$ BEGIN
  ALTER TABLE public.teams
    ADD CONSTRAINT fk_teams_captain FOREIGN KEY (captain_player_id) REFERENCES public.players(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE public.teams
    ADD CONSTRAINT fk_teams_vice_captain FOREIGN KEY (vice_captain_player_id) REFERENCES public.players(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 5. PLAYER_DOCUMENTS
CREATE TABLE IF NOT EXISTS public.player_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE CASCADE,
  doc_type TEXT NOT NULL CHECK (doc_type IN ('profile_photo', 'certificate', 'tournament_photo', 'supporting_doc')),
  bucket_name TEXT NOT NULL,
  file_path TEXT NOT NULL,
  file_name TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  file_size INTEGER NOT NULL CHECK (file_size > 0 AND file_size <= 10485760),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_player_docs_player_id ON public.player_documents(player_id);

-- 6. TEAM_PLAYERS (Squad Assignments)
CREATE TABLE IF NOT EXISTS public.team_players (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE CASCADE,
  season INTEGER NOT NULL DEFAULT 2026,
  category public.playing_role_type NOT NULL,
  jersey_number INTEGER CHECK (jersey_number IS NULL OR (jersey_number BETWEEN 0 AND 999)),
  role_in_team TEXT NOT NULL DEFAULT 'squad' CHECK (role_in_team IN ('captain', 'vice_captain', 'squad')),
  acquired_via TEXT NOT NULL DEFAULT 'auction' CHECK (acquired_via IN ('auction', 'retained', 'replacement', 'direct')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (player_id, season)
);
CREATE INDEX IF NOT EXISTS idx_team_players_team ON public.team_players(team_id, season);

-- 7. AUCTION_RESULTS (Results Display Only)
CREATE TABLE IF NOT EXISTS public.auction_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE CASCADE,
  team_id UUID REFERENCES public.teams(id) ON DELETE SET NULL,
  season INTEGER NOT NULL DEFAULT 2026,
  playing_category public.playing_role_type NOT NULL,
  base_price NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (base_price >= 0),
  sold_price NUMERIC(12,2) CHECK (sold_price IS NULL OR sold_price >= 0),
  status public.auction_status_type NOT NULL DEFAULT 'shortlisted',
  auction_order INTEGER,
  is_published BOOLEAN NOT NULL DEFAULT FALSE,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (player_id, season)
);
CREATE INDEX IF NOT EXISTS idx_auction_published ON public.auction_results(is_published, status, team_id);

-- 8. MATCHES
CREATE TABLE IF NOT EXISTS public.matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_number INTEGER NOT NULL,
  season INTEGER NOT NULL DEFAULT 2026,
  stage public.match_stage_type NOT NULL DEFAULT 'league',
  team_a_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  team_b_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  match_date DATE NOT NULL,
  match_time TIME NOT NULL,
  venue TEXT NOT NULL DEFAULT 'Tirupati TPL Stadium',
  status public.match_status_type NOT NULL DEFAULT 'upcoming',
  toss_winner_id UUID REFERENCES public.teams(id) ON DELETE SET NULL,
  toss_decision TEXT CHECK (toss_decision IS NULL OR toss_decision IN ('bat', 'bowl')),
  winner_team_id UUID REFERENCES public.teams(id) ON DELETE SET NULL,
  result_summary TEXT,
  win_margin TEXT,
  player_of_match_id UUID REFERENCES public.players(id) ON DELETE SET NULL,
  overs_limit INTEGER NOT NULL DEFAULT 20 CHECK (overs_limit BETWEEN 5 AND 50),
  is_live_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  is_verified BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (team_a_id <> team_b_id),
  UNIQUE (season, match_number)
);
CREATE INDEX IF NOT EXISTS idx_matches_date_status ON public.matches(match_date, status);

-- 9. INNINGS
CREATE TABLE IF NOT EXISTS public.innings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  innings_number SMALLINT NOT NULL CHECK (innings_number IN (1, 2, 3, 4)),
  batting_team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  bowling_team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  total_runs INTEGER NOT NULL DEFAULT 0 CHECK (total_runs >= 0),
  wickets_lost SMALLINT NOT NULL DEFAULT 0 CHECK (wickets_lost BETWEEN 0 AND 10),
  overs_bowled NUMERIC(4,1) NOT NULL DEFAULT 0.0 CHECK (overs_bowled >= 0),
  balls_bowled INTEGER NOT NULL DEFAULT 0 CHECK (balls_bowled >= 0),
  extras_byes INTEGER NOT NULL DEFAULT 0 CHECK (extras_byes >= 0),
  extras_leg_byes INTEGER NOT NULL DEFAULT 0 CHECK (extras_leg_byes >= 0),
  extras_wides INTEGER NOT NULL DEFAULT 0 CHECK (extras_wides >= 0),
  extras_no_balls INTEGER NOT NULL DEFAULT 0 CHECK (extras_no_balls >= 0),
  extras_penalty INTEGER NOT NULL DEFAULT 0 CHECK (extras_penalty >= 0),
  fall_of_wickets JSONB NOT NULL DEFAULT '[]'::jsonb,
  partnerships JSONB NOT NULL DEFAULT '[]'::jsonb,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (match_id, innings_number)
);
CREATE INDEX IF NOT EXISTS idx_innings_match_id ON public.innings(match_id);

-- 10. BATTING_SCORECARDS
CREATE TABLE IF NOT EXISTS public.batting_scorecards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  innings_id UUID NOT NULL REFERENCES public.innings(id) ON DELETE CASCADE,
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE RESTRICT,
  batting_position SMALLINT NOT NULL CHECK (batting_position BETWEEN 1 AND 11),
  runs INTEGER NOT NULL DEFAULT 0 CHECK (runs >= 0),
  balls INTEGER NOT NULL DEFAULT 0 CHECK (balls >= 0),
  fours INTEGER NOT NULL DEFAULT 0 CHECK (fours >= 0),
  sixes INTEGER NOT NULL DEFAULT 0 CHECK (sixes >= 0),
  dismissal_type TEXT NOT NULL DEFAULT 'not_out' CHECK (
    dismissal_type IN ('not_out', 'bowled', 'caught', 'lbw', 'run_out', 'stumped', 'hit_wicket', 'retired_hurt', 'absent_hurt')
  ),
  dismissal_text TEXT DEFAULT 'not out',
  bowler_id UUID REFERENCES public.players(id) ON DELETE SET NULL,
  fielder_id UUID REFERENCES public.players(id) ON DELETE SET NULL,
  is_not_out BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (innings_id, player_id)
);
CREATE INDEX IF NOT EXISTS idx_batting_player_id ON public.batting_scorecards(player_id);
CREATE INDEX IF NOT EXISTS idx_batting_match_id ON public.batting_scorecards(match_id);

-- 11. BOWLING_SCORECARDS
CREATE TABLE IF NOT EXISTS public.bowling_scorecards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  innings_id UUID NOT NULL REFERENCES public.innings(id) ON DELETE CASCADE,
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE RESTRICT,
  bowling_order SMALLINT NOT NULL DEFAULT 1 CHECK (bowling_order BETWEEN 1 AND 11),
  overs_decimal NUMERIC(4,1) NOT NULL DEFAULT 0.0 CHECK (overs_decimal >= 0),
  balls_bowled INTEGER NOT NULL DEFAULT 0 CHECK (balls_bowled >= 0),
  maidens INTEGER NOT NULL DEFAULT 0 CHECK (maidens >= 0),
  runs_conceded INTEGER NOT NULL DEFAULT 0 CHECK (runs_conceded >= 0),
  wickets SMALLINT NOT NULL DEFAULT 0 CHECK (wickets BETWEEN 0 AND 10),
  wides INTEGER NOT NULL DEFAULT 0 CHECK (wides >= 0),
  no_balls INTEGER NOT NULL DEFAULT 0 CHECK (no_balls >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (innings_id, player_id)
);
CREATE INDEX IF NOT EXISTS idx_bowling_player_id ON public.bowling_scorecards(player_id);
CREATE INDEX IF NOT EXISTS idx_bowling_match_id ON public.bowling_scorecards(match_id);

-- 12. FIELDING_STATISTICS
CREATE TABLE IF NOT EXISTS public.fielding_statistics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  innings_id UUID REFERENCES public.innings(id) ON DELETE CASCADE,
  player_id UUID NOT NULL REFERENCES public.players(id) ON DELETE RESTRICT,
  catches INTEGER NOT NULL DEFAULT 0 CHECK (catches >= 0),
  run_outs INTEGER NOT NULL DEFAULT 0 CHECK (run_outs >= 0),
  stumpings INTEGER NOT NULL DEFAULT 0 CHECK (stumpings >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (match_id, player_id)
);
CREATE INDEX IF NOT EXISTS idx_fielding_player_id ON public.fielding_statistics(player_id);

-- 13. POINTS_TABLE
CREATE TABLE IF NOT EXISTS public.points_table (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  season INTEGER NOT NULL DEFAULT 2026,
  team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  matches_played INTEGER NOT NULL DEFAULT 0,
  won INTEGER NOT NULL DEFAULT 0,
  lost INTEGER NOT NULL DEFAULT 0,
  no_result INTEGER NOT NULL DEFAULT 0,
  points INTEGER NOT NULL DEFAULT 0,
  runs_for INTEGER NOT NULL DEFAULT 0,
  balls_faced INTEGER NOT NULL DEFAULT 0,
  runs_against INTEGER NOT NULL DEFAULT 0,
  balls_bowled INTEGER NOT NULL DEFAULT 0,
  net_run_rate NUMERIC(7,3) NOT NULL DEFAULT 0.000,
  is_qualified BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (season, team_id)
);

-- 14. ANNOUNCEMENTS
CREATE TABLE IF NOT EXISTS public.announcements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'Tournament' CHECK (category IN ('Tournament', 'Registration', 'Auction', 'Match', 'General')),
  priority SMALLINT NOT NULL DEFAULT 1,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  is_published BOOLEAN NOT NULL DEFAULT TRUE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 15. NEWS
CREATE TABLE IF NOT EXISTS public.news (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  excerpt TEXT,
  content TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'Tournament' CHECK (category IN ('Tournament', 'Registration', 'Auction', 'Team', 'Match Report', 'Player Achievement')),
  image_url TEXT,
  author_name TEXT NOT NULL DEFAULT 'TPL Media Desk',
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  is_published BOOLEAN NOT NULL DEFAULT TRUE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_news_published ON public.news(is_published, published_at DESC);

-- 16. GALLERY
CREATE TABLE IF NOT EXISTS public.gallery (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('Tournament', 'Teams', 'Players', 'Auction', 'Matches', 'Awards')),
  media_type TEXT NOT NULL DEFAULT 'image' CHECK (media_type IN ('image', 'video')),
  media_url TEXT NOT NULL,
  thumbnail_url TEXT,
  caption TEXT,
  is_published BOOLEAN NOT NULL DEFAULT TRUE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 17. SPONSORS
CREATE TABLE IF NOT EXISTS public.sponsors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  tier TEXT NOT NULL CHECK (tier IN ('title', 'associate', 'team', 'official_partner')),
  team_id UUID REFERENCES public.teams(id) ON DELETE SET NULL,
  logo_url TEXT,
  description TEXT,
  website_url TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 18. CONTACT_MESSAGES
CREATE TABLE IF NOT EXISTS public.contact_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL CHECK (char_length(trim(name)) >= 2),
  email TEXT NOT NULL,
  phone TEXT,
  subject TEXT NOT NULL,
  message TEXT NOT NULL CHECK (char_length(trim(message)) >= 10),
  status TEXT NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'in_review', 'resolved')),
  admin_notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 19. TOURNAMENT_SETTINGS (Singleton config row id = 1)
CREATE TABLE IF NOT EXISTS public.tournament_settings (
  id INTEGER PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  tournament_name TEXT NOT NULL DEFAULT 'Tirupati Premier League',
  short_name TEXT NOT NULL DEFAULT 'TPL',
  tagline TEXT NOT NULL DEFAULT 'THE BATTLE BEGINS',
  season_year INTEGER NOT NULL DEFAULT 2026,
  start_datetime TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '45 days'),
  venue_name TEXT NOT NULL DEFAULT 'Tirupati TPL Cricket Stadium',
  venue_city TEXT NOT NULL DEFAULT 'Tirupati, Andhra Pradesh',
  team_count INTEGER NOT NULL DEFAULT 10 CHECK (team_count BETWEEN 2 AND 16),
  overs_per_innings INTEGER NOT NULL DEFAULT 20 CHECK (overs_per_innings BETWEEN 5 AND 50),
  points_win INTEGER NOT NULL DEFAULT 2,
  points_loss INTEGER NOT NULL DEFAULT 0,
  points_no_result INTEGER NOT NULL DEFAULT 1,
  playoff_spots INTEGER NOT NULL DEFAULT 4,
  registration_open BOOLEAN NOT NULL DEFAULT TRUE,
  live_scoring_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  maintenance_mode BOOLEAN NOT NULL DEFAULT FALSE,
  maintenance_message TEXT DEFAULT 'The Tirupati Premier League portal is undergoing scheduled maintenance. Please check back shortly.',
  about_content JSONB NOT NULL DEFAULT '{
    "introduction": "The Tirupati Premier League (TPL) is a premier T20 cricket tournament uniting talented cricketers across Tirupati and neighboring districts in a competitive, broadcast-grade franchise format.",
    "vision": "To build a transparent, merit-driven cricket ecosystem that discovers grassroots talent and delivers thrilling T20 cricket to fans.",
    "mission": "Provide professional infrastructure, fair player selection, verified scoring, and structured franchise competition across 10 teams.",
    "objectives": [
      "Promote competitive T20 cricket in Tirupati and across Andhra Pradesh.",
      "Give emerging district and state-level players a structured franchise stage.",
      "Maintain strict integrity in player registration, auction reporting, and match scoring."
    ],
    "history": "Established to elevate regional T20 cricket in Tirupati, TPL brings together 10 city and regional franchises in an annual championship.",
    "format": "10 franchises compete in a league stage followed by Playoffs (Qualifier 1, Eliminator, Qualifier 2) and the Grand Final.",
    "playing_conditions": "Standard 20-overs-per-side T20 rules apply, including fielding restrictions, powerplay overs (1-6), and Super Over tie-breakers where applicable.",
    "rules": "All participants must adhere to the TPL Code of Conduct, age verification norms, and anti-corruption guidelines.",
    "eligibility": "Open to eligible cricketers aged 15 and above (guardian consent required for applicants under 18) with valid identification.",
    "committee": [
      {"role": "League Commissioner", "name": "To Be Announced by TPL Committee"},
      {"role": "Tournament Director", "name": "To Be Announced by TPL Committee"},
      {"role": "Head of Cricket Operations", "name": "To Be Announced by TPL Committee"}
    ],
    "ground_info": "Matches are hosted at designated cricket grounds in Tirupati equipped with turf wickets, practice nets, and spectator stands."
  }'::jsonb,
  official_documents JSONB NOT NULL DEFAULT '[]'::jsonb,
  contact_info JSONB NOT NULL DEFAULT '{
    "email": "contact@tirupatipremierleague.example",
    "phone": "+91 00000 00000 (Official Placeholder)",
    "address": "TPL Secretariat, Tirupati, Andhra Pradesh, India",
    "social": {
      "instagram": "",
      "youtube": "",
      "twitter": "",
      "facebook": ""
    },
    "faqs": [
      {"q": "How do I register for TPL?", "a": "Visit the Register page, complete your personal and cricket profile, upload your photo and certificates, and note your Registration ID and Verification Code."},
      {"q": "How can I check my application status?", "a": "Go to the Registration Status page and enter your Registration ID, Verification Code, and Date of Birth."},
      {"q": "Is the TPL player auction conducted online?", "a": "The TPL website publishes official auction results, base prices, sold prices, and final franchise squads."}
    ]
  }'::jsonb,
  updated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Seed default singleton settings row if absent
INSERT INTO public.tournament_settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING;

-- 20. AUDIT_LOGS
CREATE TABLE IF NOT EXISTS public.audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  actor_email TEXT,
  actor_role TEXT,
  action TEXT NOT NULL,
  entity_table TEXT NOT NULL,
  entity_id TEXT,
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON public.audit_logs(created_at DESC);

-- Attach updated_at triggers
DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'profiles', 'user_roles', 'teams', 'players', 'team_players',
    'auction_results', 'matches', 'innings', 'batting_scorecards',
    'bowling_scorecards', 'fielding_statistics', 'points_table',
    'announcements', 'news', 'sponsors', 'contact_messages', 'tournament_settings'
  ]
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_%I_updated_at ON public.%I;', tbl, tbl);
    EXECUTE format('CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();', tbl, tbl);
  END LOOP;
END $$;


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
  IF auth.uid() IS NOT NULL AND NOT public.is_scorer_or_admin(auth.uid()) THEN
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

GRANT EXECUTE ON FUNCTION public.recalculate_points_table TO authenticated;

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


-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 04_storage.sql
-- Supabase Storage Buckets, Size/Mime Constraints & Access Policies
-- ============================================================================

-- Create buckets
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('player-photos', 'player-photos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('player-certificates', 'player-certificates', FALSE, 10485760, ARRAY['image/jpeg', 'image/png', 'application/pdf']),
  ('team-assets', 'team-assets', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('news-media', 'news-media', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('gallery-media', 'gallery-media', TRUE, 10485760, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('sponsor-logos', 'sponsor-logos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('official-docs', 'official-docs', TRUE, 15728640, ARRAY['application/pdf'])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Public read policies for public asset buckets
DROP POLICY IF EXISTS "public_assets_select" ON storage.objects;
CREATE POLICY "public_assets_select" ON storage.objects
  FOR SELECT USING (
    bucket_id IN ('team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
  );

-- Player photos: public can read ONLY if linked to an approved & published player, OR if admin
DROP POLICY IF EXISTS "player_photos_approved_or_admin_select" ON storage.objects;
CREATE POLICY "player_photos_approved_or_admin_select" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'player-photos' AND (
      public.is_admin(auth.uid())
      OR EXISTS (
        SELECT 1 FROM public.players p
        WHERE p.photo_path = name
          AND p.application_status = 'approved'
          AND p.is_published = TRUE
      )
    )
  );

-- Player certificates: strictly private (Admin only via signed URL)
DROP POLICY IF EXISTS "player_certs_admin_select" ON storage.objects;
CREATE POLICY "player_certs_admin_select" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'player-certificates' AND public.is_admin(auth.uid())
  );

-- Registration uploads: allow public/authenticated upload ONLY into 'registrations/' prefix without path traversal
DROP POLICY IF EXISTS "registration_upload_photos" ON storage.objects;
CREATE POLICY "registration_upload_photos" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id IN ('player-photos', 'player-certificates')
    AND (
      (name LIKE 'registrations/%' AND name NOT LIKE '%..%' AND octet_length(name) < 256)
      OR public.is_admin(auth.uid())
    )
  );

-- Admin write/delete policies across all TPL buckets
DROP POLICY IF EXISTS "admin_manage_storage" ON storage.objects;
CREATE POLICY "admin_manage_storage" ON storage.objects
  FOR ALL USING (
    bucket_id IN ('player-photos', 'player-certificates', 'team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
    AND public.is_admin(auth.uid())
  )
  WITH CHECK (
    bucket_id IN ('player-photos', 'player-certificates', 'team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
    AND public.is_admin(auth.uid())
  );


-- ============================================================================
-- AMIGOS TPL SEASON 1 (TIRUPATI PREMIER LEAGUE) - OFFICIAL SOLD PLAYERS IMPORT
-- 10 Franchises + 200 Sold Players + Auction Results (PDF Pages 1-8)
-- Run this in Supabase SQL Editor after 01..04 scripts.
-- ============================================================================

SET search_path TO public, extensions;

DO $$
DECLARE
  v_team_id UUID;
  v_player_id UUID;
BEGIN
  -- 1. Upsert the 10 Official Amigos TPL Season 1 Franchises
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('AKSHARA EVENTS & CATERERS', 'AEC', 'akshara-events-caterers', '#1d4ed8', '#ffffff', 'Akshara Events & Caterers', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'AKSHARA EVENTS & CATERERS — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('SKS TIRUCHANOOR', 'SKS', 'sks-tiruchanoor', '#0b2463', '#93c5fd', 'SKS Tiruchanoor', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'SKS TIRUCHANOOR — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('RAMU 11s YERPEDU', 'R11', 'ramu-11s-yerpedu', '#1e40af', '#dbeafe', 'Ramu 11s Yerpedu', 'Amigos TPL Season 1', 'Yerpedu Ground', 'RAMU 11s YERPEDU — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('SURYA & ACHYUTH CRICKET ACADEMY', 'SAC', 'surya-achyuth-cricket-academy', '#2563eb', '#ffffff', 'Surya & Achyuth Cricket Academy', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'SURYA & ACHYUTH CRICKET ACADEMY — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('DCC VENKATAGIRI', 'DCC', 'dcc-venkatagiri', '#1644b0', '#bfdbfe', 'DCC Venkatagiri', 'Amigos TPL Season 1', 'Venkatagiri Ground', 'DCC VENKATAGIRI — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('PAI VICEROY TIRUPATI', 'PVT', 'pai-viceroy-tirupati', '#0f3287', '#ffffff', 'Pai Viceroy Tirupati', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'PAI VICEROY TIRUPATI — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('SUNRISERS RENIGUNTA', 'SRR', 'sunrisers-renigunta', '#1e3a8a', '#93c5fd', 'Sunrisers Renigunta', 'Amigos TPL Season 1', 'Renigunta Ground', 'SUNRISERS RENIGUNTA — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('CHEETAS SUPER KINGS', 'CSK', 'cheetas-super-kings', '#1d4ed8', '#dbeafe', 'Cheetas Super Kings', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'CHEETAS SUPER KINGS — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('PUTTUR CHAMPIONS', 'PTC', 'puttur-champions', '#0b2463', '#ffffff', 'Puttur Champions', 'Amigos TPL Season 1', 'Puttur Ground', 'PUTTUR CHAMPIONS — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, owner_name, head_coach, home_ground, description, is_published)
  VALUES ('RK MAKEUP STUDIO & ACADEMY TIRUPATI TIGERS', 'RKT', 'rk-tirupati-tigers', '#1640a3', '#bfdbfe', 'RK Makeup Studio & Academy Tirupati Tigers', 'Amigos TPL Season 1', 'Tirupati TPL Ground', 'RK MAKEUP STUDIO & ACADEMY TIRUPATI TIGERS — Official Amigos TPL Season 1 Franchise.', TRUE)
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, short_code = EXCLUDED.short_code, is_published = TRUE;

  -- 2. Upsert all 200 Official Sold Players, Squad Assignments & Auction Results
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-47', encode(digest('TPL-S1-UID-47', 'sha256'), 'hex'), 'UID-47', 'Udaymass', '2000-01-01', 'Male',
    '9800000047', 'uid-47@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 47, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 47, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2000, 'sold', 1, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-173', encode(digest('TPL-S1-UID-173', 'sha256'), 'hex'), 'UID-173', 'Sks (Sasi)', '2000-01-01', 'Male',
    '9800000173', 'uid-173@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 173, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 173, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 2, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-182', encode(digest('TPL-S1-UID-182', 'sha256'), 'hex'), 'UID-182', 'Raghu Ry', '2000-01-01', 'Male',
    '9800000182', 'uid-182@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 182, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 182, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 3, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-188', encode(digest('TPL-S1-UID-188', 'sha256'), 'hex'), 'UID-188', 'Sathya Reddyvari', '2000-01-01', 'Male',
    '9800000188', 'uid-188@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 188, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 188, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 4, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-200', encode(digest('TPL-S1-UID-200', 'sha256'), 'hex'), 'UID-200', 'Irfan', '2000-01-01', 'Male',
    '9800000200', 'uid-200@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 200, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 200, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 5, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-210', encode(digest('TPL-S1-UID-210', 'sha256'), 'hex'), 'UID-210', 'A Gowtham', '2000-01-01', 'Male',
    '9800000210', 'uid-210@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 210, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 210, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 6, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-213', encode(digest('TPL-S1-UID-213', 'sha256'), 'hex'), 'UID-213', 'Pspk Charan', '2000-01-01', 'Male',
    '9800000213', 'uid-213@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 213, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 213, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 7, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-227', encode(digest('TPL-S1-UID-227', 'sha256'), 'hex'), 'UID-227', 'Thulasiraman', '2000-01-01', 'Male',
    '9800000227', 'uid-227@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 227, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 227, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 8, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-323', encode(digest('TPL-S1-UID-323', 'sha256'), 'hex'), 'UID-323', 'Saikumar', '2000-01-01', 'Male',
    '9800000323', 'uid-323@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 323, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 323, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2000, 'sold', 9, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-34', encode(digest('TPL-S1-UID-34', 'sha256'), 'hex'), 'UID-34', 'Achyuth', '2000-01-01', 'Male',
    '9800000034', 'uid-34@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 34, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 34, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2000, 'sold', 10, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-115', encode(digest('TPL-S1-UID-115', 'sha256'), 'hex'), 'UID-115', 'Madan Simha', '2000-01-01', 'Male',
    '9800000115', 'uid-115@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 115, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 115, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 2000, 'sold', 11, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-155', encode(digest('TPL-S1-UID-155', 'sha256'), 'hex'), 'UID-155', 'P Achyuthananda', '2000-01-01', 'Male',
    '9800000155', 'uid-155@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 155, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 155, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 12, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-202', encode(digest('TPL-S1-UID-202', 'sha256'), 'hex'), 'UID-202', 'P Prudhvi Raj', '2000-01-01', 'Male',
    '9800000202', 'uid-202@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 202, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 202, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 13, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-211', encode(digest('TPL-S1-UID-211', 'sha256'), 'hex'), 'UID-211', 'Kaladhar Gvb', '2000-01-01', 'Male',
    '9800000211', 'uid-211@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 211, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 211, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 14, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-217', encode(digest('TPL-S1-UID-217', 'sha256'), 'hex'), 'UID-217', 'Vinod Vy', '2000-01-01', 'Male',
    '9800000217', 'uid-217@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 217, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 217, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 15, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-269', encode(digest('TPL-S1-UID-269', 'sha256'), 'hex'), 'UID-269', 'Anil Kumar Paidipati', '2000-01-01', 'Male',
    '9800000269', 'uid-269@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 269, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 269, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 16, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-297', encode(digest('TPL-S1-UID-297', 'sha256'), 'hex'), 'UID-297', 'Ganesh', '2000-01-01', 'Male',
    '9800000297', 'uid-297@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 297, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 297, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 17, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-308', encode(digest('TPL-S1-UID-308', 'sha256'), 'hex'), 'UID-308', 'Naveen(Hemanth)', '2000-01-01', 'Male',
    '9800000308', 'uid-308@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 308, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 308, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 18, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-314', encode(digest('TPL-S1-UID-314', 'sha256'), 'hex'), 'UID-314', 'Bhaskar B', '2000-01-01', 'Male',
    '9800000314', 'uid-314@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 314, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 314, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 19, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-50', encode(digest('TPL-S1-UID-50', 'sha256'), 'hex'), 'UID-50', 'Bhakthavathsalam L', '2000-01-01', 'Male',
    '9800000050', 'uid-50@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 50, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 50, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 20, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-15', encode(digest('TPL-S1-UID-15', 'sha256'), 'hex'), 'UID-15', 'Prasanna Kumar Reddy', '2000-01-01', 'Male',
    '9800000015', 'uid-15@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 15, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 15, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 8000, 'sold', 21, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-21', encode(digest('TPL-S1-UID-21', 'sha256'), 'hex'), 'UID-21', 'Yuva Official', '2000-01-01', 'Male',
    '9800000021', 'uid-21@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 21, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 21, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 22, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-12', encode(digest('TPL-S1-UID-12', 'sha256'), 'hex'), 'UID-12', 'Mohith Sai', '2000-01-01', 'Male',
    '9800000012', 'uid-12@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 12, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 12, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 4500, 'sold', 23, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-3', encode(digest('TPL-S1-UID-3', 'sha256'), 'hex'), 'UID-3', 'Venki N', '2000-01-01', 'Male',
    '9800000003', 'uid-3@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 3, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 3, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 5000, 'sold', 24, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-61', encode(digest('TPL-S1-UID-61', 'sha256'), 'hex'), 'UID-61', 'Madhu Peta', '2000-01-01', 'Male',
    '9800000061', 'uid-61@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 61, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 61, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 25, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-7', encode(digest('TPL-S1-UID-7', 'sha256'), 'hex'), 'UID-7', 'Praneeth', '2000-01-01', 'Male',
    '9800000007', 'uid-7@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 7, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 7, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 26, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-55', encode(digest('TPL-S1-UID-55', 'sha256'), 'hex'), 'UID-55', 'Vikram 02', '2000-01-01', 'Male',
    '9800000055', 'uid-55@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 55, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 55, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1500, 'sold', 27, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-41', encode(digest('TPL-S1-UID-41', 'sha256'), 'hex'), 'UID-41', 'Kailash Patel', '2000-01-01', 'Male',
    '9800000041', 'uid-41@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 41, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 41, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 28, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-27', encode(digest('TPL-S1-UID-27', 'sha256'), 'hex'), 'UID-27', 'Revanth Kumar', '2000-01-01', 'Male',
    '9800000027', 'uid-27@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 27, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 27, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 29, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-48', encode(digest('TPL-S1-UID-48', 'sha256'), 'hex'), 'UID-48', 'M Chandra 31', '2000-01-01', 'Male',
    '9800000048', 'uid-48@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 48, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 48, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 30, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-51', encode(digest('TPL-S1-UID-51', 'sha256'), 'hex'), 'UID-51', 'Karanam Nareshbabu', '2000-01-01', 'Male',
    '9800000051', 'uid-51@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 51, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 51, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 3000, 'sold', 31, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-23', encode(digest('TPL-S1-UID-23', 'sha256'), 'hex'), 'UID-23', 'Nishok', '2000-01-01', 'Male',
    '9800000023', 'uid-23@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 23, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 23, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 32, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-14', encode(digest('TPL-S1-UID-14', 'sha256'), 'hex'), 'UID-14', 'Bobby Yadhav', '2000-01-01', 'Male',
    '9800000014', 'uid-14@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 14, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 14, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 4500, 'sold', 33, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-13', encode(digest('TPL-S1-UID-13', 'sha256'), 'hex'), 'UID-13', 'Purusotham', '2000-01-01', 'Male',
    '9800000013', 'uid-13@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 13, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 13, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2500, 'sold', 34, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-6', encode(digest('TPL-S1-UID-6', 'sha256'), 'hex'), 'UID-6', 'Mahithuka 75', '2000-01-01', 'Male',
    '9800000006', 'uid-6@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 6, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 6, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 35, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-8', encode(digest('TPL-S1-UID-8', 'sha256'), 'hex'), 'UID-8', 'Lava Kumar K', '2000-01-01', 'Male',
    '9800000008', 'uid-8@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 8, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 8, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2000, 'sold', 36, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-44', encode(digest('TPL-S1-UID-44', 'sha256'), 'hex'), 'UID-44', 'Dilli', '2000-01-01', 'Male',
    '9800000044', 'uid-44@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 44, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 44, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 37, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-57', encode(digest('TPL-S1-UID-57', 'sha256'), 'hex'), 'UID-57', 'Gowtham Reddy', '2000-01-01', 'Male',
    '9800000057', 'uid-57@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 57, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 57, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 3500, 'sold', 38, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-56', encode(digest('TPL-S1-UID-56', 'sha256'), 'hex'), 'UID-56', 'Loki', '2000-01-01', 'Male',
    '9800000056', 'uid-56@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 56, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 56, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 39, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-45', encode(digest('TPL-S1-UID-45', 'sha256'), 'hex'), 'UID-45', 'Chinna', '2000-01-01', 'Male',
    '9800000045', 'uid-45@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 45, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 45, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 40, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-54', encode(digest('TPL-S1-UID-54', 'sha256'), 'hex'), 'UID-54', 'Sethu Madhava', '2000-01-01', 'Male',
    '9800000054', 'uid-54@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 54, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 54, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2500, 'sold', 41, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-1', encode(digest('TPL-S1-UID-1', 'sha256'), 'hex'), 'UID-1', 'Dinesh Kilari', '2000-01-01', 'Male',
    '9800000001', 'uid-1@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 1, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 1, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 42, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-17', encode(digest('TPL-S1-UID-17', 'sha256'), 'hex'), 'UID-17', 'Pavan Rg', '2000-01-01', 'Male',
    '9800000017', 'uid-17@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 17, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 17, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 43, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-11', encode(digest('TPL-S1-UID-11', 'sha256'), 'hex'), 'UID-11', 'M Naveen Reddy', '2000-01-01', 'Male',
    '9800000011', 'uid-11@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 11, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 11, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 44, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-42', encode(digest('TPL-S1-UID-42', 'sha256'), 'hex'), 'UID-42', 'Poorna Chandra Reddy', '2000-01-01', 'Male',
    '9800000042', 'uid-42@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 42, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 42, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 45, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-64', encode(digest('TPL-S1-UID-64', 'sha256'), 'hex'), 'UID-64', 'Sayed Sadiq', '2000-01-01', 'Male',
    '9800000064', 'uid-64@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 64, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 64, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 9000, 'sold', 46, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-79', encode(digest('TPL-S1-UID-79', 'sha256'), 'hex'), 'UID-79', 'Captian Ramu', '2000-01-01', 'Male',
    '9800000079', 'uid-79@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 79, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 79, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 47, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-65', encode(digest('TPL-S1-UID-65', 'sha256'), 'hex'), 'UID-65', 'Dileep', '2000-01-01', 'Male',
    '9800000065', 'uid-65@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 65, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 65, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 48, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-77', encode(digest('TPL-S1-UID-77', 'sha256'), 'hex'), 'UID-77', 'Ailu', '2000-01-01', 'Male',
    '9800000077', 'uid-77@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 77, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 77, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 7000, 'sold', 49, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-74', encode(digest('TPL-S1-UID-74', 'sha256'), 'hex'), 'UID-74', 'V Devendra Reddy', '2000-01-01', 'Male',
    '9800000074', 'uid-74@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 74, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 74, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 50, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-63', encode(digest('TPL-S1-UID-63', 'sha256'), 'hex'), 'UID-63', 'Charan Kandula', '2000-01-01', 'Male',
    '9800000063', 'uid-63@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 63, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 63, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 3500, 'sold', 51, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-66', encode(digest('TPL-S1-UID-66', 'sha256'), 'hex'), 'UID-66', 'Sai Kishore', '2000-01-01', 'Male',
    '9800000066', 'uid-66@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 66, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 66, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 3000, 'sold', 52, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-67', encode(digest('TPL-S1-UID-67', 'sha256'), 'hex'), 'UID-67', 'Prudhvi', '2000-01-01', 'Male',
    '9800000067', 'uid-67@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 67, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 67, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 53, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-70', encode(digest('TPL-S1-UID-70', 'sha256'), 'hex'), 'UID-70', 'Sekhar M', '2000-01-01', 'Male',
    '9800000070', 'uid-70@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 70, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 70, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 54, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-119', encode(digest('TPL-S1-UID-119', 'sha256'), 'hex'), 'UID-119', 'Sv Reddy', '2000-01-01', 'Male',
    '9800000119', 'uid-119@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 119, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 119, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 7000, 'sold', 55, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-120', encode(digest('TPL-S1-UID-120', 'sha256'), 'hex'), 'UID-120', 'Vinod Vinu', '2000-01-01', 'Male',
    '9800000120', 'uid-120@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 120, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 120, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 11000, 'sold', 56, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-154', encode(digest('TPL-S1-UID-154', 'sha256'), 'hex'), 'UID-154', 'P.Surya Charan', '2000-01-01', 'Male',
    '9800000154', 'uid-154@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 154, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 154, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2500, 'sold', 57, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-133', encode(digest('TPL-S1-UID-133', 'sha256'), 'hex'), 'UID-133', 'M Sampath Kumar', '2000-01-01', 'Male',
    '9800000133', 'uid-133@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 133, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 133, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 7000, 'sold', 58, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-135', encode(digest('TPL-S1-UID-135', 'sha256'), 'hex'), 'UID-135', 'Javeed', '2000-01-01', 'Male',
    '9800000135', 'uid-135@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 135, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 135, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 5000, 'sold', 59, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-128', encode(digest('TPL-S1-UID-128', 'sha256'), 'hex'), 'UID-128', 'K Manoj Sai Varmesh', '2000-01-01', 'Male',
    '9800000128', 'uid-128@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 128, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 128, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 9000, 'sold', 60, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-146', encode(digest('TPL-S1-UID-146', 'sha256'), 'hex'), 'UID-146', 'Dinesh Varma K', '2000-01-01', 'Male',
    '9800000146', 'uid-146@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 146, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 146, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 8000, 'sold', 61, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-122', encode(digest('TPL-S1-UID-122', 'sha256'), 'hex'), 'UID-122', 'Praveen Watson', '2000-01-01', 'Male',
    '9800000122', 'uid-122@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 122, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 122, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 11000, 'sold', 62, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-157', encode(digest('TPL-S1-UID-157', 'sha256'), 'hex'), 'UID-157', 'Gani..Ganesh', '2000-01-01', 'Male',
    '9800000157', 'uid-157@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 157, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 157, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 6000, 'sold', 63, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-138', encode(digest('TPL-S1-UID-138', 'sha256'), 'hex'), 'UID-138', 'Santhosh', '2000-01-01', 'Male',
    '9800000138', 'uid-138@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 138, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 138, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 64, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-137', encode(digest('TPL-S1-UID-137', 'sha256'), 'hex'), 'UID-137', 'K Kalyan', '2000-01-01', 'Male',
    '9800000137', 'uid-137@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 137, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 137, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 6000, 'sold', 65, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-159', encode(digest('TPL-S1-UID-159', 'sha256'), 'hex'), 'UID-159', 'Meenarahul07', '2000-01-01', 'Male',
    '9800000159', 'uid-159@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 159, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 159, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 30000, 'sold', 66, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-124', encode(digest('TPL-S1-UID-124', 'sha256'), 'hex'), 'UID-124', 'Manish Razz', '2000-01-01', 'Male',
    '9800000124', 'uid-124@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 124, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 124, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 5000, 'sold', 67, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-127', encode(digest('TPL-S1-UID-127', 'sha256'), 'hex'), 'UID-127', 'Kartheek', '2000-01-01', 'Male',
    '9800000127', 'uid-127@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 127, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 127, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 17000, 'sold', 68, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-149', encode(digest('TPL-S1-UID-149', 'sha256'), 'hex'), 'UID-149', 'Mohammad', '2000-01-01', 'Male',
    '9800000149', 'uid-149@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 149, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 149, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 11000, 'sold', 69, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-158', encode(digest('TPL-S1-UID-158', 'sha256'), 'hex'), 'UID-158', 'A Surya', '2000-01-01', 'Male',
    '9800000158', 'uid-158@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 158, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 158, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 31000, 'sold', 70, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-147', encode(digest('TPL-S1-UID-147', 'sha256'), 'hex'), 'UID-147', 'Nandi Vardhan', '2000-01-01', 'Male',
    '9800000147', 'uid-147@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 147, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 147, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1500, 'sold', 71, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-150', encode(digest('TPL-S1-UID-150', 'sha256'), 'hex'), 'UID-150', 'As.Pranav', '2000-01-01', 'Male',
    '9800000150', 'uid-150@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 150, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 150, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 8000, 'sold', 72, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-123', encode(digest('TPL-S1-UID-123', 'sha256'), 'hex'), 'UID-123', 'Mn (Charukesh)', '2000-01-01', 'Male',
    '9800000123', 'uid-123@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 123, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 123, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 4500, 'sold', 73, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-143', encode(digest('TPL-S1-UID-143', 'sha256'), 'hex'), 'UID-143', 'Ajithkumar R', '2000-01-01', 'Male',
    '9800000143', 'uid-143@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 143, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 143, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 7000, 'sold', 74, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-140', encode(digest('TPL-S1-UID-140', 'sha256'), 'hex'), 'UID-140', 'A.Mohith', '2000-01-01', 'Male',
    '9800000140', 'uid-140@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 140, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 140, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 75, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-139', encode(digest('TPL-S1-UID-139', 'sha256'), 'hex'), 'UID-139', 'Karthi', '2000-01-01', 'Male',
    '9800000139', 'uid-139@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 139, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 139, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 21000, 'sold', 76, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-129', encode(digest('TPL-S1-UID-129', 'sha256'), 'hex'), 'UID-129', 'Vankayala Dhanush Reddy', '2000-01-01', 'Male',
    '9800000129', 'uid-129@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 129, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 129, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 12000, 'sold', 77, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-148', encode(digest('TPL-S1-UID-148', 'sha256'), 'hex'), 'UID-148', 'Sasank Srivats', '2000-01-01', 'Male',
    '9800000148', 'uid-148@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 148, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 148, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 35000, 'sold', 78, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-151', encode(digest('TPL-S1-UID-151', 'sha256'), 'hex'), 'UID-151', 'Pavan', '2000-01-01', 'Male',
    '9800000151', 'uid-151@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 151, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 151, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3000, 'sold', 79, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-160', encode(digest('TPL-S1-UID-160', 'sha256'), 'hex'), 'UID-160', 'Venkey Virat', '2000-01-01', 'Male',
    '9800000160', 'uid-160@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 160, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 160, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 29000, 'sold', 80, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-134', encode(digest('TPL-S1-UID-134', 'sha256'), 'hex'), 'UID-134', 'Mukesh Meesa', '2000-01-01', 'Male',
    '9800000134', 'uid-134@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 134, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 134, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 6000, 'sold', 81, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-145', encode(digest('TPL-S1-UID-145', 'sha256'), 'hex'), 'UID-145', 'A.Yaswanth', '2000-01-01', 'Male',
    '9800000145', 'uid-145@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 145, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 145, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 6000, 'sold', 82, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-144', encode(digest('TPL-S1-UID-144', 'sha256'), 'hex'), 'UID-144', 'S Mohammed Irfan', '2000-01-01', 'Male',
    '9800000144', 'uid-144@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 144, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 144, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3000, 'sold', 83, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-125', encode(digest('TPL-S1-UID-125', 'sha256'), 'hex'), 'UID-125', 'Madhan', '2000-01-01', 'Male',
    '9800000125', 'uid-125@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 125, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 125, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 6000, 'sold', 84, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-118', encode(digest('TPL-S1-UID-118', 'sha256'), 'hex'), 'UID-118', 'M Jayanth Reddy', '2000-01-01', 'Male',
    '9800000118', 'uid-118@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 118, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 118, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 20000, 'sold', 85, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-121', encode(digest('TPL-S1-UID-121', 'sha256'), 'hex'), 'UID-121', 'Hari Jaswanth Kumar', '2000-01-01', 'Male',
    '9800000121', 'uid-121@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 121, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 121, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 20000, 'sold', 86, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-152', encode(digest('TPL-S1-UID-152', 'sha256'), 'hex'), 'UID-152', 'Kowsthub S', '2000-01-01', 'Male',
    '9800000152', 'uid-152@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 152, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 152, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 2000, 'sold', 87, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-328', encode(digest('TPL-S1-UID-328', 'sha256'), 'hex'), 'UID-328', 'K Deepan Sainath', '2000-01-01', 'Male',
    '9800000328', 'uid-328@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 328, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 328, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 12000, 'sold', 88, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-329', encode(digest('TPL-S1-UID-329', 'sha256'), 'hex'), 'UID-329', 'Kr Monish', '2000-01-01', 'Male',
    '9800000329', 'uid-329@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 329, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 329, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 30000, 'sold', 89, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-108', encode(digest('TPL-S1-UID-108', 'sha256'), 'hex'), 'UID-108', 'Vishnu', '2000-01-01', 'Male',
    '9800000108', 'uid-108@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 108, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 108, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 90, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-91', encode(digest('TPL-S1-UID-91', 'sha256'), 'hex'), 'UID-91', 'D Naveen Kumar', '2000-01-01', 'Male',
    '9800000091', 'uid-91@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 91, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 91, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 9000, 'sold', 91, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-106', encode(digest('TPL-S1-UID-106', 'sha256'), 'hex'), 'UID-106', 'Giri', '2000-01-01', 'Male',
    '9800000106', 'uid-106@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 106, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 106, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 92, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-93', encode(digest('TPL-S1-UID-93', 'sha256'), 'hex'), 'UID-93', 'K Mani', '2000-01-01', 'Male',
    '9800000093', 'uid-93@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 93, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 93, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 93, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-85', encode(digest('TPL-S1-UID-85', 'sha256'), 'hex'), 'UID-85', 'Kumarkohli', '2000-01-01', 'Male',
    '9800000085', 'uid-85@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 85, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 85, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 5000, 'sold', 94, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-110', encode(digest('TPL-S1-UID-110', 'sha256'), 'hex'), 'UID-110', 'Vijay', '2000-01-01', 'Male',
    '9800000110', 'uid-110@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 110, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 110, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 95, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-94', encode(digest('TPL-S1-UID-94', 'sha256'), 'hex'), 'UID-94', 'Dr Veerendra', '2000-01-01', 'Male',
    '9800000094', 'uid-94@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 94, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 94, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 96, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-109', encode(digest('TPL-S1-UID-109', 'sha256'), 'hex'), 'UID-109', 'Singamaneni Sivaji', '2000-01-01', 'Male',
    '9800000109', 'uid-109@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 109, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 109, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 97, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-114', encode(digest('TPL-S1-UID-114', 'sha256'), 'hex'), 'UID-114', 'G.Dasaradha Ramaiah', '2000-01-01', 'Male',
    '9800000114', 'uid-114@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 114, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 114, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 11000, 'sold', 98, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-112', encode(digest('TPL-S1-UID-112', 'sha256'), 'hex'), 'UID-112', 'Sumanth T', '2000-01-01', 'Male',
    '9800000112', 'uid-112@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 112, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 112, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 99, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-84', encode(digest('TPL-S1-UID-84', 'sha256'), 'hex'), 'UID-84', 'Arjun', '2000-01-01', 'Male',
    '9800000084', 'uid-84@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 84, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 84, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 100, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-117', encode(digest('TPL-S1-UID-117', 'sha256'), 'hex'), 'UID-117', 'Lakshman K', '2000-01-01', 'Male',
    '9800000117', 'uid-117@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 117, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 117, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 3000, 'sold', 101, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-97', encode(digest('TPL-S1-UID-97', 'sha256'), 'hex'), 'UID-97', 'Rajesh', '2000-01-01', 'Male',
    '9800000097', 'uid-97@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 97, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 97, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 102, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-107', encode(digest('TPL-S1-UID-107', 'sha256'), 'hex'), 'UID-107', 'Harikumar', '2000-01-01', 'Male',
    '9800000107', 'uid-107@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 107, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 107, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 103, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-92', encode(digest('TPL-S1-UID-92', 'sha256'), 'hex'), 'UID-92', 'V.T. Karthik', '2000-01-01', 'Male',
    '9800000092', 'uid-92@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 92, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 92, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 104, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-194', encode(digest('TPL-S1-UID-194', 'sha256'), 'hex'), 'UID-194', 'Vasanth', '2000-01-01', 'Male',
    '9800000194', 'uid-194@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 194, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 194, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 105, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-300', encode(digest('TPL-S1-UID-300', 'sha256'), 'hex'), 'UID-300', 'Sandeep Sandy', '2000-01-01', 'Male',
    '9800000300', 'uid-300@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 300, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 300, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3000, 'sold', 106, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-203', encode(digest('TPL-S1-UID-203', 'sha256'), 'hex'), 'UID-203', 'Hemanth Sai', '2000-01-01', 'Male',
    '9800000203', 'uid-203@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 203, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 203, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 107, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-179', encode(digest('TPL-S1-UID-179', 'sha256'), 'hex'), 'UID-179', 'Theja', '2000-01-01', 'Male',
    '9800000179', 'uid-179@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 179, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 179, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 108, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-320', encode(digest('TPL-S1-UID-320', 'sha256'), 'hex'), 'UID-320', 'Rishab Rrkj', '2000-01-01', 'Male',
    '9800000320', 'uid-320@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 320, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 320, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 109, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-270', encode(digest('TPL-S1-UID-270', 'sha256'), 'hex'), 'UID-270', 'Rohit Yadav 15', '2000-01-01', 'Male',
    '9800000270', 'uid-270@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 270, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 270, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 110, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-262', encode(digest('TPL-S1-UID-262', 'sha256'), 'hex'), 'UID-262', 'Thej Kumar Mittu', '2000-01-01', 'Male',
    '9800000262', 'uid-262@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 262, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 262, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3500, 'sold', 111, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-225', encode(digest('TPL-S1-UID-225', 'sha256'), 'hex'), 'UID-225', 'Ganesh Raj', '2000-01-01', 'Male',
    '9800000225', 'uid-225@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 225, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 225, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 112, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-224', encode(digest('TPL-S1-UID-224', 'sha256'), 'hex'), 'UID-224', 'Benerjee', '2000-01-01', 'Male',
    '9800000224', 'uid-224@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 224, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 224, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 8000, 'sold', 113, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-223', encode(digest('TPL-S1-UID-223', 'sha256'), 'hex'), 'UID-223', 'Damodhar Reddy', '2000-01-01', 'Male',
    '9800000223', 'uid-223@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 223, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 223, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 114, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-241', encode(digest('TPL-S1-UID-241', 'sha256'), 'hex'), 'UID-241', 'Sai Kumar Raju', '2000-01-01', 'Male',
    '9800000241', 'uid-241@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 241, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 241, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 5000, 'sold', 115, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-248', encode(digest('TPL-S1-UID-248', 'sha256'), 'hex'), 'UID-248', 'Kushal', '2000-01-01', 'Male',
    '9800000248', 'uid-248@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 248, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 248, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 116, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-298', encode(digest('TPL-S1-UID-298', 'sha256'), 'hex'), 'UID-298', 'Ravi Ramu 11s', '2000-01-01', 'Male',
    '9800000298', 'uid-298@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 298, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 298, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 117, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-263', encode(digest('TPL-S1-UID-263', 'sha256'), 'hex'), 'UID-263', 'Nandan', '2000-01-01', 'Male',
    '9800000263', 'uid-263@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 263, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 263, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 118, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-196', encode(digest('TPL-S1-UID-196', 'sha256'), 'hex'), 'UID-196', 'Raj Urs', '2000-01-01', 'Male',
    '9800000196', 'uid-196@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 196, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 196, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 119, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-318', encode(digest('TPL-S1-UID-318', 'sha256'), 'hex'), 'UID-318', 'Cr Harsha', '2000-01-01', 'Male',
    '9800000318', 'uid-318@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 318, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 318, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 120, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-167', encode(digest('TPL-S1-UID-167', 'sha256'), 'hex'), 'UID-167', 'Narendra', '2000-01-01', 'Male',
    '9800000167', 'uid-167@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 167, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 167, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 22000, 'sold', 121, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-301', encode(digest('TPL-S1-UID-301', 'sha256'), 'hex'), 'UID-301', 'Maheswar Reddy', '2000-01-01', 'Male',
    '9800000301', 'uid-301@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 301, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 301, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 6000, 'sold', 122, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-237', encode(digest('TPL-S1-UID-237', 'sha256'), 'hex'), 'UID-237', 'Rajesh Kandukuri', '2000-01-01', 'Male',
    '9800000237', 'uid-237@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 237, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 237, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 123, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-304', encode(digest('TPL-S1-UID-304', 'sha256'), 'hex'), 'UID-304', 'Yadav', '2000-01-01', 'Male',
    '9800000304', 'uid-304@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 304, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 304, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 124, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-251', encode(digest('TPL-S1-UID-251', 'sha256'), 'hex'), 'UID-251', 'Suri', '2000-01-01', 'Male',
    '9800000251', 'uid-251@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 251, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 251, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 125, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-198', encode(digest('TPL-S1-UID-198', 'sha256'), 'hex'), 'UID-198', 'Swarna Pratap M', '2000-01-01', 'Male',
    '9800000198', 'uid-198@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 198, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 198, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 126, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-219', encode(digest('TPL-S1-UID-219', 'sha256'), 'hex'), 'UID-219', 'Venkataratnam', '2000-01-01', 'Male',
    '9800000219', 'uid-219@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 219, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 219, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 127, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-185', encode(digest('TPL-S1-UID-185', 'sha256'), 'hex'), 'UID-185', 'Raja Reddy', '2000-01-01', 'Male',
    '9800000185', 'uid-185@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 185, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 185, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 15000, 'sold', 128, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-250', encode(digest('TPL-S1-UID-250', 'sha256'), 'hex'), 'UID-250', 'Ravi', '2000-01-01', 'Male',
    '9800000250', 'uid-250@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 250, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 250, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 129, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-175', encode(digest('TPL-S1-UID-175', 'sha256'), 'hex'), 'UID-175', 'Bhaskar Reddy Kotte', '2000-01-01', 'Male',
    '9800000175', 'uid-175@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 175, TRUE, TRUE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 175, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 35000, 'sold', 130, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-206', encode(digest('TPL-S1-UID-206', 'sha256'), 'hex'), 'UID-206', 'B Nehal Sai Reddy', '2000-01-01', 'Male',
    '9800000206', 'uid-206@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 206, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 206, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 131, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-258', encode(digest('TPL-S1-UID-258', 'sha256'), 'hex'), 'UID-258', 'Pavan Hardik 33', '2000-01-01', 'Male',
    '9800000258', 'uid-258@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 258, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 258, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1500, 'sold', 132, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-169', encode(digest('TPL-S1-UID-169', 'sha256'), 'hex'), 'UID-169', 'Vuppuluru Kartikeya', '2000-01-01', 'Male',
    '9800000169', 'uid-169@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 169, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 169, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3000, 'sold', 133, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-180', encode(digest('TPL-S1-UID-180', 'sha256'), 'hex'), 'UID-180', 'Chan Amith', '2000-01-01', 'Male',
    '9800000180', 'uid-180@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 180, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 180, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1500, 'sold', 134, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-309', encode(digest('TPL-S1-UID-309', 'sha256'), 'hex'), 'UID-309', 'Kiran Reddy', '2000-01-01', 'Male',
    '9800000309', 'uid-309@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 309, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 309, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 4000, 'sold', 135, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-195', encode(digest('TPL-S1-UID-195', 'sha256'), 'hex'), 'UID-195', 'Whitelock (Naveen)', '2000-01-01', 'Male',
    '9800000195', 'uid-195@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 195, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 195, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 136, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-168', encode(digest('TPL-S1-UID-168', 'sha256'), 'hex'), 'UID-168', 'Omkar Iyan', '2000-01-01', 'Male',
    '9800000168', 'uid-168@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 168, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 168, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 137, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-306', encode(digest('TPL-S1-UID-306', 'sha256'), 'hex'), 'UID-306', 'B.Srikrishna Yadav', '2000-01-01', 'Male',
    '9800000306', 'uid-306@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 306, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 306, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 138, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-299', encode(digest('TPL-S1-UID-299', 'sha256'), 'hex'), 'UID-299', 'Muni (Bushi 17)', '2000-01-01', 'Male',
    '9800000299', 'uid-299@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 299, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 299, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3500, 'sold', 139, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-163', encode(digest('TPL-S1-UID-163', 'sha256'), 'hex'), 'UID-163', 'Danger Muni', '2000-01-01', 'Male',
    '9800000163', 'uid-163@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 163, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 163, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 4000, 'sold', 140, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-324', encode(digest('TPL-S1-UID-324', 'sha256'), 'hex'), 'UID-324', 'Yarraiah', '2000-01-01', 'Male',
    '9800000324', 'uid-324@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 324, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 324, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 4500, 'sold', 141, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-303', encode(digest('TPL-S1-UID-303', 'sha256'), 'hex'), 'UID-303', 'Ashish Ap', '2000-01-01', 'Male',
    '9800000303', 'uid-303@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 303, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 303, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 142, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-307', encode(digest('TPL-S1-UID-307', 'sha256'), 'hex'), 'UID-307', 'Rupesh', '2000-01-01', 'Male',
    '9800000307', 'uid-307@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 307, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 307, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 4500, 'sold', 143, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-207', encode(digest('TPL-S1-UID-207', 'sha256'), 'hex'), 'UID-207', 'Murugan Ko', '2000-01-01', 'Male',
    '9800000207', 'uid-207@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 207, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 207, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 144, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-313', encode(digest('TPL-S1-UID-313', 'sha256'), 'hex'), 'UID-313', 'Bachi B', '2000-01-01', 'Male',
    '9800000313', 'uid-313@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 313, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 313, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 145, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-205', encode(digest('TPL-S1-UID-205', 'sha256'), 'hex'), 'UID-205', 'Nithin Reddy 7', '2000-01-01', 'Male',
    '9800000205', 'uid-205@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 205, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 205, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 146, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-222', encode(digest('TPL-S1-UID-222', 'sha256'), 'hex'), 'UID-222', 'K Venkat', '2000-01-01', 'Male',
    '9800000222', 'uid-222@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 222, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 222, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 8000, 'sold', 147, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-235', encode(digest('TPL-S1-UID-235', 'sha256'), 'hex'), 'UID-235', 'Ramu 11s Prasanna', '2000-01-01', 'Male',
    '9800000235', 'uid-235@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 235, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 235, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 148, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-201', encode(digest('TPL-S1-UID-201', 'sha256'), 'hex'), 'UID-201', 'S Uday Kumar Reddy', '2000-01-01', 'Male',
    '9800000201', 'uid-201@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 201, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 201, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 149, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-186', encode(digest('TPL-S1-UID-186', 'sha256'), 'hex'), 'UID-186', 'Sk Md Jakir', '2000-01-01', 'Male',
    '9800000186', 'uid-186@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 186, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 186, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1500, 'sold', 150, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-166', encode(digest('TPL-S1-UID-166', 'sha256'), 'hex'), 'UID-166', 'Balaji Yadav', '2000-01-01', 'Male',
    '9800000166', 'uid-166@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 166, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 166, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 151, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-321', encode(digest('TPL-S1-UID-321', 'sha256'), 'hex'), 'UID-321', 'Uhamohaan', '2000-01-01', 'Male',
    '9800000321', 'uid-321@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 321, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 321, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 152, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-268', encode(digest('TPL-S1-UID-268', 'sha256'), 'hex'), 'UID-268', 'Noraj Kumar Reddy', '2000-01-01', 'Male',
    '9800000268', 'uid-268@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 268, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 268, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 153, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-197', encode(digest('TPL-S1-UID-197', 'sha256'), 'hex'), 'UID-197', 'Pawan', '2000-01-01', 'Male',
    '9800000197', 'uid-197@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 197, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 197, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 154, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-176', encode(digest('TPL-S1-UID-176', 'sha256'), 'hex'), 'UID-176', 'Sravanmaharaj', '2000-01-01', 'Male',
    '9800000176', 'uid-176@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 176, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 176, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 4000, 'sold', 155, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-319', encode(digest('TPL-S1-UID-319', 'sha256'), 'hex'), 'UID-319', 'Rafee Shaik', '2000-01-01', 'Male',
    '9800000319', 'uid-319@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 319, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 319, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 156, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-171', encode(digest('TPL-S1-UID-171', 'sha256'), 'hex'), 'UID-171', 'Ajay', '2000-01-01', 'Male',
    '9800000171', 'uid-171@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 171, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 171, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 8000, 'sold', 157, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-242', encode(digest('TPL-S1-UID-242', 'sha256'), 'hex'), 'UID-242', 'Bhupathi', '2000-01-01', 'Male',
    '9800000242', 'uid-242@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 242, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 242, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 158, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-193', encode(digest('TPL-S1-UID-193', 'sha256'), 'hex'), 'UID-193', 'Lohith Utupalli', '2000-01-01', 'Male',
    '9800000193', 'uid-193@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 193, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 193, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1500, 'sold', 159, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-264', encode(digest('TPL-S1-UID-264', 'sha256'), 'hex'), 'UID-264', 'Ayyar Manikantan', '2000-01-01', 'Male',
    '9800000264', 'uid-264@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 264, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 264, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 160, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-295', encode(digest('TPL-S1-UID-295', 'sha256'), 'hex'), 'UID-295', 'Vinod', '2000-01-01', 'Male',
    '9800000295', 'uid-295@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 295, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 295, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 2000, 'sold', 161, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-221', encode(digest('TPL-S1-UID-221', 'sha256'), 'hex'), 'UID-221', 'Manoj Reddy (Meda)', '2000-01-01', 'Male',
    '9800000221', 'uid-221@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 221, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 221, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 13000, 'sold', 162, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-293', encode(digest('TPL-S1-UID-293', 'sha256'), 'hex'), 'UID-293', 'Ajay Kumar', '2000-01-01', 'Male',
    '9800000293', 'uid-293@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 293, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 293, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 163, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-315', encode(digest('TPL-S1-UID-315', 'sha256'), 'hex'), 'UID-315', 'Ramesh', '2000-01-01', 'Male',
    '9800000315', 'uid-315@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 315, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 315, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 164, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-326', encode(digest('TPL-S1-UID-326', 'sha256'), 'hex'), 'UID-326', 'Bandla Nagaraj', '2000-01-01', 'Male',
    '9800000326', 'uid-326@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 326, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 326, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 165, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-170', encode(digest('TPL-S1-UID-170', 'sha256'), 'hex'), 'UID-170', 'Teja', '2000-01-01', 'Male',
    '9800000170', 'uid-170@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 170, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 170, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 7000, 'sold', 166, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-281', encode(digest('TPL-S1-UID-281', 'sha256'), 'hex'), 'UID-281', 'Gopal', '2000-01-01', 'Male',
    '9800000281', 'uid-281@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 281, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 281, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 167, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-183', encode(digest('TPL-S1-UID-183', 'sha256'), 'hex'), 'UID-183', 'Vijay Reddy', '2000-01-01', 'Male',
    '9800000183', 'uid-183@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 183, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 183, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 168, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-317', encode(digest('TPL-S1-UID-317', 'sha256'), 'hex'), 'UID-317', 'S Seyaan Karthik Reddy', '2000-01-01', 'Male',
    '9800000317', 'uid-317@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 317, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 317, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 1000, 'sold', 169, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'surya-achyuth-cricket-academy';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-311', encode(digest('TPL-S1-UID-311', 'sha256'), 'hex'), 'UID-311', 'M.Harsha Vardhan', '2000-01-01', 'Male',
    '9800000311', 'uid-311@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 311, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 311, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 170, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-181', encode(digest('TPL-S1-UID-181', 'sha256'), 'hex'), 'UID-181', 'Pavan', '2000-01-01', 'Male',
    '9800000181', 'uid-181@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 181, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 181, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 3000, 'sold', 171, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'cheetas-super-kings';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-325', encode(digest('TPL-S1-UID-325', 'sha256'), 'hex'), 'UID-325', 'Thousif', '2000-01-01', 'Male',
    '9800000325', 'uid-325@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 325, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 325, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 1000, 'sold', 172, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-312', encode(digest('TPL-S1-UID-312', 'sha256'), 'hex'), 'UID-312', 'Raja', '2000-01-01', 'Male',
    '9800000312', 'uid-312@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 312, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 312, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 1000, 'sold', 173, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-288', encode(digest('TPL-S1-UID-288', 'sha256'), 'hex'), 'UID-288', 'Gowri Kumar', '2000-01-01', 'Male',
    '9800000288', 'uid-288@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 288, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 288, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1500, 'sold', 174, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-184', encode(digest('TPL-S1-UID-184', 'sha256'), 'hex'), 'UID-184', 'Muneer Shaik', '2000-01-01', 'Male',
    '9800000184', 'uid-184@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 184, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 184, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 175, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-294', encode(digest('TPL-S1-UID-294', 'sha256'), 'hex'), 'UID-294', 'Mohan', '2000-01-01', 'Male',
    '9800000294', 'uid-294@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 294, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 294, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 176, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-272', encode(digest('TPL-S1-UID-272', 'sha256'), 'hex'), 'UID-272', 'M Kushal Kumar', '2000-01-01', 'Male',
    '9800000272', 'uid-272@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 272, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 272, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 177, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sks-tiruchanoor';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-230', encode(digest('TPL-S1-UID-230', 'sha256'), 'hex'), 'UID-230', 'Somu', '2000-01-01', 'Male',
    '9800000230', 'uid-230@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 230, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 230, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 178, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-5', encode(digest('TPL-S1-UID-5', 'sha256'), 'hex'), 'UID-5', 'Deepak 33', '2000-01-01', 'Male',
    '9800000005', 'uid-5@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 5, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 5, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 179, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-291', encode(digest('TPL-S1-UID-291', 'sha256'), 'hex'), 'UID-291', 'Kishore Reddy', '2000-01-01', 'Male',
    '9800000291', 'uid-291@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 291, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 291, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 180, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'puttur-champions';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-26', encode(digest('TPL-S1-UID-26', 'sha256'), 'hex'), 'UID-26', 'Siva Srs', '2000-01-01', 'Male',
    '9800000026', 'uid-26@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 26, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 26, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 181, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-191', encode(digest('TPL-S1-UID-191', 'sha256'), 'hex'), 'UID-191', 'Sourya', '2000-01-01', 'Male',
    '9800000191', 'uid-191@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 191, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 191, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 182, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-68', encode(digest('TPL-S1-UID-68', 'sha256'), 'hex'), 'UID-68', 'C Gowtham Reddy', '2000-01-01', 'Male',
    '9800000068', 'uid-68@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Wicketkeeper', 'approved',
    v_team_id, 68, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Wicketkeeper'::public.playing_role_type, 68, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Wicketkeeper'::public.playing_role_type, 500, 500, 'sold', 183, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-245', encode(digest('TPL-S1-UID-245', 'sha256'), 'hex'), 'UID-245', 'Raj', '2000-01-01', 'Male',
    '9800000245', 'uid-245@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 245, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 245, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 184, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'sunrisers-renigunta';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-16', encode(digest('TPL-S1-UID-16', 'sha256'), 'hex'), 'UID-16', 'Prudhvi Sungulur', '2000-01-01', 'Male',
    '9800000016', 'uid-16@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 16, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 16, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 185, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'rk-tirupati-tigers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-214', encode(digest('TPL-S1-UID-214', 'sha256'), 'hex'), 'UID-214', 'Chandhu B', '2000-01-01', 'Male',
    '9800000214', 'uid-214@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 214, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 214, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 186, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-58', encode(digest('TPL-S1-UID-58', 'sha256'), 'hex'), 'UID-58', 'Yoga 45', '2000-01-01', 'Male',
    '9800000058', 'uid-58@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 58, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 58, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 187, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-59', encode(digest('TPL-S1-UID-59', 'sha256'), 'hex'), 'UID-59', 'Daring Muni', '2000-01-01', 'Male',
    '9800000059', 'uid-59@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 59, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 59, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 188, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'ramu-11s-yerpedu';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-105', encode(digest('TPL-S1-UID-105', 'sha256'), 'hex'), 'UID-105', 'Captian Dharani', '2000-01-01', 'Male',
    '9800000105', 'uid-105@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 105, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 105, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 500, 'sold', 189, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-164', encode(digest('TPL-S1-UID-164', 'sha256'), 'hex'), 'UID-164', 'K Sai Gunadeep', '2000-01-01', 'Male',
    '9800000164', 'uid-164@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 164, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 164, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 190, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'dcc-venkatagiri';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-305', encode(digest('TPL-S1-UID-305', 'sha256'), 'hex'), 'UID-305', 'Siva Chiku', '2000-01-01', 'Male',
    '9800000305', 'uid-305@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 305, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 305, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 191, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-52', encode(digest('TPL-S1-UID-52', 'sha256'), 'hex'), 'UID-52', 'Thota Balaji', '2000-01-01', 'Male',
    '9800000052', 'uid-52@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 52, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 52, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 192, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'akshara-events-caterers';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-49', encode(digest('TPL-S1-UID-49', 'sha256'), 'hex'), 'UID-49', 'Ayyappa Reddy', '2000-01-01', 'Male',
    '9800000049', 'uid-49@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman'::public.playing_role_type, 'Right hand', 'Not applicable',
    4, 'Amigos TPL Season 1', 'Batsman', 'approved',
    v_team_id, 49, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Batsman'::public.playing_role_type, 49, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Batsman'::public.playing_role_type, 500, 500, 'sold', 193, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-209', encode(digest('TPL-S1-UID-209', 'sha256'), 'hex'), 'UID-209', 'Anillucky', '2000-01-01', 'Male',
    '9800000209', 'uid-209@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 209, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 209, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 1000, 'sold', 194, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-192', encode(digest('TPL-S1-UID-192', 'sha256'), 'hex'), 'UID-192', 'Hyperian Mahi', '2000-01-01', 'Male',
    '9800000192', 'uid-192@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 192, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 192, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 195, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-130', encode(digest('TPL-S1-UID-130', 'sha256'), 'hex'), 'UID-130', 'Bharathvs_69', '2000-01-01', 'Male',
    '9800000130', 'uid-130@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 130, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 130, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 196, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-113', encode(digest('TPL-S1-UID-113', 'sha256'), 'hex'), 'UID-113', 'Saradhi 15', '2000-01-01', 'Male',
    '9800000113', 'uid-113@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Bowler'::public.playing_role_type, 'Right hand', 'Right-arm medium',
    4, 'Amigos TPL Season 1', 'Bowler', 'approved',
    v_team_id, 113, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'Bowler'::public.playing_role_type, 113, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'Bowler'::public.playing_role_type, 500, 500, 'sold', 197, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-172', encode(digest('TPL-S1-UID-172', 'sha256'), 'hex'), 'UID-172', 'Jayaprakash (Jp)', '2000-01-01', 'Male',
    '9800000172', 'uid-172@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 172, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 172, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 198, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-228', encode(digest('TPL-S1-UID-228', 'sha256'), 'hex'), 'UID-228', 'T N S Prasad (Bobby)', '2000-01-01', 'Male',
    '9800000228', 'uid-228@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 228, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 228, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 199, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
  SELECT id INTO v_team_id FROM public.teams WHERE slug = 'pai-viceroy-tirupati';
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender,
    mobile, email, city, district, state, playing_role, batting_style, bowling_style,
    years_experience, previous_club, preferred_position, application_status,
    current_team_id, jersey_number, is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES (
    'TPL-S1-UID-273', encode(digest('TPL-S1-UID-273', 'sha256'), 'hex'), 'UID-273', 'Murali Krishna', '2000-01-01', 'Male',
    '9800000273', 'uid-273@amigos-tpl-s1.internal', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder'::public.playing_role_type, 'Right hand', 'Right-arm spin',
    4, 'Amigos TPL Season 1', 'All-rounder', 'approved',
    v_team_id, 273, TRUE, FALSE, TRUE, TRUE
  )
  ON CONFLICT (registration_code) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    playing_role = EXCLUDED.playing_role,
    current_team_id = EXCLUDED.current_team_id,
    jersey_number = EXCLUDED.jersey_number,
    application_status = 'approved',
    is_published = TRUE
  RETURNING id INTO v_player_id;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team, acquired_via)
  VALUES (v_team_id, v_player_id, 2026, 'All-rounder'::public.playing_role_type, 273, 'squad', 'auction')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, category = EXCLUDED.category, jersey_number = EXCLUDED.jersey_number;

  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES (v_player_id, v_team_id, 2026, 'All-rounder'::public.playing_role_type, 500, 500, 'sold', 200, TRUE, 'https://ndsport.in/auction/owner/amigos-tpl-season-1/')
  ON CONFLICT (player_id, season) DO UPDATE SET team_id = EXCLUDED.team_id, sold_price = EXCLUDED.sold_price, status = 'sold', is_published = TRUE, notes = EXCLUDED.notes;
END $$;