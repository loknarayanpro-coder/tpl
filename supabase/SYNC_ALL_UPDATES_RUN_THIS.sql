-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) SEASON 1 — COMPLETE SYNC SCRIPT
-- Safe & Idempotent: Run in Supabase SQL Editor.
-- Updates team logos, 10 sponsors, trophy/schedule gallery, official contacts &
-- links, organisers (Karthik Mathaiah + R Venkata Vallabha), news/standings,
-- AND grants super_admin role to tpl@gmail.com.
-- ============================================================================

-- 1. Update Official Team Logos for all 10 Season 1 Franchises
UPDATE public.teams SET logo_url = '/images/teams/akshara-events-caterers.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'AEC';
UPDATE public.teams SET logo_url = '/images/teams/sks-tiruchanoor.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'SKS';
UPDATE public.teams SET logo_url = '/images/teams/ramu-11s-yerpedu.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'R11';
UPDATE public.teams SET logo_url = '/images/teams/surya-achyuth-cricket-academy.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'SAC';
UPDATE public.teams SET logo_url = '/images/teams/dcc-venkatagiri.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'DCC';
UPDATE public.teams SET logo_url = '/images/teams/pai-viceroy-tirupati.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'PVT';
UPDATE public.teams SET logo_url = '/images/teams/sunrisers-renigunta.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'SRR';
UPDATE public.teams SET logo_url = '/images/teams/cheetas-super-kings.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'CSK';
UPDATE public.teams SET logo_url = '/images/teams/puttur-champions.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'PTC';
UPDATE public.teams SET logo_url = '/images/teams/rk-makeup-studio-tirupati-tigers.jpg', head_coach = 'TPL Season 1' WHERE short_code = 'RKT';

-- 2. Seed all 10 Official Season 1 Sponsors & Partners
DELETE FROM public.sponsors WHERE name IN (
  'Amigos Builders & Developers',
  'Aarunya Builders & Developers',
  'Veritas Sainik School',
  'RJ Sports',
  'Vivaha Bhojanambu',
  'GrabVillas.com',
  'MM Creations Studios',
  'Mana Tirupati Cricket Players',
  'Akshara Events & Caterers',
  'RK Makeup Studio & Academy'
);

INSERT INTO public.sponsors (name, tier, team_id, logo_url, description, website_url, sort_order, is_active) VALUES
('Amigos Builders & Developers', 'title', NULL, '/images/sponsors/amigos-builders.jpg', 'Title Sponsor of Tirupati Premier League — Season 1.', NULL, 1, TRUE),
('Aarunya Builders & Developers', 'associate', NULL, '/images/sponsors/aarunya-builders.jpg', 'Excellence In Every Step — Associate Sponsor of Tirupati Premier League Season 1.', NULL, 2, TRUE),
('Veritas Sainik School', 'associate', NULL, '/images/sponsors/veritas-sainik-school.jpg', 'Mettle over Matter — Associate Sponsor supporting youth cricket in Tirupati.', NULL, 3, TRUE),
('RJ Sports', 'official_partner', NULL, '/images/sponsors/rj-sports.jpg', 'Where Champions Begin — Official Sports & Cricket Equipment Partner.', NULL, 4, TRUE),
('Vivaha Bhojanambu', 'official_partner', NULL, '/images/sponsors/vivaha-bhojanambu.jpg', 'Authentic Telugu Cuisine — Official Hospitality Partner.', NULL, 5, TRUE),
('GrabVillas.com', 'official_partner', NULL, '/images/sponsors/grabvillas.jpg', 'Apartments & Villas in Goa — Official Lifestyle & Travel Partner.', 'https://grabvillas.com', 6, TRUE),
('MM Creations Studios', 'official_partner', NULL, '/images/sponsors/mm-creations.jpg', 'Official Creative & Media Production Partner for Tirupati Premier League Season 1.', NULL, 7, TRUE),
('Mana Tirupati Cricket Players', 'official_partner', NULL, '/images/sponsors/mana-tirupati-cricket.jpg', 'Official Community Cricket Network & District Player Partner.', NULL, 8, TRUE),
('Akshara Events & Caterers', 'team', (SELECT id FROM public.teams WHERE short_code = 'AEC' LIMIT 1), '/images/sponsors/akshara-events.jpg', 'Franchise Partner & Official Events Sponsor — SriKalahasti.', NULL, 9, TRUE),
('RK Makeup Studio & Academy', 'team', (SELECT id FROM public.teams WHERE short_code = 'RKT' LIMIT 1), '/images/sponsors/rk-makeup-studio.jpg', 'Franchise Owner & Partner of Tirupati Tigers.', NULL, 10, TRUE);

-- 3. Seed Official Season 2 Teaser, Winners/Runners, Trophy & Schedule Poster in Gallery
DELETE FROM public.gallery WHERE media_url IN (
  '/images/season2-teaser.jpg',
  '/images/season1-winners-poster.jpg',
  '/images/season1-winners-1.jpg',
  '/images/season1-winners-2.jpg',
  '/images/season1-winners-3.jpg',
  '/images/season1-runners.jpg',
  '/images/tpl-trophy.jpg',
  '/images/tpl-hero-splash.jpg',
  '/images/tpl-schedule-poster.jpg'
);

INSERT INTO public.gallery (title, category, media_type, media_url, caption, is_published, sort_order) VALUES
('Season 1 Champions — SKS BCA Tiruchanoor', 'Awards', 'image', '/images/season1-winners-poster.jpg', 'Congratulations to SKS BCA Tiruchanoor — TPL Season 1 Champions.', TRUE, 1),
('Season 1 Winners — Trophy & ₹1,50,000 Cheque Presentation', 'Awards', 'image', '/images/season1-winners-1.jpg', 'SKS BCA Tiruchanoor receiving the TPL Season 1 Winners Trophy and ₹1,50,000 prize cheque.', TRUE, 3),
('Season 1 Champions Trophy Presentation', 'Awards', 'image', '/images/season1-winners-2.jpg', 'Champions SKS BCA Tiruchanoor lifting the Season 1 trophy on stage with the Organising Committee.', TRUE, 4),
('Season 1 Champions Squad Stage Celebration', 'Awards', 'image', '/images/season1-winners-3.jpg', 'SKS BCA Tiruchanoor squad celebrating their TPL Season 1 championship victory on stage.', TRUE, 5),
('Season 1 Runners-Up — Pai Viceroy Tirupati', 'Awards', 'image', '/images/season1-runners.jpg', 'Pai Viceroy Tirupati receiving the TPL Season 1 Runners-Up ₹75,000 prize cheque.', TRUE, 6),
('Tirupati Premier League — Season 1 Championship Trophy', 'Awards', 'image', '/images/tpl-trophy.jpg', 'The official Tirupati Premier League (TPL) Season 1 Champions Cup unveiled at the ground.', TRUE, 7),
('Tirupati Premier League — Official League Identity', 'Tournament', 'image', '/images/tpl-hero-splash.jpg', 'Official identity crest of Tirupati Premier League (TPL).', TRUE, 8),
('Season 1 Group Draw & Official Match Schedule', 'Matches', 'image', '/images/tpl-schedule-poster.jpg', '10 Franchises in 2 Pools (Group A & Group B), followed by Semifinals and Grand Final.', TRUE, 9);

-- 4. Update Tournament Settings: TPL 2027 (118 Days Countdown), 2 Pools Format, Links & Organisers
UPDATE public.tournament_settings
SET
  tagline = 'Mana District • Mana Team • Mana Match',
  season_year = 2027,
  start_datetime = '2027-04-13T12:30:00+05:30',
  registration_open = FALSE,
  about_content = COALESCE(about_content, '{}'::jsonb) || jsonb_build_object(
    'registration_configured', TRUE,
    'season2_configured', TRUE,
    'caption_configured', TRUE,
    'introduction', 'The Tirupati Premier League (TPL) is a franchise-style local cricket tournament centered around Tirupati and surrounding towns, uniting 10 competitive franchises and 200 players in premier T20 action.',
    'history', 'Established to elevate regional T20 cricket in Tirupati, the Tirupati Premier League unites 10 local franchises, officials, and fans across the district.',
    'format', '10 Franchises competing across 2 Pools (Pool A & Pool B — 5 teams each), followed by Semi-Finals (A1 vs B2, A2 vs B1) and the Grand Final.',
    'committee', jsonb_build_array(
      jsonb_build_object(
        'name', 'Karthik Mathaiah',
        'role', 'Tournament Organiser & Coordinator',
        'phone', '+91 9100198100',
        'email', 'manatirupaticricketplayers@gmail.com',
        'bio', 'Organising Committee — Primary Coordinator, Registrations & Franchise Operations.',
        'photo_url', '/images/organisers/organiser-1.jpg'
      ),
      jsonb_build_object(
        'name', 'R Venkata Vallabha',
        'role', 'Tournament Organiser & Coordinator',
        'phone', '',
        'email', '',
        'bio', 'Organising Committee — Fixtures, Auction & Ground Coordination.',
        'photo_url', '/images/organisers/organiser-2.jpg'
      )
    )
  ),
  contact_info = COALESCE(contact_info, '{}'::jsonb) || jsonb_build_object(
    'email', 'manatirupaticricketplayers@gmail.com',
    'phone', '+91 9100198100',
    'address', 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
    'social', COALESCE(contact_info->'social', '{}'::jsonb) || jsonb_build_object(
      'cricheroes', 'https://chshare.link/tournament/fvRKvv',
      'ndsport', 'https://ndsport.in/auction/owner/amigos-tpl-season-1/',
      'youtube', 'https://youtube.com/@tpl-tirupatipremierleague?si=re_rcLgK9hOQ9cnu',
      'instagram', 'https://www.instagram.com/manatirupaticricketplayers?jplx=MWpwNnJvMDY3dm54OQ=='
    )
  )
WHERE id = 1;

-- 5. Clean up prior 'Amigos TPL' headlines if previously seeded & insert clean TPL news/announcements
DELETE FROM public.announcements WHERE title ILIKE 'Amigos TPL%' OR title = 'Player Registration Portal Open' OR title = 'Season 2 Player Registrations — Unlocking Soon' OR title = 'Season 2 Player Registrations — Opening Soon';
DELETE FROM public.news WHERE slug IN (
  'amigos-tpl-season-1-sold-players-confirmed',
  'top-auction-signings-amigos-tpl-season-1',
  '10-official-franchises-ready-season-1',
  'player-registration-portal-open'
);

INSERT INTO public.announcements (title, body, category, priority, is_pinned, is_published)
VALUES
  ('TPL Season 1 — 200 Sold Players Published', 'All 200 sold players across 10 franchises are live in the Player Directory & Auction Results.', 'Auction', 1, TRUE, TRUE),
  ('Season 2 Player Registrations — Opening Soon', 'Registration for Season 2 has not opened yet. For more information, contact the organiser (+91 9100198100).', 'Registration', 2, FALSE, TRUE)
ON CONFLICT DO NOTHING;

INSERT INTO public.news (title, slug, excerpt, content, category, author_name, is_featured, is_published)
VALUES
  ('Tirupati Premier League Season 1: 10 Franchises & 200 Sold Players Confirmed', 'tpl-season-1-sold-players-confirmed', 'Explore the complete Season 1 franchise rosters and official auction results.', 'Tirupati Premier League (TPL) features 10 competitive franchises and 200 auctioned players. Visit the Auction Results or Teams pages to explore squads and player profiles.', 'Auction', 'TPL Media Desk', TRUE, TRUE),
  ('Top Auction Signings Lead TPL Season 1 Squads', 'top-auction-signings-tpl-season-1', 'Sasank Srivats (35,000), Bhaskar Reddy Kotte (35,000), and A Surya (31,000) headline Season 1.', 'Franchises invested strongly in experienced wicketkeepers and all-rounders ahead of TPL Season 1.', 'Auction', 'TPL Media Desk', FALSE, TRUE),
  ('Season 2 Player Registrations Opening Soon', 'player-registration-portal-open', 'Registration for Season 2 has not opened yet. Contact the organiser for details.', 'Registration for Season 2 has not opened yet and will open soon. For more information, contact Karthik Mathaiah at +91 9100198100 or manatirupaticricketplayers@gmail.com.', 'Registration', 'TPL Media Desk', FALSE, TRUE),
  ('10 Official Franchises Ready for TPL Season 1', '10-official-franchises-ready-season-1', 'Meet all 10 teams competing in the Tirupati Premier League.', 'Browse each franchise page under /teams to inspect their full roster and category breakdown.', 'Team', 'TPL Media Desk', FALSE, TRUE)
ON CONFLICT (slug) DO NOTHING;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.matches WHERE is_verified = TRUE LIMIT 1) THEN
    PERFORM public.recalculate_points_table(2026);
  ELSE
    INSERT INTO public.points_table (
      season, team_id, matches_played, won, lost, no_result,
      points, runs_for, balls_faced, runs_against, balls_bowled, net_run_rate, is_qualified
    )
    SELECT
      2026,
      t.id,
      s.matches_played,
      s.won,
      s.lost,
      s.no_result,
      s.points,
      s.runs_for,
      s.balls_faced,
      s.runs_against,
      s.balls_bowled,
      s.net_run_rate,
      s.is_qualified
    FROM (
      VALUES
        ('R11', 4, 4, 0, 0, 8, 494, 331, 408, 408, 2.955::numeric(7,3), TRUE),
        ('SKS', 4, 3, 0, 1, 7, 445, 340, 382, 360, 1.486::numeric(7,3), TRUE),
        ('AEC', 4, 3, 1, 0, 6, 482, 359, 470, 390, 0.825::numeric(7,3), TRUE),
        ('PVT', 4, 2, 1, 1, 5, 428, 325, 350, 337, 1.670::numeric(7,3), TRUE),
        ('PTC', 4, 1, 2, 1, 3, 398, 349, 423, 356, -0.287::numeric(7,3), FALSE),
        ('SRR', 4, 1, 2, 1, 3, 380, 351, 458, 340, -1.587::numeric(7,3), FALSE),
        ('SAC', 4, 1, 2, 1, 3, 353, 288, 328, 278, 0.275::numeric(7,3), FALSE),
        ('CSK', 4, 1, 3, 0, 2, 589, 464, 627, 436, -1.012::numeric(7,3), FALSE),
        ('DCC', 4, 1, 3, 0, 2, 372, 352, 439, 362, -0.935::numeric(7,3), FALSE),
        ('RKT', 4, 0, 3, 1, 1, 358, 360, 414, 252, -3.890::numeric(7,3), FALSE)
    ) AS s(short_code, matches_played, won, lost, no_result, points, runs_for, balls_faced, runs_against, balls_bowled, net_run_rate, is_qualified)
    JOIN public.teams t ON t.short_code = s.short_code
    ON CONFLICT (season, team_id) DO UPDATE SET
      matches_played = EXCLUDED.matches_played,
      won = EXCLUDED.won,
      lost = EXCLUDED.lost,
      no_result = EXCLUDED.no_result,
      points = EXCLUDED.points,
      runs_for = EXCLUDED.runs_for,
      balls_faced = EXCLUDED.balls_faced,
      runs_against = EXCLUDED.runs_against,
      balls_bowled = EXCLUDED.balls_bowled,
      net_run_rate = EXCLUDED.net_run_rate,
      is_qualified = EXCLUDED.is_qualified;
  END IF;
END $$;

-- 6. Ensure Registration Buckets Exist
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('player-photos', 'player-photos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('player-certificates', 'player-certificates', FALSE, 10485760, ARRAY['image/jpeg', 'image/png', 'application/pdf'])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 7. Grant super_admin role to tpl@gmail.com (must exist in Supabase Auth -> Users)
DO $$
DECLARE
  v_admin_uid UUID;
BEGIN
  SELECT id INTO v_admin_uid
  FROM auth.users
  WHERE lower(email) = 'tpl@gmail.com'
  LIMIT 1;

  IF v_admin_uid IS NULL THEN
    RAISE NOTICE 'User tpl@gmail.com not found in auth.users yet. Create it in Supabase Dashboard -> Authentication -> Users -> Add User (with Auto Confirm User enabled), then re-run section 7.';
  ELSE
    INSERT INTO public.profiles (id, full_name, email)
    VALUES (v_admin_uid, 'TPL Super Admin', 'tpl@gmail.com')
    ON CONFLICT (id) DO UPDATE SET
      full_name = EXCLUDED.full_name,
      email = EXCLUDED.email;

    INSERT INTO public.user_roles (user_id, role, assigned_by)
    VALUES (v_admin_uid, 'super_admin'::public.tpl_role, v_admin_uid)
    ON CONFLICT (user_id, role) DO NOTHING;

    RAISE NOTICE 'Granted super_admin role to tpl@gmail.com (uid: %)', v_admin_uid;
  END IF;
END $$;

UPDATE public.teams
SET description = REPLACE(description, 'Amigos TPL', 'TPL')
WHERE description ILIKE '%Amigos TPL%';

UPDATE public.players
SET district = 'Tirupati'
WHERE COALESCE(district, '') <> 'Tirupati';
