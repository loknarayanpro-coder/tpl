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
  ('Player Registration Portal Open', 'Aspiring cricketers can submit applications online through the TPL Player Registration Portal.', 'Registration', 2, FALSE, TRUE)
ON CONFLICT DO NOTHING;

INSERT INTO public.news (title, slug, excerpt, content, category, author_name, is_featured, is_published)
VALUES
  ('Tirupati Premier League Season 1: 10 Franchises & 200 Sold Players Confirmed', 'tpl-season-1-sold-players-confirmed', 'Explore the complete Season 1 franchise rosters and official auction results.', 'Tirupati Premier League (TPL) features 10 competitive franchises and 200 auctioned players. Visit the Auction Results or Teams pages to explore squads and player profiles.', 'Auction', 'TPL Media Desk', TRUE, TRUE),
  ('Top Auction Signings Lead TPL Season 1 Squads', 'top-auction-signings-tpl-season-1', 'Sasank Srivats (35,000), Bhaskar Reddy Kotte (35,000), and A Surya (31,000) headline Season 1.', 'Franchises invested strongly in experienced wicketkeepers and all-rounders ahead of TPL Season 1.', 'Auction', 'TPL Media Desk', FALSE, TRUE),
  ('Player Registration Portal Open for Upcoming Trials', 'player-registration-portal-open', 'Register online and track your application status securely using your Registration ID and Verification Code.', 'Players can apply via /register and monitor application status at /register/status.', 'Registration', 'TPL Media Desk', FALSE, TRUE),
  ('10 Official Franchises Ready for TPL Season 1', '10-official-franchises-ready-season-1', 'Meet all 10 teams competing in the Tirupati Premier League.', 'Browse each franchise page under /teams to inspect their full roster and category breakdown.', 'Team', 'TPL Media Desk', FALSE, TRUE)
ON CONFLICT (slug) DO NOTHING;

SELECT public.recalculate_points_table(2026);
