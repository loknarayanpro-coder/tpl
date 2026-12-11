import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';

export const DEFAULT_SETTINGS = {
  id: 1,
  tournament_name: 'Tirupati Premier League',
  short_name: 'TPL',
  tagline: 'THE BATTLE BEGINS',
  season_year: 2026,
  start_datetime: null,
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
  maintenance_message: 'The Tirupati Premier League portal is undergoing scheduled maintenance.',
  about_content: {
    introduction: 'The Tirupati Premier League (TPL) is a premier T20 cricket tournament bringing together 10 franchises across Tirupati and surrounding districts.',
    vision: 'To build a transparent, merit-driven cricket ecosystem that discovers grassroots talent and delivers thrilling T20 cricket.',
    mission: 'Provide professional infrastructure, fair player selection, verified scoring, and structured franchise competition.',
    objectives: [
      'Promote competitive T20 cricket in Tirupati and across Andhra Pradesh.',
      'Provide a structured franchise pathway for emerging district and state players.',
      'Maintain strict integrity in player registration, auction reporting, and match scoring.',
    ],
    history: 'Established to elevate regional T20 cricket in Tirupati, TPL unites franchises, officials, and fans.',
    format: '10 franchises compete in the league stage followed by Playoffs and the Grand Final.',
    playing_conditions: 'Standard 20-overs-per-side T20 rules apply, including powerplay restrictions (overs 1-6).',
    rules: 'All participants must adhere to the TPL Code of Conduct and age verification guidelines.',
    eligibility: 'Open to eligible cricketers aged 10-65 (guardian consent mandatory under 18).',
    committee: [],
    ground_info: 'Matches are hosted at designated turf-wicket cricket grounds in Tirupati.',
  },
  official_documents: [],
  contact_info: {
    email: 'contact@tirupatipremierleague.example',
    phone: '+91 00000 00000 (Official Placeholder)',
    address: 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
    social: { instagram: '', youtube: '', twitter: '', facebook: '' },
    faqs: [],
  },
};

export async function getTournamentSettings() {
  if (!isSupabaseConfigured || !supabase) {
    if (isDemoModeActive()) {
      return getDemoDb().settings;
    }
    return DEFAULT_SETTINGS;
  }

  const { data, error } = await supabase
    .from('tournament_settings')
    .select('*')
    .eq('id', 1)
    .maybeSingle();

  if (error) throw error;
  return data || DEFAULT_SETTINGS;
}

export async function updateTournamentSettings(updates) {
  if (!isSupabaseConfigured || !supabase) {
    if (isDemoModeActive()) {
      const db = getDemoDb();
      db.settings = { ...db.settings, ...updates, updated_at: new Date().toISOString() };
      saveDemoDb(db);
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
  return data;
}
