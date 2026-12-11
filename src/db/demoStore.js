/**
 * Clearly-labelled Demo Preview Store.
 * Automatically active when Supabase env vars are not yet configured (unless toggled off),
 * so the platform can be evaluated interactively with clearly-labelled sample data.
 * Never presented as official TPL information.
 */

const DEMO_MODE_KEY = 'tpl_demo_preview_enabled';
const DEMO_DATA_KEY = 'tpl_demo_preview_data_v3';

export function isDemoModeActive() {
  try {
    const val = localStorage.getItem(DEMO_MODE_KEY);
    if (val === 'false') return false;
    return true;
  } catch {
    return true;
  }
}

export function setDemoModeActive(enabled) {
  try {
    localStorage.setItem(DEMO_MODE_KEY, enabled ? 'true' : 'false');
  } catch {
    // ignore storage errors
  }
}

function createInitialDemoData() {
  const futureDate = new Date(Date.now() + 24 * 24 * 60 * 60 * 1000).toISOString();
  const threeDaysAgo = new Date(Date.now() - 3 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const twoDaysAgo = new Date(Date.now() - 2 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const yesterday = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const inTwoDays = new Date(Date.now() + 2 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const inFourDays = new Date(Date.now() + 4 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);

  const teams = [
    { id: 't1', name: 'Tirupati Titans (Demo)', short_code: 'TTN', slug: 'tirupati-titans', primary_color: '#12327a', secondary_color: '#f59e0b', description: 'Sample demo franchise representing central Tirupati with an aggressive top-order core.', owner_name: 'Tirupati Sports Ventures (Demo)', head_coach: 'Arvind Rao (Demo)', home_ground: 'Tirupati TPL Stadium', captain_player_id: 'p1', vice_captain_player_id: 'p2', is_published: true },
    { id: 't2', name: 'Seshachalam Strikers (Demo)', short_code: 'SST', slug: 'seshachalam-strikers', primary_color: '#0f4c5c', secondary_color: '#fbbf24', description: 'Sample demo franchise inspired by the Seshachalam hills with express pace bowlers.', owner_name: 'Hillcrest Cricket Group (Demo)', head_coach: 'Karthik Reddy (Demo)', home_ground: 'Tirupati TPL Stadium', captain_player_id: 'p4', vice_captain_player_id: 'p5', is_published: true },
    { id: 't3', name: 'Chandragiri Chargers (Demo)', short_code: 'CCH', slug: 'chandragiri-chargers', primary_color: '#4c1d95', secondary_color: '#f59e0b', description: 'Sample demo franchise from historic Chandragiri known for power hitting.', owner_name: 'Fort City Athletics (Demo)', head_coach: 'Vikram Naidu (Demo)', home_ground: 'Chandragiri Ground', captain_player_id: 'p7', vice_captain_player_id: 'p9', is_published: true },
    { id: 't4', name: 'Renigunta Royals (Demo)', short_code: 'RRY', slug: 'renigunta-royals', primary_color: '#1e3a8a', secondary_color: '#eab308', description: 'Sample demo franchise from Renigunta featuring versatile all-rounders.', owner_name: 'Junction Royals Co. (Demo)', head_coach: 'Suresh Babu (Demo)', home_ground: 'Renigunta Turf', captain_player_id: 'p8', vice_captain_player_id: 'p10', is_published: true },
    { id: 't5', name: 'Swarnamukhi Super Kings (Demo)', short_code: 'SSK', slug: 'swarnamukhi-super-kings', primary_color: '#b45309', secondary_color: '#fef08a', description: 'Sample demo spin-focused franchise from the Swarnamukhi basin.', owner_name: 'Riverfront Cricket Trust (Demo)', head_coach: 'Ramesh Varma (Demo)', home_ground: 'Tirupati TPL Stadium', captain_player_id: 'p11', vice_captain_player_id: 'p12', is_published: true },
    { id: 't6', name: 'Kapila Knights (Demo)', short_code: 'KKN', slug: 'kapila-knights', primary_color: '#312e81', secondary_color: '#f59e0b', description: 'Sample demo franchise built on fearless powerplay batting.', owner_name: 'Kapila Sports Club (Demo)', head_coach: 'Mahesh Kumar (Demo)', home_ground: 'Kapila Cricket Arena', captain_player_id: 'p13', vice_captain_player_id: 'p14', is_published: true },
    { id: 't7', name: 'Venkateswara Vipers (Demo)', short_code: 'VVP', slug: 'venkateswara-vipers', primary_color: '#065f46', secondary_color: '#fbbf24', description: 'Sample demo youth-driven T20 challengers.', owner_name: 'Vipers Holdings (Demo)', head_coach: 'Prakash Sharma (Demo)', home_ground: 'Tirupati TPL Stadium', captain_player_id: 'p15', vice_captain_player_id: null, is_published: true },
    { id: 't8', name: 'Rayalaseema Rockets (Demo)', short_code: 'RRK', slug: 'rayalaseema-rockets', primary_color: '#991b1b', secondary_color: '#fbbf24', description: 'Sample demo boundary-hitting specialists from Rayalaseema.', owner_name: 'Rockets Franchise (Demo)', head_coach: 'Srinivas Goud (Demo)', home_ground: 'Rayalaseema Oval', captain_player_id: 'p16', vice_captain_player_id: null, is_published: true },
    { id: 't9', name: 'Balaji Blasters (Demo)', short_code: 'BBL', slug: 'balaji-blasters', primary_color: '#1d4ed8', secondary_color: '#facc15', description: 'Sample demo death-overs bowling specialists.', owner_name: 'Blasters Sports (Demo)', head_coach: 'Harishankar (Demo)', home_ground: 'Tirupati TPL Stadium', captain_player_id: 'p17', vice_captain_player_id: null, is_published: true },
    { id: 't10', name: 'Alipiri Avengers (Demo)', short_code: 'AAV', slug: 'alipiri-avengers', primary_color: '#0f172a', secondary_color: '#f59e0b', description: 'Sample demo athletic fielding and middle-overs unit.', owner_name: 'Alipiri Athletics (Demo)', head_coach: 'Kiran Verma (Demo)', home_ground: 'Alipiri Grounds', captain_player_id: 'p18', vice_captain_player_id: null, is_published: true },
  ];

  const players = [
    { id: 'p1', registration_code: 'DEMO-2026-001', tracking_pin: 'DEMO1234', dob: '2000-04-15', player_code: 'TPL-D01', full_name: 'Rohan Reddy (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Right hand', bowling_style: 'Not applicable', years_experience: 6, previous_club: 'Tirupati Town XI (Demo)', preferred_position: 'Opener', current_team_id: 't1', jersey_number: 7, application_status: 'approved', is_published: true, is_featured: true, created_at: threeDaysAgo },
    { id: 'p2', registration_code: 'DEMO-2026-002', tracking_pin: 'DEMO2234', dob: '1999-08-22', player_code: 'TPL-D02', full_name: 'Sai Kiran (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'All-rounder', batting_style: 'Left hand', bowling_style: 'Left-arm spin', years_experience: 7, previous_club: 'SVU Strikers (Demo)', preferred_position: 'No. 4 / Spin', current_team_id: 't1', jersey_number: 18, application_status: 'approved', is_published: true, is_featured: true, created_at: threeDaysAgo },
    { id: 'p3', registration_code: 'DEMO-2026-003', tracking_pin: 'DEMO3234', dob: '1998-11-10', player_code: 'TPL-D03', full_name: 'Vikram Naidu (Demo)', city: 'Chittoor', district: 'Chittoor', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Right hand', bowling_style: 'Right-arm fast', years_experience: 8, previous_club: 'Chittoor Pacers (Demo)', preferred_position: 'Opening Bowler', current_team_id: 't1', jersey_number: 99, application_status: 'approved', is_published: true, is_featured: true, created_at: threeDaysAgo },
    { id: 'p4', registration_code: 'DEMO-2026-004', tracking_pin: 'DEMO4234', dob: '2001-01-19', player_code: 'TPL-D04', full_name: 'Aditya Varma (Demo)', city: 'Renigunta', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Wicketkeeper', batting_style: 'Right hand', bowling_style: 'Not applicable', years_experience: 5, previous_club: 'Renigunta Youth (Demo)', preferred_position: 'Opener / WK', current_team_id: 't2', jersey_number: 45, application_status: 'approved', is_published: true, is_featured: true, created_at: threeDaysAgo },
    { id: 'p5', registration_code: 'DEMO-2026-005', tracking_pin: 'DEMO5234', dob: '2000-06-05', player_code: 'TPL-D05', full_name: 'Pranav Teja (Demo)', city: 'Chandragiri', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Left hand', bowling_style: 'Right-arm spin', years_experience: 5, previous_club: 'Chandragiri XI (Demo)', preferred_position: 'No. 3', current_team_id: 't2', jersey_number: 10, application_status: 'approved', is_published: true, is_featured: false, created_at: threeDaysAgo },
    { id: 'p6', registration_code: 'DEMO-2026-006', tracking_pin: 'DEMO6234', dob: '1997-03-14', player_code: 'TPL-D06', full_name: 'Harsha Vardhan (Demo)', city: 'Nellore', district: 'SPSR Nellore', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Right hand', bowling_style: 'Right-arm medium', years_experience: 8, previous_club: 'Nellore Express (Demo)', preferred_position: 'Death Bowler', current_team_id: 't2', jersey_number: 24, application_status: 'approved', is_published: true, is_featured: false, created_at: threeDaysAgo },
    { id: 'p7', registration_code: 'DEMO-2026-007', tracking_pin: 'DEMO7234', dob: '2002-09-28', player_code: 'TPL-D07', full_name: 'Manoj Kumar (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'All-rounder', batting_style: 'Right hand', bowling_style: 'Right-arm spin', years_experience: 4, previous_club: 'Tirupati CC (Demo)', preferred_position: 'Finisher', current_team_id: 't3', jersey_number: 33, application_status: 'approved', is_published: true, is_featured: true, created_at: twoDaysAgo },
    { id: 'p8', registration_code: 'DEMO-2026-008', tracking_pin: 'DEMO8234', dob: '2001-12-03', player_code: 'TPL-D08', full_name: 'Tarun Sharma (Demo)', city: 'Kadapa', district: 'YSR Kadapa', state: 'Andhra Pradesh', playing_role: 'Wicketkeeper', batting_style: 'Left hand', bowling_style: 'Not applicable', years_experience: 5, previous_club: 'Kadapa Royals (Demo)', preferred_position: 'Middle Order', current_team_id: 't4', jersey_number: 12, application_status: 'approved', is_published: true, is_featured: false, created_at: twoDaysAgo },
    { id: 'p9', registration_code: 'DEMO-2026-009', tracking_pin: 'DEMO9234', dob: '1999-02-11', player_code: 'TPL-D09', full_name: 'Nikhil Chowdary (Demo)', city: 'Madanapalle', district: 'Annamayya', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Right hand', bowling_style: 'Not applicable', years_experience: 6, previous_club: 'Annamayya Lions (Demo)', preferred_position: 'Opener', current_team_id: 't3', jersey_number: 19, application_status: 'approved', is_published: true, is_featured: false, created_at: twoDaysAgo },
    { id: 'p10', registration_code: 'DEMO-2026-010', tracking_pin: 'DEMO0234', dob: '2000-10-08', player_code: 'TPL-D10', full_name: 'Karthikeya Goud (Demo)', city: 'Srikalahasti', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Left hand', bowling_style: 'Left-arm fast', years_experience: 5, previous_club: 'Kalahasti Hawks (Demo)', preferred_position: 'Powerplay Bowler', current_team_id: 't4', jersey_number: 55, application_status: 'approved', is_published: true, is_featured: false, created_at: twoDaysAgo },
    { id: 'p11', registration_code: 'DEMO-2026-011', tracking_pin: 'DEMO1111', dob: '1998-07-17', player_code: 'TPL-D11', full_name: 'Sandeep Raju (Demo)', city: 'Gudur', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'All-rounder', batting_style: 'Right hand', bowling_style: 'Right-arm medium', years_experience: 7, previous_club: 'Gudur XI (Demo)', preferred_position: 'No. 5', current_team_id: 't5', jersey_number: 27, application_status: 'approved', is_published: true, is_featured: true, created_at: twoDaysAgo },
    { id: 'p12', registration_code: 'DEMO-2026-012', tracking_pin: 'DEMO1212', dob: '2001-05-24', player_code: 'TPL-D12', full_name: 'Chaitanya Krishna (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Right hand', bowling_style: 'Right-arm spin', years_experience: 4, previous_club: 'Balaji Academy (Demo)', preferred_position: 'Middle Overs', current_team_id: 't5', jersey_number: 88, application_status: 'approved', is_published: true, is_featured: false, created_at: twoDaysAgo },
    { id: 'p13', registration_code: 'DEMO-2026-013', tracking_pin: 'DEMO1313', dob: '1999-09-09', player_code: 'TPL-D13', full_name: 'Lokesh Babu (Demo)', city: 'Puttur', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Right hand', bowling_style: 'Not applicable', years_experience: 6, previous_club: 'Puttur Panthers (Demo)', preferred_position: 'Opener', current_team_id: 't6', jersey_number: 3, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p14', registration_code: 'DEMO-2026-014', tracking_pin: 'DEMO1414', dob: '2002-02-18', player_code: 'TPL-D14', full_name: 'Yashwanth Sai (Demo)', city: 'Chittoor', district: 'Chittoor', state: 'Andhra Pradesh', playing_role: 'Wicketkeeper', batting_style: 'Right hand', bowling_style: 'Not applicable', years_experience: 3, previous_club: 'Chittoor Knights (Demo)', preferred_position: 'No. 4', current_team_id: 't6', jersey_number: 1, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p15', registration_code: 'DEMO-2026-015', tracking_pin: 'DEMO1515', dob: '2000-11-30', player_code: 'TPL-D15', full_name: 'Arjun Moorthy (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'All-rounder', batting_style: 'Left hand', bowling_style: 'Left-arm medium', years_experience: 5, previous_club: 'Vipers Academy (Demo)', preferred_position: 'No. 3', current_team_id: 't7', jersey_number: 14, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p16', registration_code: 'DEMO-2026-016', tracking_pin: 'DEMO1616', dob: '1998-06-12', player_code: 'TPL-D16', full_name: 'Raghuveer Singh (Demo)', city: 'Kurnool', district: 'Kurnool', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Right hand', bowling_style: 'Right-arm spin', years_experience: 7, previous_club: 'Rayalaseema XI (Demo)', preferred_position: 'Finisher', current_team_id: 't8', jersey_number: 77, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p17', registration_code: 'DEMO-2026-017', tracking_pin: 'DEMO1717', dob: '2001-03-21', player_code: 'TPL-D17', full_name: 'Siddharth Nair (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Right hand', bowling_style: 'Right-arm fast', years_experience: 5, previous_club: 'Tirupati Blazers (Demo)', preferred_position: 'Death Overs', current_team_id: 't9', jersey_number: 21, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p18', registration_code: 'DEMO-2026-018', tracking_pin: 'DEMO1818', dob: '1999-12-15', player_code: 'TPL-D18', full_name: 'Deepak Prasad (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'All-rounder', batting_style: 'Right hand', bowling_style: 'Right-arm spin', years_experience: 6, previous_club: 'Alipiri CC (Demo)', preferred_position: 'No. 4', current_team_id: 't10', jersey_number: 8, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p19', registration_code: 'DEMO-2026-019', tracking_pin: 'DEMO1919', dob: '2003-04-02', player_code: 'TPL-D19', full_name: 'Vamsi Krishna (Demo)', city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Batsman', batting_style: 'Left hand', bowling_style: 'Not applicable', years_experience: 2, previous_club: 'City Colts (Demo)', preferred_position: 'Middle Order', current_team_id: null, jersey_number: null, application_status: 'approved', is_published: true, is_featured: false, created_at: yesterday },
    { id: 'p20', registration_code: 'DEMO-2026-020', tracking_pin: 'DEMO2020', dob: '2002-07-07', player_code: null, full_name: 'Kalyan Verma (Demo Pending)', city: 'Sullurpeta', district: 'Tirupati', state: 'Andhra Pradesh', playing_role: 'Bowler', batting_style: 'Right hand', bowling_style: 'Right-arm medium', years_experience: 3, previous_club: 'District Academy', preferred_position: 'New Ball', current_team_id: null, jersey_number: null, application_status: 'pending', is_published: false, is_featured: false, created_at: yesterday, email: 'kalyan.demo@example.invalid', mobile: '9000000020' },
  ];

  const auction_results = [
    { id: 'a1', player_id: 'p1', team_id: 't1', playing_category: 'Batsman', base_price: 50000, sold_price: 240000, status: 'sold', auction_order: 1, is_published: true },
    { id: 'a2', player_id: 'p2', team_id: 't1', playing_category: 'All-rounder', base_price: 50000, sold_price: 195000, status: 'sold', auction_order: 2, is_published: true },
    { id: 'a3', player_id: 'p3', team_id: 't1', playing_category: 'Bowler', base_price: 40000, sold_price: 160000, status: 'sold', auction_order: 3, is_published: true },
    { id: 'a4', player_id: 'p4', team_id: 't2', playing_category: 'Wicketkeeper', base_price: 50000, sold_price: 210000, status: 'sold', auction_order: 4, is_published: true },
    { id: 'a5', player_id: 'p5', team_id: 't2', playing_category: 'Batsman', base_price: 40000, sold_price: 125000, status: 'sold', auction_order: 5, is_published: true },
    { id: 'a6', player_id: 'p6', team_id: 't2', playing_category: 'Bowler', base_price: 40000, sold_price: 140000, status: 'sold', auction_order: 6, is_published: true },
    { id: 'a7', player_id: 'p7', team_id: 't3', playing_category: 'All-rounder', base_price: 50000, sold_price: 185000, status: 'sold', auction_order: 7, is_published: true },
    { id: 'a8', player_id: 'p8', team_id: 't4', playing_category: 'Wicketkeeper', base_price: 40000, sold_price: 135000, status: 'sold', auction_order: 8, is_published: true },
    { id: 'a9', player_id: 'p9', team_id: 't3', playing_category: 'Batsman', base_price: 40000, sold_price: 115000, status: 'sold', auction_order: 9, is_published: true },
    { id: 'a10', player_id: 'p10', team_id: 't4', playing_category: 'Bowler', base_price: 35000, sold_price: 95000, status: 'sold', auction_order: 10, is_published: true },
    { id: 'a11', player_id: 'p11', team_id: 't5', playing_category: 'All-rounder', base_price: 50000, sold_price: 220000, status: 'sold', auction_order: 11, is_published: true },
    { id: 'a12', player_id: 'p13', team_id: 't6', playing_category: 'Batsman', base_price: 40000, sold_price: 150000, status: 'sold', auction_order: 12, is_published: true },
    { id: 'a13', player_id: 'p15', team_id: 't7', playing_category: 'All-rounder', base_price: 40000, sold_price: 130000, status: 'sold', auction_order: 13, is_published: true },
    { id: 'a14', player_id: 'p16', team_id: 't8', playing_category: 'Batsman', base_price: 40000, sold_price: 170000, status: 'sold', auction_order: 14, is_published: true },
    { id: 'a15', player_id: 'p17', team_id: 't9', playing_category: 'Bowler', base_price: 35000, sold_price: 110000, status: 'sold', auction_order: 15, is_published: true },
    { id: 'a16', player_id: 'p19', team_id: null, playing_category: 'Batsman', base_price: 30000, sold_price: null, status: 'unsold', auction_order: 16, is_published: true },
  ];

  const matches = [
    {
      id: 'm1', match_number: 1, season: 2026, stage: 'league',
      team_a_id: 't1', team_b_id: 't2', match_date: threeDaysAgo, match_time: '19:30:00',
      venue: 'Tirupati TPL Stadium', status: 'completed', toss_winner_id: 't1', toss_decision: 'bat',
      winner_team_id: 't1', result_summary: '[Demo Result] Tirupati Titans won by 18 runs', win_margin: '18 runs',
      player_of_match_id: 'p1', overs_limit: 20, is_live_enabled: false, is_verified: true,
    },
    {
      id: 'm2', match_number: 2, season: 2026, stage: 'league',
      team_a_id: 't3', team_b_id: 't4', match_date: twoDaysAgo, match_time: '15:30:00',
      venue: 'Chandragiri Ground', status: 'completed', toss_winner_id: 't3', toss_decision: 'bat',
      winner_team_id: 't3', result_summary: '[Demo Result] Chandragiri Chargers won by 24 runs', win_margin: '24 runs',
      player_of_match_id: 'p7', overs_limit: 20, is_live_enabled: false, is_verified: true,
    },
    {
      id: 'm3', match_number: 3, season: 2026, stage: 'league',
      team_a_id: 't5', team_b_id: 't6', match_date: yesterday, match_time: '19:30:00',
      venue: 'Tirupati TPL Stadium', status: 'completed', toss_winner_id: 't6', toss_decision: 'bat',
      winner_team_id: 't5', result_summary: '[Demo Result] Swarnamukhi Super Kings won by 6 wickets', win_margin: '6 wickets',
      player_of_match_id: 'p11', overs_limit: 20, is_live_enabled: false, is_verified: true,
    },
    {
      id: 'm4', match_number: 4, season: 2026, stage: 'league',
      team_a_id: 't1', team_b_id: 't3', match_date: inTwoDays, match_time: '19:30:00',
      venue: 'Tirupati TPL Stadium', status: 'upcoming', overs_limit: 20, is_live_enabled: false, is_verified: false,
    },
    {
      id: 'm5', match_number: 5, season: 2026, stage: 'league',
      team_a_id: 't7', team_b_id: 't8', match_date: inFourDays, match_time: '15:30:00',
      venue: 'Rayalaseema Oval', status: 'upcoming', overs_limit: 20, is_live_enabled: false, is_verified: false,
    },
    {
      id: 'm6', match_number: 6, season: 2026, stage: 'league',
      team_a_id: 't9', team_b_id: 't10', match_date: inFourDays, match_time: '19:30:00',
      venue: 'Tirupati TPL Stadium', status: 'upcoming', overs_limit: 20, is_live_enabled: false, is_verified: false,
    },
  ];

  const innings = [
    {
      id: 'i1', match_id: 'm1', innings_number: 1, batting_team_id: 't1', bowling_team_id: 't2',
      total_runs: 178, wickets_lost: 5, overs_bowled: 20.0, balls_bowled: 120,
      extras_byes: 2, extras_leg_byes: 0, extras_wides: 6, extras_no_balls: 0, extras_penalty: 0,
      fall_of_wickets: [{ wicket: 1, score: 68, over: '7.4', batter: 'Sai Kiran (Demo)' }],
      partnerships: [{ batters: 'Rohan Reddy & Sai Kiran', runs: 68, balls: 46 }],
      is_completed: true,
    },
    {
      id: 'i2', match_id: 'm1', innings_number: 2, batting_team_id: 't2', bowling_team_id: 't1',
      total_runs: 160, wickets_lost: 8, overs_bowled: 20.0, balls_bowled: 120,
      extras_byes: 0, extras_leg_byes: 3, extras_wides: 4, extras_no_balls: 0, extras_penalty: 0,
      fall_of_wickets: [{ wicket: 1, score: 42, over: '5.2', batter: 'Pranav Teja (Demo)' }],
      partnerships: [{ batters: 'Aditya Varma & Pranav Teja', runs: 42, balls: 32 }],
      is_completed: true,
    },
    {
      id: 'i3', match_id: 'm2', innings_number: 1, batting_team_id: 't3', bowling_team_id: 't4',
      total_runs: 186, wickets_lost: 4, overs_bowled: 20.0, balls_bowled: 120,
      extras_byes: 1, extras_leg_byes: 2, extras_wides: 5, extras_no_balls: 1, extras_penalty: 0,
      fall_of_wickets: [{ wicket: 1, score: 74, over: '8.1', batter: 'Nikhil Chowdary (Demo)' }],
      partnerships: [{ batters: 'Nikhil Chowdary & Manoj Kumar', runs: 74, balls: 49 }],
      is_completed: true,
    },
    {
      id: 'i4', match_id: 'm2', innings_number: 2, batting_team_id: 't4', bowling_team_id: 't3',
      total_runs: 162, wickets_lost: 7, overs_bowled: 20.0, balls_bowled: 120,
      extras_byes: 0, extras_leg_byes: 2, extras_wides: 6, extras_no_balls: 0, extras_penalty: 0,
      fall_of_wickets: [{ wicket: 1, score: 39, over: '4.5', batter: 'Tarun Sharma (Demo)' }],
      partnerships: [{ batters: 'Tarun Sharma & Karthikeya Goud', runs: 39, balls: 29 }],
      is_completed: true,
    },
    {
      id: 'i5', match_id: 'm3', innings_number: 1, batting_team_id: 't6', bowling_team_id: 't5',
      total_runs: 152, wickets_lost: 7, overs_bowled: 20.0, balls_bowled: 120,
      extras_byes: 0, extras_leg_byes: 1, extras_wides: 4, extras_no_balls: 0, extras_penalty: 0,
      fall_of_wickets: [{ wicket: 1, score: 54, over: '6.3', batter: 'Lokesh Babu (Demo)' }],
      partnerships: [{ batters: 'Lokesh Babu & Yashwanth Sai', runs: 54, balls: 39 }],
      is_completed: true,
    },
    {
      id: 'i6', match_id: 'm3', innings_number: 2, batting_team_id: 't5', bowling_team_id: 't6',
      total_runs: 155, wickets_lost: 4, overs_bowled: 18.2, balls_bowled: 110,
      extras_byes: 1, extras_leg_byes: 0, extras_wides: 3, extras_no_balls: 1, extras_penalty: 0,
      fall_of_wickets: [],
      partnerships: [{ batters: 'Sandeep Raju & Chaitanya Krishna', runs: 64, balls: 42 }],
      is_completed: true,
    },
  ];

  const batting_scorecards = [
    { id: 'b1', innings_id: 'i1', match_id: 'm1', player_id: 'p1', batting_position: 1, runs: 74, balls: 44, fours: 7, sixes: 4, dismissal_type: 'not_out', dismissal_text: 'not out', is_not_out: true },
    { id: 'b2', innings_id: 'i1', match_id: 'm1', player_id: 'p2', batting_position: 2, runs: 42, balls: 29, fours: 4, sixes: 2, dismissal_type: 'caught', dismissal_text: 'c Aditya Varma b Harsha Vardhan', is_not_out: false },
    { id: 'b3', innings_id: 'i2', match_id: 'm1', player_id: 'p4', batting_position: 1, runs: 56, balls: 38, fours: 6, sixes: 2, dismissal_type: 'bowled', dismissal_text: 'b Vikram Naidu', is_not_out: false },
    { id: 'b4', innings_id: 'i2', match_id: 'm1', player_id: 'p5', batting_position: 2, runs: 31, balls: 24, fours: 3, sixes: 1, dismissal_type: 'caught', dismissal_text: 'c Rohan Reddy b Sai Kiran', is_not_out: false },
    { id: 'b5', innings_id: 'i3', match_id: 'm2', player_id: 'p9', batting_position: 1, runs: 61, balls: 39, fours: 6, sixes: 3, dismissal_type: 'caught', dismissal_text: 'c Tarun Sharma b Karthikeya Goud', is_not_out: false },
    { id: 'b6', innings_id: 'i3', match_id: 'm2', player_id: 'p7', batting_position: 2, runs: 68, balls: 34, fours: 5, sixes: 5, dismissal_type: 'not_out', dismissal_text: 'not out', is_not_out: true },
    { id: 'b7', innings_id: 'i4', match_id: 'm2', player_id: 'p8', batting_position: 1, runs: 49, balls: 33, fours: 5, sixes: 2, dismissal_type: 'bowled', dismissal_text: 'b Manoj Kumar', is_not_out: false },
    { id: 'b8', innings_id: 'i5', match_id: 'm3', player_id: 'p13', batting_position: 1, runs: 52, balls: 36, fours: 6, sixes: 2, dismissal_type: 'caught', dismissal_text: 'c Sandeep Raju b Chaitanya Krishna', is_not_out: false },
    { id: 'b9', innings_id: 'i5', match_id: 'm3', player_id: 'p14', batting_position: 2, runs: 38, balls: 28, fours: 4, sixes: 1, dismissal_type: 'not_out', dismissal_text: 'not out', is_not_out: true },
    { id: 'b10', innings_id: 'i6', match_id: 'm3', player_id: 'p11', batting_position: 1, runs: 71, balls: 41, fours: 7, sixes: 4, dismissal_type: 'not_out', dismissal_text: 'not out', is_not_out: true },
  ];

  const bowling_scorecards = [
    { id: 'bw1', innings_id: 'i1', match_id: 'm1', player_id: 'p6', bowling_order: 1, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 32, wickets: 2, wides: 1, no_balls: 0 },
    { id: 'bw2', innings_id: 'i2', match_id: 'm1', player_id: 'p3', bowling_order: 1, overs_decimal: 4.0, balls_bowled: 24, maidens: 1, runs_conceded: 24, wickets: 3, wides: 1, no_balls: 0 },
    { id: 'bw3', innings_id: 'i2', match_id: 'm1', player_id: 'p2', bowling_order: 2, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 29, wickets: 2, wides: 0, no_balls: 0 },
    { id: 'bw4', innings_id: 'i3', match_id: 'm2', player_id: 'p10', bowling_order: 1, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 31, wickets: 2, wides: 2, no_balls: 0 },
    { id: 'bw5', innings_id: 'i4', match_id: 'm2', player_id: 'p7', bowling_order: 1, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 26, wickets: 3, wides: 0, no_balls: 0 },
    { id: 'bw6', innings_id: 'i5', match_id: 'm3', player_id: 'p12', bowling_order: 1, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 22, wickets: 3, wides: 1, no_balls: 0 },
    { id: 'bw7', innings_id: 'i5', match_id: 'm3', player_id: 'p11', bowling_order: 2, overs_decimal: 4.0, balls_bowled: 24, maidens: 0, runs_conceded: 28, wickets: 2, wides: 0, no_balls: 0 },
  ];

  const fielding_statistics = [
    { id: 'f1', match_id: 'm1', innings_id: 'i2', player_id: 'p1', catches: 2, run_outs: 0, stumpings: 0 },
    { id: 'f2', match_id: 'm1', innings_id: 'i1', player_id: 'p4', catches: 1, run_outs: 0, stumpings: 1 },
    { id: 'f3', match_id: 'm2', innings_id: 'i3', player_id: 'p8', catches: 2, run_outs: 1, stumpings: 0 },
    { id: 'f4', match_id: 'm3', innings_id: 'i5', player_id: 'p11', catches: 1, run_outs: 0, stumpings: 0 },
  ];

  const announcements = [
    { id: 'an1', title: '[Demo] TPL 2026 Player Registrations Open', body: 'Eligible cricketers can apply online via the Player Registration Portal. Guardian consent required under 18.', category: 'Registration', priority: 1, is_pinned: true, is_published: true, published_at: yesterday },
    { id: 'an2', title: '[Demo] Auction Results Portal Live', body: 'Review team-wise franchise acquisitions, base prices, and final squads in the Auction Results centre.', category: 'Auction', priority: 2, is_pinned: false, is_published: true, published_at: yesterday },
    { id: 'an3', title: '[Demo] Updated Match Schedule Published', body: 'Check the Fixtures page for League Stage venues and evening floodlight timings.', category: 'Match', priority: 3, is_pinned: false, is_published: true, published_at: twoDaysAgo },
  ];

  const news = [
    { id: 'n1', title: '[Demo] Tirupati Premier League Unveils 10-Team T20 Championship', slug: 'tpl-unveils-10-team-t20-championship-demo', excerpt: 'Sample announcement introducing the 10-franchise Tirupati Premier League T20 structure.', content: 'This is a clearly labelled demonstration article illustrating how TPL Media Desk news stories are displayed. Connect Supabase to manage live official news from the Admin Dashboard.', category: 'Tournament', author_name: 'TPL Media Desk (Demo)', is_featured: true, is_published: true, published_at: threeDaysAgo },
    { id: 'n2', title: '[Demo] Titans Register 18-Run Win in Opening Sample Match', slug: 'titans-win-opening-sample-match-demo', excerpt: 'Rohan Reddy (74*) and Vikram Naidu (3/24) power Tirupati Titans (Demo) to an opening win.', content: 'Rohan Reddy (Demo) scored an unbeaten 74 off 44 balls to guide Tirupati Titans (Demo) to 178/5 before Vikram Naidu claimed 3/24 in a clinical bowling display.', category: 'Match Report', author_name: 'TPL Media Desk (Demo)', is_featured: false, is_published: true, published_at: twoDaysAgo },
    { id: 'n3', title: '[Demo] Chargers & Super Kings Claim Crucial Early Points', slug: 'chargers-super-kings-claim-points-demo', excerpt: 'All-rounders Manoj Kumar and Sandeep Raju shine with bat and ball in sample league clashes.', content: 'Manoj Kumar smashed 68* and picked up 3 wickets for Chandragiri Chargers (Demo), while Sandeep Raju hit 71* to steer Swarnamukhi Super Kings (Demo) home with 10 balls to spare.', category: 'Match Report', author_name: 'TPL Media Desk (Demo)', is_featured: false, is_published: true, published_at: yesterday },
  ];

  const sponsors = [
    { id: 's1', name: 'Tirupati Sports Infrastructure (Demo)', tier: 'title', description: 'Sample Title Sponsor placeholder.', website_url: 'https://example.com', sort_order: 1, is_active: true },
    { id: 's2', name: 'Rayalaseema Athletics (Demo)', tier: 'associate', description: 'Sample Associate Sponsor placeholder.', website_url: 'https://example.com', sort_order: 2, is_active: true },
    { id: 's3', name: 'Seshachalam Apparel (Demo)', tier: 'official_partner', description: 'Sample Official Kit Partner placeholder.', website_url: 'https://example.com', sort_order: 3, is_active: true },
    { id: 's4', name: 'Tirupati Hydration Co. (Demo)', tier: 'team', description: 'Sample Team Hydration Partner placeholder.', website_url: 'https://example.com', sort_order: 4, is_active: true },
  ];

  const gallery = [
    { id: 'g1', title: 'TPL Championship Floodlit Arena (Demo)', category: 'Tournament', media_type: 'image', media_url: '', caption: 'Sample gallery entry — upload official tournament photographs via Admin Dashboard.', is_published: true, sort_order: 1 },
    { id: 'g2', title: 'Franchise Captains Trophy Launch (Demo)', category: 'Teams', media_type: 'image', media_url: '', caption: 'Sample gallery entry for the 10 TPL franchise captains.', is_published: true, sort_order: 2 },
    { id: 'g3', title: 'Auction Results Briefing (Demo)', category: 'Auction', media_type: 'image', media_url: '', caption: 'Sample auction table photography placeholder.', is_published: true, sort_order: 3 },
  ];

  const settings = {
    id: 1,
    tournament_name: 'Tirupati Premier League',
    short_name: 'TPL',
    tagline: 'THE BATTLE BEGINS',
    season_year: 2026,
    start_datetime: futureDate,
    venue_name: 'Tirupati TPL Cricket Stadium',
    venue_city: 'Tirupati, Andhra Pradesh',
    team_count: 10,
    overs_per_innings: 20,
    points_win: 2,
    points_loss: 0,
    points_no_result: 1,
    playoff_spots: 4,
    registration_open: true,
    live_scoring_enabled: false,
    maintenance_mode: false,
    maintenance_message: 'Scheduled maintenance in progress.',
    about_content: {
      introduction: 'The Tirupati Premier League (TPL) is a premier T20 cricket tournament uniting talented cricketers across Tirupati and neighboring districts in a competitive, broadcast-grade franchise format.',
      vision: 'To build a transparent, merit-driven cricket ecosystem that discovers grassroots talent and delivers thrilling T20 cricket.',
      mission: 'Provide professional infrastructure, fair player selection, verified scoring, and structured franchise competition across 10 teams.',
      objectives: [
        'Promote competitive T20 cricket in Tirupati and across Andhra Pradesh.',
        'Provide a structured franchise pathway for emerging district and state players.',
        'Ensure integrity in player registration, auction reporting, and match scoring.',
      ],
      history: 'Established to elevate regional T20 cricket in Tirupati, TPL brings together 10 franchises in an annual championship.',
      format: '10 franchises compete in the league stage followed by Playoffs (Qualifier 1, Eliminator, Qualifier 2) and the Grand Final.',
      playing_conditions: 'Standard 20-overs-per-side T20 rules apply, including powerplay restrictions (overs 1-6) and Super Over tie-breakers.',
      rules: 'All participants must adhere to the TPL Code of Conduct, age verification standards, and fair play charter.',
      eligibility: 'Open to eligible cricketers aged 10-65 (guardian consent mandatory for under-18 applicants).',
      committee: [
        { role: 'League Commissioner', name: 'To Be Announced by TPL Committee' },
        { role: 'Tournament Director', name: 'To Be Announced by TPL Committee' },
        { role: 'Head of Cricket Operations', name: 'To Be Announced by TPL Committee' },
      ],
      ground_info: 'Matches are hosted at designated turf-wicket cricket grounds in Tirupati.',
    },
    official_documents: [],
    contact_info: {
      email: 'contact@tirupatipremierleague.example',
      phone: '+91 00000 00000 (Placeholder)',
      address: 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
      social: { instagram: '', youtube: '', twitter: '', facebook: '' },
      faqs: [
        { q: 'How do I register as a player?', a: 'Complete the Player Registration Portal at /register and securely save your Registration ID and Verification Code.' },
        { q: 'How do I track my application?', a: 'Visit /register/status and enter your Registration ID, Verification Code, and Date of Birth.' },
        { q: 'Does TPL have live online bidding?', a: 'No. TPL publishes official auction results, base/sold prices, and final team squads.' },
      ],
    },
  };

  return {
    teams,
    players,
    auction_results,
    matches,
    innings,
    batting_scorecards,
    bowling_scorecards,
    fielding_statistics,
    announcements,
    news,
    sponsors,
    gallery,
    contact_messages: [],
    audit_logs: [],
    settings,
  };
}

export function getDemoDb() {
  try {
    const raw = localStorage.getItem(DEMO_DATA_KEY);
    if (raw) return JSON.parse(raw);
  } catch {
    // ignore
  }
  const initial = createInitialDemoData();
  saveDemoDb(initial);
  return initial;
}

export function saveDemoDb(data) {
  try {
    localStorage.setItem(DEMO_DATA_KEY, JSON.stringify(data));
  } catch {
    // ignore
  }
}

export function resetDemoDb() {
  const fresh = createInitialDemoData();
  saveDemoDb(fresh);
  return fresh;
}
