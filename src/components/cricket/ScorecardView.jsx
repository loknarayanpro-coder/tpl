import React, { useState } from 'react';
import { Award, Printer } from 'lucide-react';
import { TeamEmblem } from '../../assets/teamLogos';
import { calcStrikeRate, calcEconomy } from '../../utils/cricketMath';
import { formatDate, formatTime12h } from '../../utils/formatters';

export function ScorecardView({ data }) {
  const { match, innings = [] } = data;
  const [activeInningsIdx, setActiveInningsIdx] = useState(0);
  const current = innings[activeInningsIdx] || null;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
      {/* Match Summary Header */}
      <div className="tpl-card tpl-card-gold">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <div className="section-eyebrow">
              Match #{match.match_number} • {String(match.stage || 'league').toUpperCase()} • {formatDate(match.match_date)} • {formatTime12h(match.match_time)}
            </div>
            <h2 style={{ margin: '0.2rem 0 0.4rem', fontSize: '1.9rem' }}>
              {match.team_a?.name} vs {match.team_b?.name}
            </h2>
            <div style={{ color: 'var(--slate-300)', fontSize: '0.88rem' }}>Venue: {match.venue}</div>
            {match.toss_winner_id && (
              <div style={{ color: 'var(--slate-300)', fontSize: '0.84rem', marginTop: '0.25rem' }}>
                Toss: {match.toss_winner_id === match.team_a_id ? match.team_a?.name : match.team_b?.name} elected to {match.toss_decision} first
              </div>
            )}
          </div>
          <button type="button" className="btn btn-outline btn-sm no-print" onClick={() => window.print()}>
            <Printer size={15} /> Print Scorecard
          </button>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: '1rem', marginTop: '1.25rem' }}>
          {innings.map((inn) => (
            <div key={inn.id} style={{ background: 'rgba(6,13,31,0.75)', borderRadius: 'var(--radius-md)', padding: '0.85rem 1rem', border: '1px solid rgba(255,255,255,0.08)', display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
              <TeamEmblem
                shortCode={inn.batting_team?.short_code}
                primaryColor={inn.batting_team?.primary_color}
                secondaryColor={inn.batting_team?.secondary_color}
                logoUrl={inn.batting_team?.logo_url}
                size={40}
                name={inn.batting_team?.name}
              />
              <div>
                <div style={{ fontSize: '0.82rem', color: 'var(--slate-300)' }}>{inn.batting_team?.name}</div>
                <div className="font-display" style={{ fontSize: '1.5rem', fontWeight: 800, color: 'var(--gold-300)' }}>
                  {inn.total_runs}/{inn.wickets_lost} <span style={{ fontSize: '0.95rem', color: 'var(--slate-300)' }}>({inn.overs_bowled} ov)</span>
                </div>
              </div>
            </div>
          ))}
        </div>

        {match.result_summary && (
          <div style={{ marginTop: '1rem', padding: '0.65rem 1rem', background: 'rgba(16, 185, 129, 0.14)', borderRadius: 'var(--radius-sm)', color: '#a7f3d0', fontWeight: 700, display: 'flex', justifyContent: 'space-between', flexWrap: 'wrap', gap: '0.5rem' }}>
            <span>{match.result_summary}</span>
            {match.player_of_match?.full_name && (
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem', color: 'var(--gold-300)' }}>
                <Award size={16} /> POTM: {match.player_of_match.full_name}
              </span>
            )}
          </div>
        )}
      </div>

      {/* Innings Tabs */}
      {innings.length > 0 && (
        <div className="tabs-row no-print">
          {innings.map((inn, idx) => (
            <button
              key={inn.id}
              type="button"
              className={`tab-btn ${idx === activeInningsIdx ? 'active' : ''}`}
              onClick={() => setActiveInningsIdx(idx)}
            >
              Innings {inn.innings_number}: {inn.batting_team?.short_code || inn.batting_team?.name} ({inn.total_runs}/{inn.wickets_lost})
            </button>
          ))}
        </div>
      )}

      {current ? (
        <>
          {/* Batting Table */}
          <div>
            <h3 style={{ marginBottom: '0.6rem' }}>{current.batting_team?.name} — Batting</h3>
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Batter</th>
                    <th>Dismissal</th>
                    <th>R</th>
                    <th>B</th>
                    <th>4s</th>
                    <th>6s</th>
                    <th>SR</th>
                  </tr>
                </thead>
                <tbody>
                  {(current.batting || []).map((b) => (
                    <tr key={b.id}>
                      <td><strong>{b.player?.full_name || 'Batter'}</strong></td>
                      <td style={{ color: b.is_not_out ? '#6ee7b7' : 'var(--slate-300)' }}>{b.dismissal_text || 'not out'}</td>
                      <td><strong>{b.runs}</strong></td>
                      <td>{b.balls}</td>
                      <td>{b.fours}</td>
                      <td>{b.sixes}</td>
                      <td>{calcStrikeRate(b.runs, b.balls)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <div style={{ marginTop: '0.65rem', fontSize: '0.86rem', color: 'var(--slate-300)', display: 'flex', justifyContent: 'space-between', flexWrap: 'wrap', gap: '0.75rem', padding: '0.6rem 0.9rem', background: 'rgba(255,255,255,0.03)', borderRadius: 'var(--radius-sm)' }}>
              <span>
                <strong>Extras:</strong> {(current.extras_byes || 0) + (current.extras_leg_byes || 0) + (current.extras_wides || 0) + (current.extras_no_balls || 0) + (current.extras_penalty || 0)}
                {' '}(b {current.extras_byes || 0}, lb {current.extras_leg_byes || 0}, w {current.extras_wides || 0}, nb {current.extras_no_balls || 0}, p {current.extras_penalty || 0})
              </span>
              <span>
                <strong>Total:</strong> {current.total_runs}/{current.wickets_lost} ({current.overs_bowled} overs)
              </span>
            </div>
          </div>

          {/* Bowling Table */}
          <div>
            <h3 style={{ marginBottom: '0.6rem' }}>{current.bowling_team?.name} — Bowling</h3>
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Bowler</th>
                    <th>O</th>
                    <th>M</th>
                    <th>R</th>
                    <th>W</th>
                    <th>Econ</th>
                  </tr>
                </thead>
                <tbody>
                  {(current.bowling || []).map((bw) => (
                    <tr key={bw.id}>
                      <td><strong>{bw.player?.full_name || 'Bowler'}</strong></td>
                      <td>{bw.overs_decimal}</td>
                      <td>{bw.maidens}</td>
                      <td>{bw.runs_conceded}</td>
                      <td><strong style={{ color: 'var(--gold-300)' }}>{bw.wickets}</strong></td>
                      <td>{calcEconomy(bw.runs_conceded, bw.balls_bowled)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          {/* Fall of Wickets & Partnerships */}
          <div className="grid grid-2">
            <div className="tpl-card">
              <h4 style={{ marginBottom: '0.5rem' }}>Fall of Wickets</h4>
              {Array.isArray(current.fall_of_wickets) && current.fall_of_wickets.length > 0 ? (
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem' }}>
                  {current.fall_of_wickets.map((fow, i) => (
                    <span key={i} className="badge badge-slate">
                      {fow.wicket}-{fow.score} ({fow.batter}, {fow.over} ov)
                    </span>
                  ))}
                </div>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.86rem' }}>No fall of wickets recorded.</p>
              )}
            </div>

            <div className="tpl-card">
              <h4 style={{ marginBottom: '0.5rem' }}>Key Partnerships</h4>
              {Array.isArray(current.partnerships) && current.partnerships.length > 0 ? (
                <ul style={{ margin: 0, paddingLeft: '1.1rem', color: 'var(--slate-300)', fontSize: '0.86rem' }}>
                  {current.partnerships.map((pt, i) => (
                    <li key={i}>
                      <strong>{pt.batters}</strong>: {pt.runs} runs ({pt.balls} balls)
                    </li>
                  ))}
                </ul>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.86rem' }}>No partnership breakdown recorded.</p>
              )}
            </div>
          </div>
        </>
      ) : (
        <div className="tpl-card" style={{ textAlign: 'center', color: 'var(--slate-400)' }}>
          Detailed innings scorecard has not been published for this match yet.
        </div>
      )}
    </div>
  );
}
