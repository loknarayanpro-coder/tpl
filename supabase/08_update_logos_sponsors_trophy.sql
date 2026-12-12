-- ============================================================================
-- Amigos TPL Season 1: Update Team Logos, Sponsors & Championship Trophy Gallery
-- Safe & idempotent: Run in Supabase SQL Editor.
-- ============================================================================

-- 1. Update official team logo URLs for all 10 Season 1 franchises
UPDATE public.teams SET logo_url = '/images/teams/akshara-events-caterers.jpg' WHERE short_code = 'AEC';
UPDATE public.teams SET logo_url = '/images/teams/sks-tiruchanoor.jpg' WHERE short_code = 'SKS';
UPDATE public.teams SET logo_url = '/images/teams/ramu-11s-yerpedu.jpg' WHERE short_code = 'R11';
UPDATE public.teams SET logo_url = '/images/teams/surya-achyuth-cricket-academy.jpg' WHERE short_code = 'SAC';
UPDATE public.teams SET logo_url = '/images/teams/dcc-venkatagiri.jpg' WHERE short_code = 'DCC';
UPDATE public.teams SET logo_url = '/images/teams/pai-viceroy-tirupati.jpg' WHERE short_code = 'PVT';
UPDATE public.teams SET logo_url = '/images/teams/sunrisers-renigunta.jpg' WHERE short_code = 'SRR';
UPDATE public.teams SET logo_url = '/images/teams/cheetas-super-kings.jpg' WHERE short_code = 'CSK';
UPDATE public.teams SET logo_url = '/images/teams/puttur-champions.jpg' WHERE short_code = 'PTC';
UPDATE public.teams SET logo_url = '/images/teams/rk-makeup-studio-tirupati-tigers.jpg' WHERE short_code = 'RKT';

-- 2. Seed all 10 Official Season 1 Sponsors & Partners (replace cleanly if re-run)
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
('Amigos Builders & Developers', 'title', NULL, '/images/sponsors/amigos-builders.jpg', 'Title Sponsor of Amigos TPL Season 1 — Tirupati Premier League.', NULL, 1, TRUE),
('Aarunya Builders & Developers', 'associate', NULL, '/images/sponsors/aarunya-builders.jpg', 'Excellence In Every Step — Associate Sponsor of Amigos TPL Season 1.', NULL, 2, TRUE),
('Veritas Sainik School', 'associate', NULL, '/images/sponsors/veritas-sainik-school.jpg', 'Mettle over Matter — Associate Sponsor supporting youth cricket in Tirupati.', NULL, 3, TRUE),
('RJ Sports', 'official_partner', NULL, '/images/sponsors/rj-sports.jpg', 'Where Champions Begin — Official Sports & Cricket Equipment Partner.', NULL, 4, TRUE),
('Vivaha Bhojanambu', 'official_partner', NULL, '/images/sponsors/vivaha-bhojanambu.jpg', 'Authentic Telugu Cuisine — Official Hospitality Partner.', NULL, 5, TRUE),
('GrabVillas.com', 'official_partner', NULL, '/images/sponsors/grabvillas.jpg', 'Apartments & Villas in Goa — Official Lifestyle & Travel Partner.', 'https://grabvillas.com', 6, TRUE),
('MM Creations Studios', 'official_partner', NULL, '/images/sponsors/mm-creations.jpg', 'Official Creative & Media Production Partner for Amigos TPL Season 1.', NULL, 7, TRUE),
('Mana Tirupati Cricket Players', 'official_partner', NULL, '/images/sponsors/mana-tirupati-cricket.jpg', 'Official Community Cricket Network & District Player Partner.', NULL, 8, TRUE),
('Akshara Events & Caterers', 'team', (SELECT id FROM public.teams WHERE short_code = 'AEC' LIMIT 1), '/images/sponsors/akshara-events.jpg', 'Franchise Partner & Official Events Sponsor — SriKalahasti.', NULL, 9, TRUE),
('RK Makeup Studio & Academy', 'team', (SELECT id FROM public.teams WHERE short_code = 'RKT' LIMIT 1), '/images/sponsors/rk-makeup-studio.jpg', 'Franchise Owner & Partner of Tirupati Tigers.', NULL, 10, TRUE);

-- 3. Seed Official Trophy, Hero Identity & Schedule Poster in Gallery
DELETE FROM public.gallery WHERE media_url IN (
  '/images/tpl-trophy.jpg',
  '/images/tpl-hero-splash.jpg',
  '/images/tpl-schedule-poster.jpg'
);

INSERT INTO public.gallery (title, category, media_type, media_url, caption, is_published, sort_order) VALUES
('Amigos TPL Season 1 Championship Trophy', 'Awards', 'image', '/images/tpl-trophy.jpg', 'The official Amigos Builders & Developers TPL Season 1 Champions Cup unveiled at the ground.', TRUE, 1),
('Amigos TPL Season 1 — Official League Identity', 'Tournament', 'image', '/images/tpl-hero-splash.jpg', 'Amigos Builders & Developers present Tirupati Premier League Season 1.', TRUE, 2),
('Season 1 Group Draw & Official Match Schedule', 'Matches', 'image', '/images/tpl-schedule-poster.jpg', 'Group A & Group B fixtures (Sept 1-10, 2026), Semifinals (Sept 11), and Grand Final (Sept 12).', TRUE, 3);
