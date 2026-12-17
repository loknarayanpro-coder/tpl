import {
  SEASON1_TEAMS,
  SEASON1_SOLD_PLAYERS_RAW,
  SEASON1_SPONSORS,
  SEASON1_ORGANISERS,
  SEASON1_GALLERY,
  NDSPORT_AUCTION_URL,
  CRICHEROES_TOURNAMENT_URL,
  YOUTUBE_URL,
  INSTAGRAM_URL,
  OFFICIAL_CONTACT_EMAIL,
  OFFICIAL_CONTACT_PHONE,
} from './season1Data';

const DEMO_MODE_KEY = 'tpl_demo_preview_enabled';
const DEMO_DATA_KEY = 'tpl_s2_data_v14';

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
  const futureDate = new Date(Date.now() + 18 * 24 * 60 * 60 * 1000).toISOString();
  const yesterday = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString().slice(0, 10);

  const teams = SEASON1_TEAMS.map((t) => ({
    ...t,
    description: `${t.name} — Official Tirupati Premier League Franchise.`,
    captain_player_id: null,
    vice_captain_player_id: null,
    is_published: true,
  }));

  const players = SEASON1_SOLD_PLAYERS_RAW.map(([uid, name, teamId, soldPrice, role], idx) => {
    const bowlingStyle = role === 'Bowler' ? 'Right-arm medium' : role === 'All-rounder' ? 'Right-arm spin' : 'Not applicable';
    return {
      id: `s1-p-${uid}`,
      registration_code: `TPL-S1-UID-${uid}`,
      tracking_pin: `S1UID${uid}`,
      dob: '2000-01-01',
      player_code: `UID-${uid}`,
      full_name: name,
      city: 'Tirupati',
      district: 'Tirupati',
      state: 'Andhra Pradesh',
      playing_role: role,
      batting_style: 'Right hand',
      bowling_style: bowlingStyle,
      years_experience: 4,
      previous_club: 'TPL Season 1',
      preferred_position: role,
      current_team_id: teamId,
      jersey_number: uid,
      application_status: 'approved',
      is_published: true,
      is_featured: soldPrice >= 15000 || idx < 4,
      external_url: NDSPORT_AUCTION_URL,
      created_at: yesterday,
    };
  });

  const auction_results = SEASON1_SOLD_PLAYERS_RAW.map(([uid, _name, teamId, soldPrice, role], idx) => ({
    id: `s1-auc-${uid}`,
    player_id: `s1-p-${uid}`,
    team_id: teamId,
    playing_category: role,
    base_price: Math.min(500, soldPrice),
    sold_price: soldPrice,
    status: 'sold',
    auction_order: idx + 1,
    is_published: true,
    notes: NDSPORT_AUCTION_URL,
    external_url: NDSPORT_AUCTION_URL,
  }));

  const announcements = [
    {
      id: 'an1',
      title: 'TPL Season 1 — Sold Players Published',
      body: `All ${players.length} sold players across 10 franchises are live in the Player Directory & Auction Results.`,
      category: 'Auction',
      priority: 1,
      is_pinned: true,
      is_published: true,
      published_at: yesterday,
    },
    {
      id: 'an2',
      title: 'Official Announcement Regarding TPL Season 2 Registrations (17-12-2026)',
      body: 'Franchise Registration, Players Registration, and Franchise Agreement guidelines for Tirupati Premier League Season 2 will be commencing very soon. Contact Karthik Mathaiah (+91 9100198100) for enquiries.',
      category: 'Registration',
      priority: 2,
      is_pinned: false,
      is_published: true,
      published_at: yesterday,
    },
  ];

  const news = [
    {
      id: 'n1',
      title: 'Tirupati Premier League Season 1: 10 Franchises & 200 Sold Players Confirmed',
      slug: 'tpl-season-1-sold-players-confirmed',
      excerpt: 'Explore the complete Season 1 franchise rosters and auction results.',
      content: `Tirupati Premier League (TPL) Season 1 features 10 competitive franchises and ${players.length} auctioned players. Visit the Auction Results or Teams pages to explore squads and player profiles.`,
      category: 'Auction',
      author_name: 'TPL Media Desk',
      is_featured: true,
      is_published: true,
      published_at: yesterday,
    },
    {
      id: 'n2',
      title: 'Top Auction Signings Lead TPL Season 1 Squads',
      slug: 'top-auction-signings-tpl-season-1',
      excerpt: 'Sasank Srivats (35,000), Bhaskar Reddy Kotte (35,000), and A Surya (31,000) headline Season 1.',
      content: 'Franchises invested strongly in experienced wicketkeepers and all-rounders ahead of Tirupati Premier League Season 1.',
      category: 'Auction',
      author_name: 'TPL Media Desk',
      is_featured: false,
      is_published: true,
      published_at: yesterday,
    },
    {
      id: 'n3',
      title: 'Official Announcement Regarding TPL Season 2 Registrations',
      slug: 'player-registration-portal-open',
      excerpt: 'TPL Organising Committee announces upcoming Franchise Registration, Players Registration, and Franchise Agreements for Season 2.',
      content: 'Official Announcement Letter (17-12-2026): Tirupati Premier League (TPL) – Season 2 is getting ready to bring another exciting season of competitive cricket to Tirupati District. Franchise Registration, Players Registration, and Franchise Agreements will be commencing very soon. For further enquiries, contact Organizer Karthik Mathaiah (+91 9100198100) or Co-Organizer Vallabha at manatirupaticricketplayers@gmail.com.',
      category: 'Registration',
      author_name: 'TPL Organising Committee',
      is_featured: false,
      is_published: true,
      published_at: yesterday,
    },
    {
      id: 'n4',
      title: '10 Official Franchises Ready for TPL Season 1',
      slug: '10-official-franchises-ready-season-1',
      excerpt: 'Meet all 10 teams competing in the Tirupati Premier League.',
      content: 'Browse each franchise page under /teams to inspect their full roster and category breakdown.',
      category: 'Team',
      author_name: 'TPL Media Desk',
      is_featured: false,
      is_published: true,
      published_at: yesterday,
    },
  ];

  const settings = {
    id: 1,
    tournament_name: 'Tirupati Premier League',
    short_name: 'TPL',
    tagline: 'Mana District • Mana Team • Mana Match',
    season_year: 2027,
    start_datetime: '2027-04-13T12:30:00+05:30',
    venue_name: 'Tirupati TPL Cricket Ground',
    venue_city: 'Tirupati, Andhra Pradesh',
    team_count: 10,
    overs_per_innings: 20,
    points_win: 2,
    points_loss: 0,
    points_no_result: 1,
    playoff_spots: 4,
    registration_open: false,
    live_scoring_enabled: false,
    maintenance_mode: false,
    maintenance_message: 'Scheduled maintenance in progress.',
    about_content: {
      registration_configured: true,
      season2_configured: true,
      caption_configured: true,
      introduction: 'The Tirupati Premier League (TPL) is a franchise-style local cricket tournament centered around Tirupati and surrounding towns, uniting 10 competitive franchises and 200 players in premier T20 action.',
      vision: 'To build a transparent, merit-driven cricket ecosystem that discovers grassroots talent and delivers thrilling T20 cricket.',
      mission: 'Provide professional infrastructure, fair player selection, verified scoring, and structured franchise competition.',
      objectives: [
        'Promote competitive T20 cricket in Tirupati and across Andhra Pradesh.',
        'Provide a structured franchise pathway for emerging district and state players.',
        'Maintain strict integrity in player registration, auction reporting, and match scoring.',
      ],
      history: 'Established to elevate regional T20 cricket in Tirupati, the Tirupati Premier League unites 10 local franchises, officials, and fans across the district.',
      format: '10 Franchises competing across 2 Pools (Pool A & Pool B — 5 teams each), followed by Semi-Finals (A1 vs B2, A2 vs B1) and the Grand Final.',
      playing_conditions: 'Standard 20-overs-per-side T20 rules apply, including powerplay restrictions (overs 1-6).',
      rules: 'All participants must adhere to the TPL Code of Conduct, age verification standards, and fair play charter.',
      eligibility: 'Open to eligible cricketers aged 10-65 (guardian consent mandatory for under-18 applicants).',
      committee: SEASON1_ORGANISERS,
      ground_info: 'Matches are hosted at designated turf-wicket cricket grounds in Tirupati and surrounding districts.',
    },
    official_documents: [],
    contact_info: {
      email: OFFICIAL_CONTACT_EMAIL,
      phone: OFFICIAL_CONTACT_PHONE,
      address: 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
      social: {
        cricheroes: CRICHEROES_TOURNAMENT_URL,
        ndsport: NDSPORT_AUCTION_URL,
        instagram: INSTAGRAM_URL,
        youtube: YOUTUBE_URL,
        twitter: '',
        facebook: '',
      },
      faqs: [
        { q: 'Where can I view individual sold player auction profiles?', a: 'Click any sold player on the Auction Results page or Homepage Auction Updates to open their ND Sport profile.' },
        { q: 'How do I register as a player?', a: 'Complete the Player Registration Portal at /register and save your Registration ID and Verification Code.' },
        { q: 'How do I track my application?', a: 'Visit /register/status and enter your Registration ID, Verification Code, and Date of Birth.' },
      ],
    },
  };

  return {
    teams,
    players,
    auction_results,
    matches: [],
    innings: [],
    batting_scorecards: [],
    bowling_scorecards: [],
    fielding_statistics: [],
    announcements,
    news,
    sponsors: SEASON1_SPONSORS,
    gallery: SEASON1_GALLERY,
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
