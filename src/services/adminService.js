import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, isDemoModeActive } from '../db/demoStore';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

export async function getAdminOverviewStats() {
  return cachedFetch('admin:overview', async () => {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) {
      return {
        totalRegistrations: 0,
        pendingApplications: 0,
        approvedPlayers: 0,
        rejectedPlayers: 0,
        teamCount: 0,
        auctionSoldCount: 0,
        upcomingMatches: 0,
        completedMatches: 0,
      };
    }
    const db = getDemoDb();
    return {
      totalRegistrations: db.players.length,
      pendingApplications: db.players.filter((p) => p.application_status === 'pending').length,
      approvedPlayers: db.players.filter((p) => p.application_status === 'approved').length,
      rejectedPlayers: db.players.filter((p) => p.application_status === 'rejected').length,
      teamCount: db.teams.length,
      auctionSoldCount: db.auction_results.filter((a) => a.status === 'sold').length,
      upcomingMatches: db.matches.filter((m) => m.status === 'upcoming').length,
      completedMatches: db.matches.filter((m) => m.status === 'completed').length,
    };
  }

  const [{ data: players }, { data: teams }, { data: auction }, { data: matches }] = await Promise.all([
    supabase.from('players').select('application_status'),
    supabase.from('teams').select('id'),
    supabase.from('auction_results').select('status'),
    supabase.from('matches').select('status'),
  ]);

  return {
    totalRegistrations: (players || []).length,
    pendingApplications: (players || []).filter((p) => p.application_status === 'pending').length,
    approvedPlayers: (players || []).filter((p) => p.application_status === 'approved').length,
    rejectedPlayers: (players || []).filter((p) => p.application_status === 'rejected').length,
    teamCount: (teams || []).length,
    auctionSoldCount: (auction || []).filter((a) => a.status === 'sold').length,
    upcomingMatches: (matches || []).filter((m) => m.status === 'upcoming').length,
    completedMatches: (matches || []).filter((m) => m.status === 'completed').length,
  };
  }, 60000);
}

export async function getUserRolesList() {
  return cachedFetch('admin:roles', async () => {
  if (!isSupabaseConfigured || !supabase) return [];
  const [{ data: profiles }, { data: roles }] = await Promise.all([
    supabase.from('profiles').select('*').order('created_at', { ascending: false }),
    supabase.from('user_roles').select('*'),
  ]);
  return (profiles || []).map((p) => ({
    ...p,
    roles: (roles || []).filter((r) => r.user_id === p.id).map((r) => r.role),
  }));
  }, 60000);
}

export async function assignUserRole(userId, role) {
  if (!isSupabaseConfigured || !supabase) throw new Error('Requires live Supabase connection.');
  const { error } = await supabase.from('user_roles').upsert({ user_id: userId, role }, { onConflict: 'user_id,role' });
  if (error) throw error;
  await supabase.rpc('log_audit_event', {
    p_action: 'ASSIGN_ROLE',
    p_entity_table: 'user_roles',
    p_entity_id: userId,
    p_details: { role },
  });
  invalidateCache('admin:');
}

export async function removeUserRole(userId, role) {
  if (!isSupabaseConfigured || !supabase) throw new Error('Requires live Supabase connection.');
  const { error } = await supabase.from('user_roles').delete().eq('user_id', userId).eq('role', role);
  if (error) throw error;
  invalidateCache('admin:');
}

export async function getAuditLogs() {
  return cachedFetch('admin:audit', async () => {
    if (!isSupabaseConfigured || !supabase) return [];
    const { data, error } = await supabase.from('audit_logs').select('*').order('created_at', { ascending: false }).limit(50);
    if (error) throw error;
    return data || [];
  }, 45000);
}

export async function exportFullTournamentBackup() {
  if (!isSupabaseConfigured || !supabase) {
    return {
      exported_at: new Date().toISOString(),
      source: isDemoModeActive() ? 'demo_local' : 'unconfigured',
      data: isDemoModeActive() ? getDemoDb() : {},
    };
  }

  const tables = [
    'tournament_settings',
    'teams',
    'players',
    'player_documents',
    'team_players',
    'auction_results',
    'matches',
    'innings',
    'batting_scorecards',
    'bowling_scorecards',
    'fielding_statistics',
    'points_table',
    'announcements',
    'news',
    'gallery',
    'sponsors',
    'contact_messages',
    'audit_logs',
  ];

  const entries = await Promise.all(
    tables.map(async (tbl) => {
      const { data, error } = await supabase.from(tbl).select('*');
      return [tbl, error ? { error: error.message } : (data || [])];
    })
  );

  return {
    exported_at: new Date().toISOString(),
    source: 'supabase_live',
    data: Object.fromEntries(entries),
  };
}
