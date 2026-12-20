import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { oversDecimalToBalls } from '../utils/cricketMath';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

export async function getMatches({ status = '', teamId = '', stage = '', date = '' } = {}) {
  return cachedFetch(`matches:list:${status}:${teamId}:${stage}:${date}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const db = getDemoDb();
      const teamMap = Object.fromEntries(db.teams.map((t) => [t.id, t]));
      const playerMap = Object.fromEntries(db.players.map((p) => [p.id, p]));
      let list = db.matches.map((m) => ({
        ...m,
        team_a: teamMap[m.team_a_id] || null,
        team_b: teamMap[m.team_b_id] || null,
        winner_team: teamMap[m.winner_team_id] || null,
        player_of_match: playerMap[m.player_of_match_id] || null,
        innings: db.innings.filter((i) => i.match_id === m.id),
      }));
      if (status) list = list.filter((m) => m.status === status);
      if (teamId) list = list.filter((m) => m.team_a_id === teamId || m.team_b_id === teamId);
      if (stage) list = list.filter((m) => m.stage === stage);
      if (date) list = list.filter((m) => m.match_date === date);
      return list.sort((a, b) => a.match_number - b.match_number);
    }

    let query = supabase
      .from('matches')
      .select(`
        *,
        team_a:teams!matches_team_a_id_fkey(*),
        team_b:teams!matches_team_b_id_fkey(*),
        winner_team:teams!matches_winner_team_id_fkey(*),
        innings(*)
      `)
      .order('match_number', { ascending: true });

    if (status) query = query.eq('status', status);
    if (stage) query = query.eq('stage', stage);
    if (date) query = query.eq('match_date', date);
    if (teamId && /^[0-9a-f-]{36}$/i.test(teamId)) {
      query = query.or(`team_a_id.eq.${teamId},team_b_id.eq.${teamId}`);
    }

    const { data, error } = await query;
    if (error) throw error;
    return data || [];
  });
}

export async function getMatchScorecard(matchId) {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return null;
    const db = getDemoDb();
    const m = db.matches.find((x) => x.id === matchId);
    if (!m) return null;
    const teamMap = Object.fromEntries(db.teams.map((t) => [t.id, t]));
    const playerMap = Object.fromEntries(db.players.map((p) => [p.id, p]));
    const innings = db.innings
      .filter((i) => i.match_id === matchId)
      .sort((a, b) => a.innings_number - b.innings_number)
      .map((inn) => ({
        ...inn,
        batting_team: teamMap[inn.batting_team_id],
        bowling_team: teamMap[inn.bowling_team_id],
        batting: db.batting_scorecards
          .filter((b) => b.innings_id === inn.id)
          .sort((a, b) => a.batting_position - b.batting_position)
          .map((b) => ({ ...b, player: playerMap[b.player_id] })),
        bowling: db.bowling_scorecards
          .filter((bw) => bw.innings_id === inn.id)
          .sort((a, b) => a.bowling_order - b.bowling_order)
          .map((bw) => ({ ...bw, player: playerMap[bw.player_id] })),
        fielding: (db.fielding_statistics || [])
          .filter((f) => f.innings_id === inn.id)
          .map((f) => ({ ...f, player: playerMap[f.player_id] })),
      }));

    return {
      match: {
        ...m,
        team_a: teamMap[m.team_a_id],
        team_b: teamMap[m.team_b_id],
        winner_team: teamMap[m.winner_team_id] || null,
        player_of_match: playerMap[m.player_of_match_id] || null,
      },
      innings,
    };
  }

  const { data: match, error } = await supabase
    .from('matches')
    .select(`
      *,
      team_a:teams!matches_team_a_id_fkey(*),
      team_b:teams!matches_team_b_id_fkey(*),
      winner_team:teams!matches_winner_team_id_fkey(*)
    `)
    .eq('id', matchId)
    .maybeSingle();

  if (error) throw error;
  if (!match) return null;

  const [innRes, batRes, bowlRes, fldRes] = await Promise.all([
    supabase.from('innings').select('*').eq('match_id', matchId).order('innings_number'),
    supabase.from('batting_scorecards').select('*').eq('match_id', matchId).order('batting_position'),
    supabase.from('bowling_scorecards').select('*').eq('match_id', matchId).order('bowling_order'),
    supabase.from('fielding_statistics').select('*').eq('match_id', matchId),
  ]);
  const scErr = innRes.error || batRes.error || bowlRes.error || fldRes.error;
  if (scErr) throw scErr;

  const inningsRows = innRes.data || [];
  const battingRows = batRes.data || [];
  const bowlingRows = bowlRes.data || [];
  const fieldingRows = fldRes.data || [];

  const neededPlayerIds = Array.from(new Set([
    match.player_of_match_id,
    ...battingRows.map((b) => b.player_id),
    ...bowlingRows.map((bw) => bw.player_id),
    ...fieldingRows.map((f) => f.player_id),
  ].filter(Boolean)));

  let pubPlayers = [];
  if (neededPlayerIds.length > 0) {
    const { data: pData, error: pErr } = await supabase
      .from('v_public_players')
      .select('id, full_name, player_code, playing_role')
      .in('id', neededPlayerIds);
    if (pErr) throw pErr;
    pubPlayers = pData || [];
  }

  const pMap = Object.fromEntries((pubPlayers || []).map((p) => [p.id, p]));
  const teamsById = {
    [match.team_a?.id]: match.team_a,
    [match.team_b?.id]: match.team_b,
  };

  const innings = (inningsRows || []).map((inn) => ({
    ...inn,
    batting_team: teamsById[inn.batting_team_id] || null,
    bowling_team: teamsById[inn.bowling_team_id] || null,
    batting: (battingRows || [])
      .filter((b) => b.innings_id === inn.id)
      .map((b) => ({ ...b, player: pMap[b.player_id] || null })),
    bowling: (bowlingRows || [])
      .filter((bw) => bw.innings_id === inn.id)
      .map((bw) => ({ ...bw, player: pMap[bw.player_id] || null })),
    fielding: (fieldingRows || [])
      .filter((f) => f.innings_id === inn.id || !f.innings_id)
      .map((f) => ({ ...f, player: pMap[f.player_id] || null })),
  }));

  return {
    match: {
      ...match,
      player_of_match: pMap[match.player_of_match_id] || null,
    },
    innings,
  };
}

export async function saveMatch(matchData) {
  const payload = {
    match_number: Number(matchData.match_number),
    season: Number(matchData.season || 2026),
    stage: matchData.stage || 'league',
    team_a_id: matchData.team_a_id,
    team_b_id: matchData.team_b_id,
    match_date: matchData.match_date,
    match_time: matchData.match_time,
    venue: matchData.venue || 'Tirupati TPL Stadium',
    status: matchData.status || 'upcoming',
    overs_limit: Number(matchData.overs_limit || 20),
    is_live_enabled: Boolean(matchData.is_live_enabled),
    toss_winner_id: matchData.toss_winner_id || null,
    toss_decision: matchData.toss_decision || null,
    winner_team_id: matchData.winner_team_id || null,
    result_summary: matchData.result_summary || null,
    win_margin: matchData.win_margin || null,
    player_of_match_id: matchData.player_of_match_id || null,
    is_verified: Boolean(matchData.is_verified),
  };

  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (matchData.id) {
      db.matches = db.matches.map((m) => (m.id === matchData.id ? { ...m, ...payload } : m));
    } else {
      db.matches.push({ ...payload, id: `m-${Date.now()}` });
    }
    saveDemoDb(db);
    invalidateCache('matches:', 'points:', 'stats:', 'admin:');
    return payload;
  }

  if (matchData.id) {
    const { data, error } = await supabase.from('matches').update(payload).eq('id', matchData.id).select().single();
    if (error) throw error;
    invalidateCache('matches:', 'points:', 'stats:', 'admin:');
    return data;
  }

  const { data, error } = await supabase.from('matches').insert(payload).select().single();
  if (error) throw error;
  invalidateCache('matches:', 'points:', 'stats:', 'admin:');
  return data;
}

export async function saveInningsScorecard({
  matchId,
  inningsNumber,
  battingTeamId,
  bowlingTeamId,
  totalRuns,
  wicketsLost,
  oversBowled,
  extrasByes = 0,
  extrasLegByes = 0,
  extrasWides = 0,
  extrasNoBalls = 0,
  extrasPenalty = 0,
  fallOfWickets = [],
  partnerships = [],
  isCompleted = true,
  battingRows = [],
  bowlingRows = [],
  fieldingRows = [],
}) {
  const ballsBowled = oversDecimalToBalls(oversBowled);

  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    let inn = db.innings.find((i) => i.match_id === matchId && i.innings_number === inningsNumber);
    if (!inn) {
      inn = { id: `inn-${Date.now()}`, match_id: matchId, innings_number: inningsNumber };
      db.innings.push(inn);
    }
    Object.assign(inn, {
      batting_team_id: battingTeamId,
      bowling_team_id: bowlingTeamId,
      total_runs: Number(totalRuns),
      wickets_lost: Number(wicketsLost),
      overs_bowled: Number(oversBowled),
      balls_bowled: ballsBowled,
      extras_byes: Number(extrasByes),
      extras_leg_byes: Number(extrasLegByes),
      extras_wides: Number(extrasWides),
      extras_no_balls: Number(extrasNoBalls),
      extras_penalty: Number(extrasPenalty),
      fall_of_wickets: fallOfWickets,
      partnerships,
      is_completed: isCompleted,
    });

    db.batting_scorecards = db.batting_scorecards.filter((b) => b.innings_id !== inn.id);
    battingRows.forEach((b, idx) => {
      db.batting_scorecards.push({
        id: `bat-${Date.now()}-${idx}`,
        innings_id: inn.id,
        match_id: matchId,
        player_id: b.player_id,
        batting_position: idx + 1,
        runs: Number(b.runs || 0),
        balls: Number(b.balls || 0),
        fours: Number(b.fours || 0),
        sixes: Number(b.sixes || 0),
        dismissal_type: b.dismissal_type || 'not_out',
        dismissal_text: b.dismissal_text || 'not out',
        is_not_out: b.dismissal_type === 'not_out' || b.is_not_out,
      });
    });

    db.bowling_scorecards = db.bowling_scorecards.filter((bw) => bw.innings_id !== inn.id);
    bowlingRows.forEach((bw, idx) => {
      db.bowling_scorecards.push({
        id: `bowl-${Date.now()}-${idx}`,
        innings_id: inn.id,
        match_id: matchId,
        player_id: bw.player_id,
        bowling_order: idx + 1,
        overs_decimal: Number(bw.overs_decimal || 0),
        balls_bowled: oversDecimalToBalls(bw.overs_decimal),
        maidens: Number(bw.maidens || 0),
        runs_conceded: Number(bw.runs_conceded || 0),
        wickets: Number(bw.wickets || 0),
        wides: Number(bw.wides || 0),
        no_balls: Number(bw.no_balls || 0),
      });
    });

    if (fieldingRows.length > 0) {
      db.fielding_statistics = db.fielding_statistics.filter((f) => f.innings_id !== inn.id);
      fieldingRows.forEach((f, idx) => {
        db.fielding_statistics.push({
          id: `fld-${Date.now()}-${idx}`,
          match_id: matchId,
          innings_id: inn.id,
          player_id: f.player_id,
          catches: Number(f.catches || 0),
          run_outs: Number(f.run_outs || 0),
          stumpings: Number(f.stumpings || 0),
        });
      });
    }

    saveDemoDb(db);
    return inn;
  }

  const preparedBatting = battingRows.map((b, idx) => ({
    player_id: b.player_id,
    batting_position: idx + 1,
    runs: Number(b.runs || 0),
    balls: Number(b.balls || 0),
    fours: Number(b.fours || 0),
    sixes: Number(b.sixes || 0),
    dismissal_type: b.dismissal_type || 'not_out',
    dismissal_text: b.dismissal_text || 'not out',
    is_not_out: (b.dismissal_type || 'not_out') === 'not_out',
  }));
  const preparedBowling = bowlingRows.map((bw, idx) => ({
    player_id: bw.player_id,
    bowling_order: idx + 1,
    overs_decimal: Number(bw.overs_decimal || 0),
    balls_bowled: oversDecimalToBalls(bw.overs_decimal),
    maidens: Number(bw.maidens || 0),
    runs_conceded: Number(bw.runs_conceded || 0),
    wickets: Number(bw.wickets || 0),
    wides: Number(bw.wides || 0),
    no_balls: Number(bw.no_balls || 0),
  }));
  const preparedFielding = fieldingRows.map((f) => ({
    player_id: f.player_id,
    catches: Number(f.catches || 0),
    run_outs: Number(f.run_outs || 0),
    stumpings: Number(f.stumpings || 0),
  }));

  const { data: txInn, error: txErr } = await supabase.rpc('save_innings_scorecard_tx', {
    p_match_id: matchId,
    p_innings_number: Number(inningsNumber),
    p_batting_team_id: battingTeamId,
    p_bowling_team_id: bowlingTeamId,
    p_total_runs: Number(totalRuns),
    p_wickets_lost: Number(wicketsLost),
    p_overs_bowled: Number(oversBowled),
    p_balls_bowled: ballsBowled,
    p_extras_byes: Number(extrasByes),
    p_extras_leg_byes: Number(extrasLegByes),
    p_extras_wides: Number(extrasWides),
    p_extras_no_balls: Number(extrasNoBalls),
    p_extras_penalty: Number(extrasPenalty),
    p_fall_of_wickets: fallOfWickets,
    p_partnerships: partnerships,
    p_is_completed: isCompleted,
    p_batting_rows: preparedBatting,
    p_bowling_rows: preparedBowling,
    p_fielding_rows: preparedFielding,
  });

  if (!txErr && txInn) {
    invalidateCache('matches:', 'points:', 'stats:', 'admin:');
    return txInn;
  }
  if (txErr && txErr.code !== 'PGRST202' && !/function .*save_innings_scorecard_tx/i.test(txErr.message || '')) {
    throw txErr;
  }

  const { data: inn, error: innErr } = await supabase
    .from('innings')
    .upsert(
      {
        match_id: matchId,
        innings_number: inningsNumber,
        batting_team_id: battingTeamId,
        bowling_team_id: bowlingTeamId,
        total_runs: Number(totalRuns),
        wickets_lost: Number(wicketsLost),
        overs_bowled: Number(oversBowled),
        balls_bowled: ballsBowled,
        extras_byes: Number(extrasByes),
        extras_leg_byes: Number(extrasLegByes),
        extras_wides: Number(extrasWides),
        extras_no_balls: Number(extrasNoBalls),
        extras_penalty: Number(extrasPenalty),
        fall_of_wickets: fallOfWickets,
        partnerships,
        is_completed: isCompleted,
      },
      { onConflict: 'match_id,innings_number' }
    )
    .select()
    .single();
  if (innErr) throw innErr;

  const { error: delBatErr } = await supabase.from('batting_scorecards').delete().eq('innings_id', inn.id);
  if (delBatErr) throw delBatErr;
  if (battingRows.length > 0) {
    const batPayload = battingRows.map((b, idx) => ({
      innings_id: inn.id,
      match_id: matchId,
      player_id: b.player_id,
      batting_position: idx + 1,
      runs: Number(b.runs || 0),
      balls: Number(b.balls || 0),
      fours: Number(b.fours || 0),
      sixes: Number(b.sixes || 0),
      dismissal_type: b.dismissal_type || 'not_out',
      dismissal_text: b.dismissal_text || 'not out',
      is_not_out: (b.dismissal_type || 'not_out') === 'not_out',
    }));
    const { error } = await supabase.from('batting_scorecards').insert(batPayload);
    if (error) throw error;
  }

  const { error: delBowlErr } = await supabase.from('bowling_scorecards').delete().eq('innings_id', inn.id);
  if (delBowlErr) throw delBowlErr;
  if (bowlingRows.length > 0) {
    const bowlPayload = bowlingRows.map((bw, idx) => ({
      innings_id: inn.id,
      match_id: matchId,
      player_id: bw.player_id,
      bowling_order: idx + 1,
      overs_decimal: Number(bw.overs_decimal || 0),
      balls_bowled: oversDecimalToBalls(bw.overs_decimal),
      maidens: Number(bw.maidens || 0),
      runs_conceded: Number(bw.runs_conceded || 0),
      wickets: Number(bw.wickets || 0),
      wides: Number(bw.wides || 0),
      no_balls: Number(bw.no_balls || 0),
    }));
    const { error } = await supabase.from('bowling_scorecards').insert(bowlPayload);
    if (error) throw error;
  }

  if (fieldingRows.length > 0) {
    const { error: delFldErr } = await supabase.from('fielding_statistics').delete().eq('innings_id', inn.id);
    if (delFldErr) throw delFldErr;
    const fldPayload = fieldingRows.map((f) => ({
      match_id: matchId,
      innings_id: inn.id,
      player_id: f.player_id,
      catches: Number(f.catches || 0),
      run_outs: Number(f.run_outs || 0),
      stumpings: Number(f.stumpings || 0),
    }));
    const { error } = await supabase.from('fielding_statistics').upsert(fldPayload, { onConflict: 'match_id,player_id' });
    if (error) throw error;
  }

  invalidateCache('matches:', 'points:', 'stats:', 'admin:');
  return inn;
}

export async function recalculateStandings(season = 2026) {
  if (!isSupabaseConfigured || !supabase) return true;
  const { error } = await supabase.rpc('recalculate_points_table', { p_season: season });
  if (error) throw error;
  invalidateCache('points:', 'stats:');
  return true;
}
