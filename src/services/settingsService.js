import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import {
  NDSPORT_AUCTION_URL,
  CRICHEROES_TOURNAMENT_URL,
  YOUTUBE_URL,
  INSTAGRAM_URL,
  OFFICIAL_CONTACT_EMAIL,
  OFFICIAL_CONTACT_PHONE,
  SEASON1_ORGANISERS,
} from '../db/season1Data';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

export const TPL_2027_START_DATETIME = '2027-04-13T12:30:00+05:30';

export const DEFAULT_SETTINGS = {
  id: 1,
  tournament_name: 'Tirupati Premier League',
  short_name: 'TPL',
  tagline: 'Mana District • Mana Team • Mana Match',
  season_year: 2027,
  start_datetime: TPL_2027_START_DATETIME,
  venue_name: 'Tirupati TPL Cricket Stadium',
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
  maintenance_message: 'The Tirupati Premier League portal is undergoing scheduled maintenance.',
  about_content: {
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
    rules: 'All participants must adhere to the TPL Code of Conduct and age verification guidelines.',
    eligibility: 'Open to eligible cricketers aged 10-65 (guardian consent mandatory under 18).',
    committee: SEASON1_ORGANISERS,
    ground_info: 'Matches are hosted at designated turf-wicket cricket grounds in Tirupati.',
  },
  official_documents: [],
  contact_info: {
    email: OFFICIAL_CONTACT_EMAIL,
    phone: OFFICIAL_CONTACT_PHONE,
    address: 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
    social: {
      cricheroes: CRICHEROES_TOURNAMENT_URL,
      ndsport: NDSPORT_AUCTION_URL,
      youtube: YOUTUBE_URL,
      instagram: INSTAGRAM_URL,
      twitter: '',
      facebook: '',
    },
    faqs: [],
  },
};

function isPlaceholderCommittee(list) {
  if (!Array.isArray(list) || list.length === 0) return true;
  const genericNames = new Set([
    'amigos tpl organizing committee',
    'amigos tpl organiser',
    'amigos tpl co-organiser',
    'nd sport',
    'to be announced',
    'to be announced by tpl committee',
  ]);
  return list.every((m) => {
    const lower = String(m?.name || '').trim().toLowerCase();
    const bio = String(m?.bio || '').trim().toLowerCase();
    if (!lower || genericNames.has(lower) || lower.includes('to be announced')) return true;
    if (bio.includes('season 1') || bio.includes('amigos')) return true;
    return false;
  });
}

function enrichContactSettings(row) {
  if (!row) return DEFAULT_SETTINGS;
  const info = row.contact_info || {};
  const about = row.about_content || {};
  const email = info.email && !info.email.includes('.example') ? info.email : OFFICIAL_CONTACT_EMAIL;
  const phone = info.phone && !info.phone.includes('00000') ? info.phone : OFFICIAL_CONTACT_PHONE;
  const rawCommittee = isPlaceholderCommittee(about.committee) ? SEASON1_ORGANISERS : about.committee;
  const committee = (rawCommittee || []).map((member, index) => {
    const lowerName = String(member?.name || '').toLowerCase();
    const roleStr = String(member?.role || '').trim();
    if ((index === 0 || lowerName.includes('karthik')) && !/founder/i.test(roleStr)) {
      return {
        ...member,
        role: 'Founder & Organiser',
        bio: member?.bio || SEASON1_ORGANISERS[0].bio,
      };
    }
    if ((index === 1 || lowerName.includes('vallabha')) && !/co-?founder/i.test(roleStr)) {
      return {
        ...member,
        role: 'Co-Founder & Co-Organiser',
        bio: member?.bio || SEASON1_ORGANISERS[1].bio,
      };
    }
    return member;
  });
  const rawTagline = String(row.tagline || '').trim();
  const captionConfigured = Boolean(about.caption_configured);
  const tagline = !rawTagline || /amigos/i.test(rawTagline) || (!captionConfigured && rawTagline.toUpperCase() === 'THE BATTLE BEGINS')
    ? DEFAULT_SETTINGS.tagline
    : rawTagline;
  const rawIntro = String(about.introduction || '').trim();
  const introduction = !rawIntro || /amigos|season 1/i.test(rawIntro)
    ? DEFAULT_SETTINGS.about_content.introduction
    : rawIntro;
  const rawHistory = String(about.history || '').trim();
  const history = !rawHistory || /amigos|season 1/i.test(rawHistory)
    ? DEFAULT_SETTINGS.about_content.history
    : rawHistory;
  const rawFormat = String(about.format || '').trim();
  const format = /2\s*pools/i.test(rawFormat) ? rawFormat : DEFAULT_SETTINGS.about_content.format;
  const registrationOpen = Boolean(about.registration_configured) ? Boolean(row.registration_open) : false;
  const season2Configured = Boolean(about.season2_configured);
  const seasonYear = season2Configured && row.season_year ? Number(row.season_year) : 2027;
  const startDatetime = season2Configured && row.start_datetime ? row.start_datetime : TPL_2027_START_DATETIME;

  return {
    ...row,
    season_year: seasonYear,
    start_datetime: startDatetime,
    tagline,
    registration_open: registrationOpen,
    about_content: {
      ...about,
      introduction,
      history,
      format,
      committee,
    },
    contact_info: {
      ...info,
      email,
      phone,
      social: {
        cricheroes: CRICHEROES_TOURNAMENT_URL,
        ndsport: NDSPORT_AUCTION_URL,
        youtube: info.social?.youtube || YOUTUBE_URL,
        instagram: info.social?.instagram || INSTAGRAM_URL,
        ...(info.social || {}),
        ...(info.social?.youtube ? {} : { youtube: YOUTUBE_URL }),
        ...(info.social?.instagram ? {} : { instagram: INSTAGRAM_URL }),
      },
    },
  };
}

export async function getTournamentSettings() {
  return cachedFetch('settings:main', async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (isDemoModeActive()) {
        return enrichContactSettings(getDemoDb().settings);
      }
      return DEFAULT_SETTINGS;
    }

    const { data, error } = await supabase
      .from('tournament_settings')
      .select('*')
      .eq('id', 1)
      .maybeSingle();

    if (error) throw error;
    return enrichContactSettings(data);
  });
}

export async function updateTournamentSettings(updates) {
  if (!isSupabaseConfigured || !supabase) {
    if (isDemoModeActive()) {
      const db = getDemoDb();
      db.settings = { ...db.settings, ...updates, updated_at: new Date().toISOString() };
      saveDemoDb(db);
      invalidateCache('settings:');
      return db.settings;
    }
    throw new Error('Supabase is not configured.');
  }

  const { data, error } = await supabase
    .from('tournament_settings')
    .update(updates)
    .eq('id', 1)
    .select()
    .single();

  if (error) throw error;
  await supabase.rpc('log_audit_event', {
    p_action: 'UPDATE_SETTINGS',
    p_entity_table: 'tournament_settings',
    p_entity_id: '1',
    p_details: { keys: Object.keys(updates) },
  });
  invalidateCache('settings:');
  return data;
}
