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
