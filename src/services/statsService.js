import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, isDemoModeActive } from '../db/demoStore';
import { resolveTeamLogoUrl, SEASON1_TEAMS, SEASON1_POINTS_TABLE } from '../db/season1Data';
import { calcNetRunRate, ballsToOversString } from '../utils/cricketMath';
import { cachedFetch } from '../utils/fastCache';

function mapSeason1Standings(teamsSource = []) {
  const byCode = new Map(
    (teamsSource.length > 0 ? teamsSource : SEASON1_TEAMS).map((t) => [
      String(t.short_code || '').toUpperCase(),
      {
        ...t,
        logo_url: resolveTeamLogoUrl({ logoUrl: t.logo_url, slug: t.slug, shortCode: t.short_code }),
      },
    ])
  );
  return SEASON1_POINTS_TABLE.map((row) => ({
    ...row,
    team: byCode.get(row.short_code) || SEASON1_TEAMS.find((t) => t.short_code === row.short_code) || {},
  }));
}

export async function getPointsTable(season = 2026) {
  return cachedFetch(`points:${season}`, async () => {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return [];
    const db = getDemoDb();
    const { settings } = db;
    const leagueMatches = db.matches.filter(
      (m) => m.is_verified && ['league', 'group_a', 'group_b'].includes(m.stage) && ['completed', 'no_result'].includes(m.status)
    );
    if (leagueMatches.length === 0) {
      return mapSeason1Standings(db.teams);
    }

    const rows = db.teams.filter((t) => t.is_published).map((team) => {
      const teamMatches = leagueMatches.filter((m) => m.team_a_id === team.id || m.team_b_id === team.id);
      const played = teamMatches.length;
      const won = teamMatches.filter((m) => m.status === 'completed' && m.winner_team_id === team.id).length;
      const lost = teamMatches.filter((m) => m.status === 'completed' && m.winner_team_id && m.winner_team_id !== team.id).length;
      const nr = teamMatches.filter((m) => m.status === 'no_result' || !m.winner_team_id).length;
      const pts = won * settings.points_win + lost * settings.points_loss + nr * settings.points_no_result;

      let runsFor = 0;
      let ballsFaced = 0;
      let runsAgainst = 0;
      let ballsBowled = 0;

      for (const m of teamMatches.filter((x) => x.status === 'completed')) {
        const matchInns = db.innings.filter((i) => i.match_id === m.id);
        for (const inn of matchInns) {
          const effBalls = inn.wickets_lost >= 10 ? (m.overs_limit || 20) * 6 : inn.balls_bowled;
          if (inn.batting_team_id === team.id) {
            runsFor += inn.total_runs;
            ballsFaced += effBalls;
          } else if (inn.bowling_team_id === team.id) {
            runsAgainst += inn.total_runs;
            ballsBowled += effBalls;
          }
        }
      }

      const nrr = calcNetRunRate({ runsFor, ballsFaced, runsAgainst, ballsBowled });
      return {
        team_id: team.id,
        team,
        matches_played: played,
        won,
        lost,
        no_result: nr,
        runs_for: runsFor,
        balls_faced: ballsFaced,
        runs_against: runsAgainst,
        balls_bowled: ballsBowled,
        points: pts,
        net_run_rate: nrr,
        is_qualified: false,
      };
    });

    rows.sort((a, b) => b.points - a.points || b.won - a.won || b.runs_for - a.runs_for || b.net_run_rate - a.net_run_rate);
    return rows.map((r, idx) => ({
      ...r,
      is_qualified: r.matches_played > 0 && idx < (settings.playoff_spots || 4),
    }));
  }

  const { data, error } = await supabase
    .from('points_table')
    .select('*, team:teams(*)')
    .eq('season', season)
    .order('points', { ascending: false })
    .order('won', { ascending: false })
    .order('runs_for', { ascending: false })
    .order('net_run_rate', { ascending: false });

  if (error) throw error;
  const hasRecordedMatches = (data || []).some((row) => Number(row.matches_played || 0) > 0);
  if (data && data.length > 0 && hasRecordedMatches) {
    const metaByCode = new Map(SEASON1_POINTS_TABLE.map((s) => [s.short_code, s]));
    return data.map((row) => {
      const code = String(row.team?.short_code || '').toUpperCase();
      const s1 = metaByCode.get(code);
      return {
        ...row,
        group_name: row.group_name || s1?.group_name || '',
        last_5: row.last_5 || s1?.last_5 || '',
        team: row.team
          ? {
              ...row.team,
              logo_url: resolveTeamLogoUrl({
                logoUrl: row.team.logo_url,
                slug: row.team.slug,
                shortCode: row.team.short_code,
              }),
            }
          : row.team,
      };
    });
  }

  const { data: pubTeams } = await supabase
    .from('teams')
    .select('*')
    .eq('is_published', true)
    .order('name');

  return mapSeason1Standings(pubTeams || []);
  });
}

export async function getPlayerStatistics() {
  return cachedFetch('stats:players', async () => {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return { batting: [], bowling: [], fielding: [] };
    const db = getDemoDb();
    const verifiedMatchIds = new Set(db.matches.filter((m) => m.is_verified && m.status === 'completed').map((m) => m.id));
    const teamMap = Object.fromEntries(db.teams.map((t) => [t.id, t]));
    const playerMap = Object.fromEntries(db.players.map((p) => [p.id, p]));

    const batAgg = {};
    for (const b of db.batting_scorecards.filter((x) => verifiedMatchIds.has(x.match_id))) {
      if (!batAgg[b.player_id]) {
        const p = playerMap[b.player_id];
        const t = teamMap[p?.current_team_id];
        batAgg[b.player_id] = {
          player_id: b.player_id,
          full_name: p?.full_name || 'Unknown',
          playing_role: p?.playing_role,
          photo_path: p?.photo_path,
          team_name: t?.name,
          team_short_code: t?.short_code,
          matchSet: new Set(),
          innings: 0,
          total_runs: 0,
          highest_score: 0,
          balls_faced: 0,
          fours: 0,
          sixes: 0,
          fifties: 0,
          hundreds: 0,
          not_outs: 0,
        };
      }
      const a = batAgg[b.player_id];
      a.matchSet.add(b.match_id);
      a.innings += 1;
      a.total_runs += b.runs;
      a.highest_score = Math.max(a.highest_score, b.runs);
      a.balls_faced += b.balls;
      a.fours += b.fours;
      a.sixes += b.sixes;
      if (b.runs >= 50 && b.runs < 100) a.fifties += 1;
      if (b.runs >= 100) a.hundreds += 1;
      if (b.is_not_out) a.not_outs += 1;
    }

    const batting = Object.values(batAgg).map((a) => {
      const outs = a.innings - a.not_outs;
      return {
        ...a,
        matches: a.matchSet.size,
        batting_average: outs > 0 ? Number((a.total_runs / outs).toFixed(2)) : a.total_runs,
        strike_rate: a.balls_faced > 0 ? Number(((a.total_runs * 100) / a.balls_faced).toFixed(2)) : 0,
      };
    });

    const bowlAgg = {};
    for (const bw of db.bowling_scorecards.filter((x) => verifiedMatchIds.has(x.match_id))) {
      if (!bowlAgg[bw.player_id]) {
        const p = playerMap[bw.player_id];
        const t = teamMap[p?.current_team_id];
        bowlAgg[bw.player_id] = {
          player_id: bw.player_id,
          full_name: p?.full_name || 'Unknown',
          photo_path: p?.photo_path,
          team_name: t?.name,
          team_short_code: t?.short_code,
          matchSet: new Set(),
          balls_bowled: 0,
          maidens: 0,
          runs_conceded: 0,
          wickets: 0,
          bestW: -1,
          bestR: 999,
        };
      }
      const a = bowlAgg[bw.player_id];
      a.matchSet.add(bw.match_id);
      a.balls_bowled += bw.balls_bowled;
      a.maidens += bw.maidens;
      a.runs_conceded += bw.runs_conceded;
      a.wickets += bw.wickets;
      if (bw.wickets > a.bestW || (bw.wickets === a.bestW && bw.runs_conceded < a.bestR)) {
        a.bestW = bw.wickets;
        a.bestR = bw.runs_conceded;
      }
    }

    const bowling = Object.values(bowlAgg).map((a) => ({
      ...a,
      matches: a.matchSet.size,
      overs: ballsToOversString(a.balls_bowled),
      economy_rate: a.balls_bowled > 0 ? Number(((a.runs_conceded * 6) / a.balls_bowled).toFixed(2)) : 0,
      bowling_average: a.wickets > 0 ? Number((a.runs_conceded / a.wickets).toFixed(2)) : null,
      best_figures: a.bestW >= 0 ? `${a.bestW}/${a.bestR}` : '—',
    }));

    const fldAgg = {};
    for (const f of db.fielding_statistics.filter((x) => verifiedMatchIds.has(x.match_id))) {
      if (!fldAgg[f.player_id]) {
        const p = playerMap[f.player_id];
        const t = teamMap[p?.current_team_id];
        fldAgg[f.player_id] = {
          player_id: f.player_id,
          full_name: p?.full_name || 'Unknown',
          team_short_code: t?.short_code,
          matchSet: new Set(),
          catches: 0,
          run_outs: 0,
          stumpings: 0,
        };
      }
      const a = fldAgg[f.player_id];
      a.matchSet.add(f.match_id);
      a.catches += f.catches;
      a.run_outs += f.run_outs;
      a.stumpings += f.stumpings;
    }

    const fielding = Object.values(fldAgg).map((a) => ({
      ...a,
      matches: a.matchSet.size,
      total_dismissals: a.catches + a.run_outs + a.stumpings,
    }));

    return { batting, bowling, fielding };
  }

  const [{ data: batting }, { data: bowling }, { data: fielding }] = await Promise.all([
    supabase.from('v_player_batting_stats').select('*').order('total_runs', { ascending: false }),
    supabase.from('v_player_bowling_stats').select('*').order('wickets', { ascending: false }),
    supabase.from('v_player_fielding_stats').select('*').order('catches', { ascending: false }),
  ]);

  return {
    batting: batting || [],
    bowling: bowling || [],
    fielding: fielding || [],
  };
  });
}
