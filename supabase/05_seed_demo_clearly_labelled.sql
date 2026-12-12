-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 05_seed_demo_clearly_labelled.sql
-- OPTIONAL CLEARLY-LABELLED DEMO DATA FOR TESTING ONLY
-- DO NOT USE AS OFFICIAL TPL DATA IN PRODUCTION.
-- Run only if you want sample 10 teams, players, auction, fixtures & scorecards.
-- ============================================================================

SET search_path TO public, extensions;

DO $$
DECLARE
  t1 UUID; t2 UUID; t3 UUID; t4 UUID; t5 UUID;
  t6 UUID; t7 UUID; t8 UUID; t9 UUID; t10 UUID;
  p1 UUID; p2 UUID; p3 UUID; p4 UUID; p5 UUID; p6 UUID;
  p7 UUID; p8 UUID; p9 UUID; p10 UUID; p11 UUID; p12 UUID;
  m1 UUID; m2 UUID; m3 UUID;
  i1 UUID; i2 UUID;
BEGIN
  -- 10 Original TPL Demo Franchises
  INSERT INTO public.teams (name, short_code, slug, primary_color, secondary_color, description, owner_name, head_coach, home_ground)
  VALUES
    ('Tirupati Titans', 'TTN', 'tirupati-titans', '#12327a', '#f59e0b', '[Demo Franchise] Flagship T20 franchise representing central Tirupati.', 'Demo Ownership Group A', 'Coach Arvind Rao (Demo)', 'Tirupati TPL Stadium'),
    ('Seshachalam Strikers', 'SST', 'seshachalam-strikers', '#0f4c5c', '#fbbf24', '[Demo Franchise] Agile pace-bowling unit inspired by the Seshachalam hills.', 'Demo Ownership Group B', 'Coach Karthik Reddy (Demo)', 'Tirupati TPL Stadium'),
    ('Chandragiri Chargers', 'CCH', 'chandragiri-chargers', '#4c1d95', '#f59e0b', '[Demo Franchise] Explosive batting franchise from historic Chandragiri.', 'Demo Ownership Group C', 'Coach Vikram Naidu (Demo)', 'Chandragiri Ground'),
    ('Renigunta Royals', 'RRY', 'renigunta-royals', '#1e3a8a', '#eab308', '[Demo Franchise] Balanced all-rounder squad from Renigunta.', 'Demo Ownership Group D', 'Coach Suresh Babu (Demo)', 'Renigunta Turf'),
    ('Swarnamukhi Super Kings', 'SSK', 'swarnamukhi-super-kings', '#b45309', '#fef08a', '[Demo Franchise] Disciplined spin-heavy franchise.', 'Demo Ownership Group E', 'Coach Ramesh Varma (Demo)', 'Tirupati TPL Stadium'),
    ('Kapila Knights', 'KKN', 'kapila-knights', '#312e81', '#f59e0b', '[Demo Franchise] Fearless powerplay specialists.', 'Demo Ownership Group F', 'Coach Mahesh Kumar (Demo)', 'Kapila Cricket Arena'),
    ('Venkateswara Vipers', 'VVP', 'venkateswara-vipers', '#065f46', '#fbbf24', '[Demo Franchise] Youth-driven T20 challengers.', 'Demo Ownership Group G', 'CoachPrakash Sharma (Demo)', 'Tirupati TPL Stadium'),
    ('Rayalaseema Rockets', 'RRK', 'rayalaseema-rockets', '#991b1b', '#fbbf24', '[Demo Franchise] High-tempo boundary hitters.', 'Demo Ownership Group H', 'Coach Srinivas Goud (Demo)', 'Rayalaseema Oval'),
    ('Balaji Blasters', 'BBL', 'balaji-blasters', '#1d4ed8', '#facc15', '[Demo Franchise] Death-overs specialists.', 'Demo Ownership Group I', 'Coach Harishankar (Demo)', 'Tirupati TPL Stadium'),
    ('Alipiri Avengers', 'AAV', 'alipiri-avengers', '#0f172a', '#f59e0b', '[Demo Franchise] Athletic fielding and middle-overs control.', 'Demo Ownership Group J', 'Coach Kiran Verma (Demo)', 'Alipiri Grounds')
  ON CONFLICT (slug) DO NOTHING;

  SELECT id INTO t1 FROM public.teams WHERE slug = 'tirupati-titans';
  SELECT id INTO t2 FROM public.teams WHERE slug = 'seshachalam-strikers';
  SELECT id INTO t3 FROM public.teams WHERE slug = 'chandragiri-chargers';
  SELECT id INTO t4 FROM public.teams WHERE slug = 'renigunta-royals';
  SELECT id INTO t5 FROM public.teams WHERE slug = 'swarnamukhi-super-kings';

  -- Sample Approved & Published Players (Clearly marked Demo)
  INSERT INTO public.players (
    registration_code, tracking_token_hash, player_code, full_name, dob, gender, mobile, email,
    city, district, state, playing_role, batting_style, bowling_style, years_experience,
    previous_club, preferred_position, application_status, current_team_id, jersey_number,
    is_published, is_featured, declaration_accepted, guardian_consent
  ) VALUES
    ('DEMO-2026-001', encode(digest('DEMO1', 'sha256'), 'hex'), 'TPL-DEMO-01', 'Rohan Reddy (Demo)', '2000-04-15', 'Male', '9000000001', 'demo1@example.invalid', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'Batsman', 'Right hand', 'Not applicable', 5, 'Demo Club A', 'Opener', 'approved', t1, 7, TRUE, TRUE, TRUE, TRUE),
    ('DEMO-2026-002', encode(digest('DEMO2', 'sha256'), 'hex'), 'TPL-DEMO-02', 'Sai Kiran (Demo)', '1999-08-22', 'Male', '9000000002', 'demo2@example.invalid', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder', 'Left hand', 'Left-arm spin', 6, 'Demo Club B', 'Middle Order', 'approved', t1, 18, TRUE, TRUE, TRUE, TRUE),
    ('DEMO-2026-003', encode(digest('DEMO3', 'sha256'), 'hex'), 'TPL-DEMO-03', 'Vikram Naidu (Demo)', '1998-11-10', 'Male', '9000000003', 'demo3@example.invalid', 'Chittoor', 'Chittoor', 'Andhra Pradesh', 'Bowler', 'Right hand', 'Right-arm fast', 7, 'Demo Club C', 'Opening Bowler', 'approved', t1, 99, TRUE, TRUE, TRUE, TRUE),
    ('DEMO-2026-004', encode(digest('DEMO4', 'sha256'), 'hex'), 'TPL-DEMO-04', 'Aditya Varma (Demo)', '2001-01-19', 'Male', '9000000004', 'demo4@example.invalid', 'Renigunta', 'Tirupati', 'Andhra Pradesh', 'Wicketkeeper', 'Right hand', 'Not applicable', 4, 'Demo Club D', 'Top Order', 'approved', t2, 45, TRUE, TRUE, TRUE, TRUE),
    ('DEMO-2026-005', encode(digest('DEMO5', 'sha256'), 'hex'), 'TPL-DEMO-05', 'PranavTeja (Demo)', '2000-06-05', 'Male', '9000000005', 'demo5@example.invalid', 'Chandragiri', 'Tirupati', 'Andhra Pradesh', 'Batsman', 'Left hand', 'Right-arm spin', 5, 'Demo Club E', 'No. 3', 'approved', t2, 10, TRUE, FALSE, TRUE, TRUE),
    ('DEMO-2026-006', encode(digest('DEMO6', 'sha256'), 'hex'), 'TPL-DEMO-06', 'Harsha Vardhan (Demo)', '1997-03-14', 'Male', '9000000006', 'demo6@example.invalid', 'Nellore', 'SPSR Nellore', 'Andhra Pradesh', 'Bowler', 'Right hand', 'Right-arm medium', 8, 'Demo Club F', 'Death Bowler', 'approved', t2, 24, TRUE, FALSE, TRUE, TRUE),
    ('DEMO-2026-007', encode(digest('DEMO7', 'sha256'), 'hex'), 'TPL-DEMO-07', 'Manoj Kumar (Demo)', '2002-09-28', 'Male', '9000000007', 'demo7@example.invalid', 'Tirupati', 'Tirupati', 'Andhra Pradesh', 'All-rounder', 'Right hand', 'Right-arm spin', 3, 'Demo Club G', 'Finisher', 'approved', t3, 33, TRUE, TRUE, TRUE, TRUE),
    ('DEMO-2026-008', encode(digest('DEMO8', 'sha256'), 'hex'), 'TPL-DEMO-08', 'Tarun Sharma (Demo)', '2001-12-03', 'Male', '9000000008', 'demo8@example.invalid', 'Kadapa', 'YSR Kadapa', 'Andhra Pradesh', 'Wicketkeeper', 'Left hand', 'Not applicable', 4, 'Demo Club H', 'Middle Order', 'approved', t4, 12, TRUE, FALSE, TRUE, TRUE)
  ON CONFLICT (registration_code) DO NOTHING;

  SELECT id INTO p1 FROM public.players WHERE registration_code = 'DEMO-2026-001';
  SELECT id INTO p2 FROM public.players WHERE registration_code = 'DEMO-2026-002';
  SELECT id INTO p3 FROM public.players WHERE registration_code = 'DEMO-2026-003';
  SELECT id INTO p4 FROM public.players WHERE registration_code = 'DEMO-2026-004';
  SELECT id INTO p5 FROM public.players WHERE registration_code = 'DEMO-2026-005';
  SELECT id INTO p6 FROM public.players WHERE registration_code = 'DEMO-2026-006';
  SELECT id INTO p7 FROM public.players WHERE registration_code = 'DEMO-2026-007';
  SELECT id INTO p8 FROM public.players WHERE registration_code = 'DEMO-2026-008';

  UPDATE public.teams SET captain_player_id = p1, vice_captain_player_id = p2 WHERE id = t1;
  UPDATE public.teams SET captain_player_id = p4, vice_captain_player_id = p5 WHERE id = t2;

  INSERT INTO public.team_players (team_id, player_id, season, category, jersey_number, role_in_team)
  VALUES
    (t1, p1, 2026, 'Batsman', 7, 'captain'),
    (t1, p2, 2026, 'All-rounder', 18, 'vice_captain'),
    (t1, p3, 2026, 'Bowler', 99, 'squad'),
    (t2, p4, 2026, 'Wicketkeeper', 45, 'captain'),
    (t2, p5, 2026, 'Batsman', 10, 'vice_captain'),
    (t2, p6, 2026, 'Bowler', 24, 'squad'),
    (t3, p7, 2026, 'All-rounder', 33, 'captain'),
    (t4, p8, 2026, 'Wicketkeeper', 12, 'captain')
  ON CONFLICT (player_id, season) DO NOTHING;

  -- Sample Auction Results (Clearly marked Demo)
  INSERT INTO public.auction_results (player_id, team_id, season, playing_category, base_price, sold_price, status, auction_order, is_published, notes)
  VALUES
    (p1, t1, 2026, 'Batsman', 50000, 240000, 'sold', 1, TRUE, '[Demo Auction Entry]'),
    (p2, t1, 2026, 'All-rounder', 50000, 195000, 'sold', 2, TRUE, '[Demo Auction Entry]'),
    (p3, t1, 2026, 'Bowler', 40000, 160000, 'sold', 3, TRUE, '[Demo Auction Entry]'),
    (p4, t2, 2026, 'Wicketkeeper', 50000, 210000, 'sold', 4, TRUE, '[Demo Auction Entry]'),
    (p5, t2, 2026, 'Batsman', 40000, 125000, 'sold', 5, TRUE, '[Demo Auction Entry]'),
    (p6, t2, 2026, 'Bowler', 40000, 140000, 'sold', 6, TRUE, '[Demo Auction Entry]'),
    (p7, t3, 2026, 'All-rounder', 50000, 180000, 'sold', 7, TRUE, '[Demo Auction Entry]'),
    (p8, NULL, 2026, 'Wicketkeeper', 30000, NULL, 'unsold', 8, TRUE, '[Demo Auction Entry]')
  ON CONFLICT (player_id, season) DO NOTHING;

  -- Sample Matches (1 verified completed, 2 upcoming)
  INSERT INTO public.matches (match_number, season, stage, team_a_id, team_b_id, match_date, match_time, venue, status, toss_winner_id, toss_decision, winner_team_id, result_summary, win_margin, player_of_match_id, overs_limit, is_verified)
  VALUES
    (1, 2026, 'league', t1, t2, CURRENT_DATE - 1, '19:30:00', 'Tirupati TPL Stadium', 'completed', t1, 'bat', t1, '[Demo Match] Tirupati Titans won by 18 runs', '18 runs', p1, 20, TRUE),
    (2, 2026, 'league', t3, t4, CURRENT_DATE + 2, '15:30:00', 'Chandragiri Ground', 'upcoming', NULL, NULL, NULL, NULL, NULL, NULL, 20, FALSE),
    (3, 2026, 'league', t1, t5, CURRENT_DATE + 4, '19:30:00', 'Tirupati TPL Stadium', 'upcoming', NULL, NULL, NULL, NULL, NULL, NULL, 20, FALSE)
  ON CONFLICT (season, match_number) DO NOTHING;

  SELECT id INTO m1 FROM public.matches WHERE season = 2026 AND match_number = 1;

  IF m1 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.innings WHERE match_id = m1) THEN
    INSERT INTO public.innings (match_id, innings_number, batting_team_id, bowling_team_id, total_runs, wickets_lost, overs_bowled, balls_bowled, extras_wides, extras_byes, is_completed, fall_of_wickets, partnerships)
    VALUES
      (m1, 1, t1, t2, 178, 5, 20.0, 120, 6, 2, TRUE, '[{"wicket":1,"score":68,"over":"7.4","batter":"Sai Kiran (Demo)"}]'::jsonb, '[{"batters":"Rohan Reddy & Sai Kiran","runs":68,"balls":46}]'::jsonb)
    RETURNING id INTO i1;

    INSERT INTO public.innings (match_id, innings_number, batting_team_id, bowling_team_id, total_runs, wickets_lost, overs_bowled, balls_bowled, extras_wides, extras_leg_byes, is_completed, fall_of_wickets, partnerships)
    VALUES
      (m1, 2, t2, t1, 160, 8, 20.0, 120, 4, 3, TRUE, '[{"wicket":1,"score":42,"over":"5.2","batter":"PranavTeja (Demo)"}]'::jsonb, '[{"batters":"Aditya Varma & PranavTeja","runs":42,"balls":32}]'::jsonb)
    RETURNING id INTO i2;

    INSERT INTO public.batting_scorecards (innings_id, match_id, player_id, batting_position, runs, balls, fours, sixes, dismissal_type, dismissal_text, bowler_id, is_not_out)
    VALUES
      (i1, m1, p1, 1, 74, 44, 7, 4, 'not_out', 'not out', NULL, TRUE),
      (i1, m1, p2, 2, 42, 29, 4, 2, 'caught', 'c Aditya Varma b Harsha Vardhan', p6, FALSE),
      (i2, m1, p4, 1, 56, 38, 6, 2, 'bowled', 'b Vikram Naidu', p3, FALSE),
      (i2, m1, p5, 2, 31, 24, 3, 1, 'caught', 'c Rohan Reddy b Sai Kiran', p2, FALSE);

    INSERT INTO public.bowling_scorecards (innings_id, match_id, player_id, bowling_order, overs_decimal, balls_bowled, maidens, runs_conceded, wickets, wides, no_balls)
    VALUES
      (i1, m1, p6, 1, 4.0, 24, 0, 32, 2, 1, 0),
      (i2, m1, p3, 1, 4.0, 24, 1, 24, 3, 1, 0),
      (i2, m1, p2, 2, 4.0, 24, 0, 29, 2, 0, 0);

    INSERT INTO public.fielding_statistics (match_id, innings_id, player_id, catches, run_outs, stumpings)
    VALUES
      (m1, i2, p1, 1, 0, 0),
      (m1, i1, p4, 1, 0, 0);

    PERFORM public.recalculate_points_table(2026);
  END IF;

  -- Sample News & Announcements (Clearly labelled Demo)
  INSERT INTO public.announcements (title, body, category, priority, is_pinned, is_published)
  VALUES
    ('[Demo] TPL 2026 Player Registrations Open', 'Eligible cricketers can now submit applications online through the TPL Player Registration Portal.', 'Registration', 1, TRUE, TRUE),
    ('[Demo] Auction Results Portal Live', 'Official franchise auction results and squad lists are published under the Auction section.', 'Auction', 2, FALSE, TRUE)
  ON CONFLICT DO NOTHING;

  INSERT INTO public.news (title, slug, excerpt, content, category, author_name, is_featured, is_published)
  VALUES
    ('[Demo] Tirupati Premier League Announces 10-Team T20 Format', 'tpl-announces-10-team-t20-format-demo', 'Sample news article showcasing the 10-franchise TPL T20 structure.', 'This is a clearly labelled demonstration news article. Administrators can publish, edit, and manage official TPL news from the Admin Dashboard.', 'Tournament', 'TPL Media Desk (Demo)', TRUE, TRUE),
    ('[Demo] Titans Open Campaign with Victory in Sample Match', 'titans-open-campaign-demo', 'Sample match report demonstrating scorecard integration.', 'This is a demonstration match report connected to the verified scorecard module.', 'Match Report', 'TPL Media Desk (Demo)', FALSE, TRUE)
  ON CONFLICT (slug) DO NOTHING;
END $$;
