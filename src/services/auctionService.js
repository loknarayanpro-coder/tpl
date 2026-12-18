import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { NDSPORT_AUCTION_URL } from '../db/season1Data';
import { sanitizeExternalUrl } from '../utils/validators';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

function sortByHighestBidDesc(a, b) {
  const soldDiff = (b.status === 'sold' ? 1 : 0) - (a.status === 'sold' ? 1 : 0);
  if (soldDiff !== 0) return soldDiff;
  const priceDiff = Number(b.sold_price || b.base_price || 0) - Number(a.sold_price || a.base_price || 0);
  if (priceDiff !== 0) return priceDiff;
  return (a.player?.full_name || '').localeCompare(b.player?.full_name || '');
}

export async function getAuctionResults({ includeUnpublished = false } = {}) {
  return cachedFetch(`auction:results:${includeUnpublished}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) {
        return { results: [], summary: { totalRegistered: 0, shortlisted: 0, sold: 0, unsold: 0 } };
      }
      const db = getDemoDb();
      const playerMap = Object.fromEntries(db.players.map((p) => [p.id, p]));
      const teamMap = Object.fromEntries(db.teams.map((t) => [t.id, t]));
      const rows = (includeUnpublished ? db.auction_results : db.auction_results.filter((a) => a.is_published))
        .map((a) => ({
          ...a,
          player: playerMap[a.player_id] || null,
          team: teamMap[a.team_id] || null,
          external_url: sanitizeExternalUrl(a.external_url || a.notes) || NDSPORT_AUCTION_URL,
        }))
        .filter((a) => a.player)
        .sort(sortByHighestBidDesc);

      return {
        results: rows,
        summary: {
          totalRegistered: db.players.length,
          shortlisted: rows.filter((r) => r.status === 'shortlisted').length + rows.filter((r) => r.status !== 'shortlisted').length,
          sold: rows.filter((r) => r.status === 'sold').length,
          unsold: rows.filter((r) => r.status === 'unsold').length,
        },
      };
    }

    let query = supabase
      .from('auction_results')
      .select('*, team:teams(*)')
      .order('auction_order', { ascending: true, nullsFirst: false });

    if (!includeUnpublished) {
      query = query.eq('is_published', true);
    }

    const playersSource = includeUnpublished
      ? supabase.from('players').select('id, full_name, player_code, playing_role, photo_path, district, current_team_id')
      : supabase.from('v_public_players').select('*');

    const [{ data: rows, error }, { data: pubPlayers }] = await Promise.all([
      query,
      playersSource,
    ]);
    if (error) throw error;

    const pMap = Object.fromEntries((pubPlayers || []).map((p) => [p.id, p]));
    const enriched = (rows || [])
      .map((r) => ({
        ...r,
        player: pMap[r.player_id] || null,
        external_url: sanitizeExternalUrl(r.notes) || NDSPORT_AUCTION_URL,
      }))
      .sort(sortByHighestBidDesc);

    return {
      results: enriched,
      summary: {
        totalRegistered: (pubPlayers || []).length,
        shortlisted: enriched.length,
        sold: enriched.filter((r) => r.status === 'sold').length,
        unsold: enriched.filter((r) => r.status === 'unsold').length,
      },
    };
  });
}

export async function getAuctionResultByPlayerId(playerId) {
  if (!playerId) return null;
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return null;
    const db = getDemoDb();
    const row = db.auction_results.find((a) => a.player_id === playerId && a.is_published);
    if (!row) return null;
    const team = db.teams.find((t) => t.id === row.team_id) || null;
    return { ...row, team, external_url: sanitizeExternalUrl(row.external_url || row.notes) || NDSPORT_AUCTION_URL };
  }

  const { data, error } = await supabase
    .from('auction_results')
    .select('*, team:teams(*)')
    .eq('player_id', playerId)
    .eq('is_published', true)
    .maybeSingle();

  if (error || !data) return null;
  return {
    ...data,
    external_url: sanitizeExternalUrl(data.notes) || NDSPORT_AUCTION_URL,
  };
}

export async function saveAuctionEntry(entry) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (entry.id) {
      db.auction_results = db.auction_results.map((a) => (a.id === entry.id ? { ...a, ...entry } : a));
    } else {
      db.auction_results.push({ ...entry, id: `a-${Date.now()}` });
    }
    if (entry.status === 'sold' && entry.team_id) {
      db.players = db.players.map((p) => (p.id === entry.player_id ? { ...p, current_team_id: entry.team_id } : p));
    }
    saveDemoDb(db);
    return entry;
  }

  const clean = {
    player_id: entry.player_id,
    team_id: entry.status === 'sold' ? entry.team_id || null : null,
    season: Number(entry.season || 2026),
    playing_category: entry.playing_category,
    base_price: Number(entry.base_price || 0),
    sold_price: entry.status === 'sold' ? Number(entry.sold_price || 0) : null,
    status: entry.status,
    auction_order: entry.auction_order ? Number(entry.auction_order) : null,
    is_published: Boolean(entry.is_published),
    notes: entry.notes || null,
  };

  if (entry.id) {
    const { data, error } = await supabase.from('auction_results').update(clean).eq('id', entry.id).select().single();
    if (error) throw error;
    if (clean.status === 'sold' && clean.team_id) {
      await supabase.from('players').update({ current_team_id: clean.team_id }).eq('id', clean.player_id);
    } else {
      await supabase.from('players').update({ current_team_id: null }).eq('id', clean.player_id);
    }
    invalidateCache('auction:', 'teams:', 'players:', 'admin:');
    return data;
  }

  const { data, error } = await supabase.from('auction_results').upsert(clean, { onConflict: 'player_id,season' }).select().single();
  if (error) throw error;
  if (clean.status === 'sold' && clean.team_id) {
    await supabase.from('players').update({ current_team_id: clean.team_id }).eq('id', clean.player_id);
  } else {
    await supabase.from('players').update({ current_team_id: null }).eq('id', clean.player_id);
  }
  invalidateCache('auction:', 'teams:', 'players:', 'admin:');
  return data;
}

export async function deleteAuctionEntry(id) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    const existing = db.auction_results.find((a) => a.id === id);
    db.auction_results = db.auction_results.filter((a) => a.id !== id);
    if (existing?.status === 'sold' && existing.team_id) {
      db.players = db.players.map((p) => (p.id === existing.player_id && p.current_team_id === existing.team_id ? { ...p, current_team_id: null } : p));
    }
    saveDemoDb(db);
    invalidateCache('auction:', 'teams:', 'players:', 'admin:');
    return;
  }
  const { data: existing } = await supabase.from('auction_results').select('player_id, team_id, status').eq('id', id).maybeSingle();
  const { error } = await supabase.from('auction_results').delete().eq('id', id);
  if (error) throw error;
  if (existing?.status === 'sold' && existing.team_id) {
    await supabase.from('players').update({ current_team_id: null }).eq('id', existing.player_id).eq('current_team_id', existing.team_id);
  }
  invalidateCache('auction:', 'teams:', 'players:', 'admin:');
}
