import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { resolveTeamLogoUrl } from '../db/season1Data';
import { slugify } from '../utils/formatters';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

export async function getTeams({ includeUnpublished = false } = {}) {
  return cachedFetch(`teams:list:${includeUnpublished}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const db = getDemoDb();
      const list = includeUnpublished ? db.teams : db.teams.filter((t) => t.is_published);
      return list.map((team) => {
        const squad = db.players.filter((p) => p.current_team_id === team.id && p.application_status === 'approved');
        const captain = squad.find((p) => p.id === team.captain_player_id);
        return {
          ...team,
          squad_count: squad.length,
          captain_name: captain?.full_name || null,
        };
      });
    }

    let query = supabase.from('teams').select('*').order('name');
    if (!includeUnpublished) query = query.eq('is_published', true);

    const [{ data: teams, error }, { data: pubPlayers, error: pErr }] = await Promise.all([
      query,
      supabase.from('v_public_players').select('id, full_name, current_team_id'),
    ]);
    if (error) throw error;
    if (pErr) throw pErr;

    const countMap = {};
    const nameMap = {};
    for (const p of pubPlayers || []) {
      nameMap[p.id] = p.full_name;
      if (p.current_team_id) countMap[p.current_team_id] = (countMap[p.current_team_id] || 0) + 1;
    }

    return (teams || []).map((t) => ({
      ...t,
      logo_url: resolveTeamLogoUrl({ logoUrl: t.logo_url, slug: t.slug, shortCode: t.short_code }),
      squad_count: countMap[t.id] || 0,
      captain_name: nameMap[t.captain_player_id] || null,
    }));
  });
}

export async function getTeamDetailBySlug(slug) {
  return cachedFetch(`teams:detail:${slug}`, async () => {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return null;
    const db = getDemoDb();
    const team = db.teams.find((t) => t.slug === slug);
    if (!team) return null;
    const aucMap = Object.fromEntries(
      (db.auction_results || [])
        .filter((a) => a.is_published && a.status === 'sold')
        .map((a) => [a.player_id, Number(a.sold_price || 0)])
    );
    const squad = db.players
      .filter((p) => p.current_team_id === team.id && p.application_status === 'approved' && p.is_published)
      .map((p) => ({
        ...p,
        sold_price: aucMap[p.id] || 0,
        team_name: team.name,
        team_short_code: team.short_code,
        team_primary_color: team.primary_color,
      }))
      .sort((a, b) => (b.sold_price - a.sold_price) || a.full_name.localeCompare(b.full_name));
    const matches = db.matches
      .filter((m) => m.team_a_id === team.id || m.team_b_id === team.id)
      .map((m) => ({
        ...m,
        team_a: db.teams.find((t) => t.id === m.team_a_id),
        team_b: db.teams.find((t) => t.id === m.team_b_id),
      }));
    return { team, squad, matches };
  }

  const { data: team, error } = await supabase.from('teams').select('*').eq('slug', slug).maybeSingle();
  if (error) throw error;
  if (!team) return null;

  const [squadRes, matchesRes, aucRes] = await Promise.all([
    supabase.from('v_public_players').select('*').eq('current_team_id', team.id).order('full_name'),
    supabase
      .from('matches')
      .select('*, team_a:teams!matches_team_a_id_fkey(*), team_b:teams!matches_team_b_id_fkey(*)')
      .or(`team_a_id.eq.${team.id},team_b_id.eq.${team.id}`)
      .order('match_date', { ascending: true }),
    supabase
      .from('auction_results')
      .select('player_id, sold_price, status')
      .eq('team_id', team.id)
      .eq('is_published', true),
  ]);
  const subErr = squadRes.error || matchesRes.error || aucRes.error;
  if (subErr) throw subErr;
  const squad = squadRes.data;
  const matches = matchesRes.data;
  const aucRows = aucRes.data;

  const aucMap = Object.fromEntries(
    (aucRows || [])
      .filter((a) => a.status === 'sold')
      .map((a) => [a.player_id, Number(a.sold_price || 0)])
  );
  const sortedSquad = (squad || [])
    .map((p) => ({ ...p, sold_price: aucMap[p.id] || 0 }))
    .sort((a, b) => (b.sold_price - a.sold_price) || a.full_name.localeCompare(b.full_name));

  return {
    team: {
      ...team,
      logo_url: resolveTeamLogoUrl({ logoUrl: team.logo_url, slug: team.slug, shortCode: team.short_code }),
    },
    squad: sortedSquad,
    matches: matches || [],
  };
  });
}

export async function saveTeam(teamData) {
  const payload = {
    ...teamData,
    slug: teamData.slug || slugify(teamData.name),
    short_code: String(teamData.short_code || '').toUpperCase(),
  };

  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (payload.id) {
      db.teams = db.teams.map((t) => (t.id === payload.id ? { ...t, ...payload } : t));
      saveDemoDb(db);
      invalidateCache('teams:', 'admin:');
      return db.teams.find((t) => t.id === payload.id);
    }
    const created = { ...payload, id: `t-${Date.now()}`, is_published: payload.is_published ?? true };
    db.teams.push(created);
    saveDemoDb(db);
    invalidateCache('teams:', 'admin:');
    return created;
  }

  if (payload.id) {
    const { id, squad_count, captain_name, ...clean } = payload;
    const { data, error } = await supabase.from('teams').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('teams:', 'admin:');
    return data;
  }

  const { squad_count, captain_name, ...clean } = payload;
  const { data, error } = await supabase.from('teams').insert(clean).select().single();
  if (error) throw error;
  invalidateCache('teams:', 'admin:');
  return data;
}

export async function deleteTeam(teamId) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.teams = db.teams.filter((t) => t.id !== teamId);
    saveDemoDb(db);
    invalidateCache('teams:', 'admin:');
    return;
  }
  const { error } = await supabase.from('teams').delete().eq('id', teamId);
  if (error) throw error;
  invalidateCache('teams:', 'admin:');
}
