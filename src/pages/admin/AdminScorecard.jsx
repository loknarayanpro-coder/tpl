import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Plus, Trash2, Save } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { getMatches, getMatchScorecard, saveMatch, saveInningsScorecard, recalculateStandings } from '../../services/matchService';
import { getPublicPlayers } from '../../services/playerService';

export function AdminScorecard() {
  usePageMeta('Scorer & Scorecard Editor', 'Enter match scores, batting, bowling, fielding stats, Player of the Match, and verify results.');
  const toast = useToast();
  const [searchParams] = useSearchParams();
  const [matches, setMatches] = useState([]);
  const [players, setPlayers] = useState([]);
  const [selectedMatchId, setSelectedMatchId] = useState(searchParams.get('match') || '');
  const [matchMeta, setMatchMeta] = useState(null);
  const [inningsNum, setInningsNum] = useState(1);

  const [innState, setInnState] = useState({
    batting_team_id: '',
    bowling_team_id: '',
    total_runs: 0,
    wickets_lost: 0,
    overs_bowled: 20.0,
    extras_byes: 0,
    extras_leg_byes: 0,
    extras_wides: 0,
    extras_no_balls: 0,
    extras_penalty: 0,
    battingRows: [],
    bowlingRows: [],
    fieldingRows: [],
  });

  useEffect(() => {
    Promise.all([getMatches(), getPublicPlayers()]).then(([mList, pList]) => {
      setMatches(mList);
      setPlayers(pList);
      if (!selectedMatchId && mList.length > 0) {
        setSelectedMatchId(mList[0].id);
      }
    });
  }, [selectedMatchId]);

  useEffect(() => {
    if (!selectedMatchId) return;
    getMatchScorecard(selectedMatchId).then((sc) => {
      if (!sc) return;
      setMatchMeta(sc.match);
      const existing = sc.innings.find((i) => i.innings_number === inningsNum);
      if (existing) {
        setInnState({
          batting_team_id: existing.batting_team_id,
          bowling_team_id: existing.bowling_team_id,
          total_runs: existing.total_runs,
          wickets_lost: existing.wickets_lost,
          overs_bowled: existing.overs_bowled,
          extras_byes: existing.extras_byes || 0,
          extras_leg_byes: existing.extras_leg_byes || 0,
          extras_wides: existing.extras_wides || 0,
          extras_no_balls: existing.extras_no_balls || 0,
          extras_penalty: existing.extras_penalty || 0,
          battingRows: (existing.batting || []).map((b) => ({
            player_id: b.player_id,
            runs: b.runs,
            balls: b.balls,
            fours: b.fours,
            sixes: b.sixes,
            dismissal_type: b.dismissal_type || 'not_out',
            dismissal_text: b.dismissal_text || 'not out',
          })),
          bowlingRows: (existing.bowling || []).map((bw) => ({
            player_id: bw.player_id,
            overs_decimal: bw.overs_decimal,
            maidens: bw.maidens,
            runs_conceded: bw.runs_conceded,
            wickets: bw.wickets,
          })),
          fieldingRows: [],
        });
      } else {
        setInnState({
          batting_team_id: inningsNum === 1 ? sc.match.team_a_id : sc.match.team_b_id,
          bowling_team_id: inningsNum === 1 ? sc.match.team_b_id : sc.match.team_a_id,
          total_runs: 0,
          wickets_lost: 0,
          overs_bowled: 20.0,
          extras_byes: 0,
          extras_leg_byes: 0,
          extras_wides: 0,
          extras_no_balls: 0,
          extras_penalty: 0,
          battingRows: [],
          bowlingRows: [],
          fieldingRows: [],
        });
      }
    });
  }, [selectedMatchId, inningsNum]);

  const handleSaveResultAndVerify = async (e) => {
    e.preventDefault();
    if (!matchMeta) return;
    try {
      await saveMatch(matchMeta);
      await recalculateStandings(matchMeta.season || 2026);
      toast.success('Match result saved & Points Table recalculated.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleSaveInnings = async () => {
    if (!matchMeta) return;
    try {
      await saveInningsScorecard({
        matchId: matchMeta.id,
        inningsNumber: inningsNum,
        battingTeamId: innState.batting_team_id,
        bowlingTeamId: innState.bowling_team_id,
        totalRuns: innState.total_runs,
        wicketsLost: innState.wickets_lost,
        oversBowled: innState.overs_bowled,
        extrasByes: innState.extras_byes,
        extrasLegByes: innState.extras_leg_byes,
        extrasWides: innState.extras_wides,
        extrasNoBalls: innState.extras_no_balls,
        extrasPenalty: innState.extras_penalty,
        battingRows: innState.battingRows.filter((b) => b.player_id),
        bowlingRows: innState.bowlingRows.filter((bw) => bw.player_id),
        fieldingRows: innState.fieldingRows.filter((f) => f.player_id),
      });
      await recalculateStandings(matchMeta.season || 2026);
      toast.success(`Innings ${inningsNum} scorecard saved & Points Table updated.`);
    } catch (err) {
      toast.error(err.message);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      <div className="section-header" style={{ marginBottom: 0 }}>
        <div>
          <div className="section-eyebrow">Official Scoring Console</div>
          <h1 className="section-title">Match Scorecard Editor</h1>
        </div>
        <select className="form-control" value={selectedMatchId} onChange={(e) => setSelectedMatchId(e.target.value)}>
          {matches.map((m) => (
            <option key={m.id} value={m.id}>
              M{m.match_number}: {m.team_a?.short_code} vs {m.team_b?.short_code} ({m.status})
            </option>
          ))}
        </select>
      </div>

      {matchMeta && (
        <>
          {/* Result & Verification Card */}
          <form className="tpl-card tpl-card-gold" onSubmit={handleSaveResultAndVerify}>
            <h3 style={{ marginBottom: '0.85rem' }}>Match Status, Result & Player of the Match</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Status</label>
                <select className="form-control" value={matchMeta.status} onChange={(e) => setMatchMeta({ ...matchMeta, status: e.target.value })}>
                  <option value="upcoming">Upcoming</option>
                  <option value="live">Live</option>
                  <option value="completed">Completed</option>
                  <option value="no_result">No Result</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Winning Team</label>
                <select className="form-control" value={matchMeta.winner_team_id || ''} onChange={(e) => setMatchMeta({ ...matchMeta, winner_team_id: e.target.value || null })}>
                  <option value="">None / Tie / NR</option>
                  <option value={matchMeta.team_a_id}>{matchMeta.team_a?.name}</option>
                  <option value={matchMeta.team_b_id}>{matchMeta.team_b?.name}</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Result Summary</label>
                <input className="form-control" value={matchMeta.result_summary || ''} onChange={(e) => setMatchMeta({ ...matchMeta, result_summary: e.target.value })} placeholder="e.g., Team A won by 18 runs" />
              </div>
              <div className="form-group">
                <label className="form-label">Player of the Match</label>
                <select className="form-control" value={matchMeta.player_of_match_id || ''} onChange={(e) => setMatchMeta({ ...matchMeta, player_of_match_id: e.target.value || null })}>
                  <option value="">Not Selected</option>
                  {players.map((p) => <option key={p.id} value={p.id}>{p.full_name}</option>)}
                </select>
              </div>
              <label className="form-group full" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={Boolean(matchMeta.is_verified)} onChange={(e) => setMatchMeta({ ...matchMeta, is_verified: e.target.checked })} />
                <span>Verified Official Result (Includes match in Points Table & Statistics)</span>
              </label>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '0.85rem' }}>
              <Save size={14} /> Save Result & Recalculate Standings
            </button>
          </form>

          {/* Innings Selector */}
          <div className="tabs-row" style={{ marginBottom: 0 }}>
            {[1, 2].map((num) => (
              <button key={num} type="button" className={`tab-btn ${inningsNum === num ? 'active' : ''}`} onClick={() => setInningsNum(num)}>
                Innings {num}
              </button>
            ))}
          </div>

          <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Batting Team</label>
                <select className="form-control" value={innState.batting_team_id} onChange={(e) => setInnState({ ...innState, batting_team_id: e.target.value })}>
                  <option value={matchMeta.team_a_id}>{matchMeta.team_a?.name}</option>
                  <option value={matchMeta.team_b_id}>{matchMeta.team_b?.name}</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Bowling Team</label>
                <select className="form-control" value={innState.bowling_team_id} onChange={(e) => setInnState({ ...innState, bowling_team_id: e.target.value })}>
                  <option value={matchMeta.team_a_id}>{matchMeta.team_a?.name}</option>
                  <option value={matchMeta.team_b_id}>{matchMeta.team_b?.name}</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Total Runs</label>
                <input type="number" min="0" className="form-control" value={innState.total_runs} onChange={(e) => setInnState({ ...innState, total_runs: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Wickets Lost</label>
                <input type="number" min="0" max="10" className="form-control" value={innState.wickets_lost} onChange={(e) => setInnState({ ...innState, wickets_lost: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Overs Bowled (e.g. 20.0 or 18.4)</label>
                <input type="number" step="0.1" min="0" max="20" className="form-control" value={innState.overs_bowled} onChange={(e) => setInnState({ ...innState, overs_bowled: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Extras (Wides / No-Balls / Byes / Leg-Byes)</label>
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: '0.4rem' }}>
                  <input type="number" min="0" className="form-control" title="Wides" placeholder="W" value={innState.extras_wides} onChange={(e) => setInnState({ ...innState, extras_wides: e.target.value })} />
                  <input type="number" min="0" className="form-control" title="No Balls" placeholder="NB" value={innState.extras_no_balls} onChange={(e) => setInnState({ ...innState, extras_no_balls: e.target.value })} />
                  <input type="number" min="0" className="form-control" title="Byes" placeholder="B" value={innState.extras_byes} onChange={(e) => setInnState({ ...innState, extras_byes: e.target.value })} />
                  <input type="number" min="0" className="form-control" title="Leg Byes" placeholder="LB" value={innState.extras_leg_byes} onChange={(e) => setInnState({ ...innState, extras_leg_byes: e.target.value })} />
                </div>
              </div>
            </div>

            {/* Batting Rows */}
            <div>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.5rem' }}>
                <h4 style={{ margin: 0 }}>Batting Scorecard</h4>
                <button
                  type="button"
                  className="btn btn-outline btn-sm"
                  onClick={() =>
                    setInnState({
                      ...innState,
                      battingRows: [...innState.battingRows, { player_id: players[0]?.id || '', runs: 0, balls: 0, fours: 0, sixes: 0, dismissal_type: 'not_out', dismissal_text: 'not out' }],
                    })
                  }
                >
                  <Plus size={14} /> Add Batter
                </button>
              </div>
              {innState.battingRows.map((row, idx) => (
                <div key={idx} className="scorecard-editor-row">
                  <select className="form-control" value={row.player_id} onChange={(e) => { const c = [...innState.battingRows]; c[idx].player_id = e.target.value; setInnState({ ...innState, battingRows: c }); }}>
                    {players.map((p) => <option key={p.id} value={p.id}>{p.full_name}</option>)}
                  </select>
                  <input type="number" min="0" className="form-control" placeholder="R" value={row.runs} onChange={(e) => { const c = [...innState.battingRows]; c[idx].runs = e.target.value; setInnState({ ...innState, battingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="B" value={row.balls} onChange={(e) => { const c = [...innState.battingRows]; c[idx].balls = e.target.value; setInnState({ ...innState, battingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="4s" value={row.fours} onChange={(e) => { const c = [...innState.battingRows]; c[idx].fours = e.target.value; setInnState({ ...innState, battingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="6s" value={row.sixes} onChange={(e) => { const c = [...innState.battingRows]; c[idx].sixes = e.target.value; setInnState({ ...innState, battingRows: c }); }} />
                  <input className="form-control" placeholder="Dismissal (e.g. not out)" value={row.dismissal_text} onChange={(e) => { const c = [...innState.battingRows]; c[idx].dismissal_text = e.target.value; c[idx].dismissal_type = e.target.value.toLowerCase().includes('not out') ? 'not_out' : 'caught'; setInnState({ ...innState, battingRows: c }); }} />
                  <button type="button" className="btn btn-danger btn-sm" onClick={() => setInnState({ ...innState, battingRows: innState.battingRows.filter((_, i) => i !== idx) })}><Trash2 size={14} /></button>
                </div>
              ))}
            </div>

            {/* Bowling Rows */}
            <div>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.5rem' }}>
                <h4 style={{ margin: 0 }}>Bowling Scorecard</h4>
                <button
                  type="button"
                  className="btn btn-outline btn-sm"
                  onClick={() =>
                    setInnState({
                      ...innState,
                      bowlingRows: [...innState.bowlingRows, { player_id: players[0]?.id || '', overs_decimal: 4.0, maidens: 0, runs_conceded: 0, wickets: 0 }],
                    })
                  }
                >
                  <Plus size={14} /> Add Bowler
                </button>
              </div>
              {innState.bowlingRows.map((row, idx) => (
                <div key={idx} className="scorecard-bowl-row">
                  <select className="form-control" value={row.player_id} onChange={(e) => { const c = [...innState.bowlingRows]; c[idx].player_id = e.target.value; setInnState({ ...innState, bowlingRows: c }); }}>
                    {players.map((p) => <option key={p.id} value={p.id}>{p.full_name}</option>)}
                  </select>
                  <input type="number" step="0.1" min="0" className="form-control" placeholder="O" value={row.overs_decimal} onChange={(e) => { const c = [...innState.bowlingRows]; c[idx].overs_decimal = e.target.value; setInnState({ ...innState, bowlingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="M" value={row.maidens} onChange={(e) => { const c = [...innState.bowlingRows]; c[idx].maidens = e.target.value; setInnState({ ...innState, bowlingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="R" value={row.runs_conceded} onChange={(e) => { const c = [...innState.bowlingRows]; c[idx].runs_conceded = e.target.value; setInnState({ ...innState, bowlingRows: c }); }} />
                  <input type="number" min="0" className="form-control" placeholder="W" value={row.wickets} onChange={(e) => { const c = [...innState.bowlingRows]; c[idx].wickets = e.target.value; setInnState({ ...innState, bowlingRows: c }); }} />
                  <button type="button" className="btn btn-danger btn-sm" onClick={() => setInnState({ ...innState, bowlingRows: innState.bowlingRows.filter((_, i) => i !== idx) })}><Trash2 size={14} /></button>
                </div>
              ))}
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
              <button type="button" className="btn btn-gold" onClick={handleSaveInnings}>
                <Save size={15} /> Save Innings {inningsNum} Scorecard
              </button>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
