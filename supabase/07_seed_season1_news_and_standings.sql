-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) SEASON 1 - NEWS, ANNOUNCEMENTS & STANDINGS
-- ============================================================================

UPDATE public.tournament_settings
SET
  tagline = 'THE BATTLE BEGINS',
  about_content = jsonb_set(
    about_content,
    '{introduction}',
    '"Tirupati Premier League (TPL) unites 10 competitive franchises and 200 auctioned players in a premier T20 cricket championship."'
  )
WHERE id = 1;

INSERT INTO public.announcements (title, body, category, priority, is_pinned, is_published)
VALUES
  ('TPL Season 1 — 200 Sold Players Published', 'All 200 sold players across 10 franchises are live in the Player Directory & Auction Results.', 'Auction', 1, TRUE, TRUE),
  ('Season 2 Player Registrations — Unlocking Soon', 'Registrations are temporarily closed for Season 2 and will unlock soon. For more information, contact the organiser (+91 9100198100).', 'Registration', 2, FALSE, TRUE)
ON CONFLICT DO NOTHING;

INSERT INTO public.news (title, slug, excerpt, content, category, author_name, is_featured, is_published)
VALUES
  ('Tirupati Premier League Season 1: 10 Franchises & 200 Sold Players Confirmed', 'tpl-season-1-sold-players-confirmed', 'Explore the complete Season 1 franchise rosters and official auction results.', 'Tirupati Premier League (TPL) features 10 competitive franchises and 200 auctioned players. Visit the Auction Results or Teams pages to explore squads and player profiles.', 'Auction', 'TPL Media Desk', TRUE, TRUE),
  ('Top Auction Signings Lead TPL Season 1 Squads', 'top-auction-signings-tpl-season-1', 'Sasank Srivats (35,000), Bhaskar Reddy Kotte (35,000), and A Surya (31,000) headline Season 1.', 'Franchises invested strongly in experienced wicketkeepers and all-rounders ahead of TPL Season 1.', 'Auction', 'TPL Media Desk', FALSE, TRUE),
  ('Season 2 Player Registrations Opening Soon', 'player-registration-portal-open', 'Registrations are temporarily closed for Season 2 and will unlock soon. Contact the organiser for details.', 'Registrations are temporarily closed for Season 2 and will unlock soon. For more information, contact Karthik Mathaiah at +91 9100198100 or manatirupaticricketplayers@gmail.com.', 'Registration', 'TPL Media Desk', FALSE, TRUE),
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
