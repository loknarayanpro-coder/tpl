import React, { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Award } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getPlayerStatistics } from '../services/statsService';

export function StatsPage() {
  usePageMeta('Player Statistics Centre', 'TPL Batting, Bowling, Fielding statistics and official tournament leaderboards.');
  const [stats, setStats] = useState({ batting: [], bowling: [], fielding: [] });
  const [loading, setLoading] = useState(true);
  const [tab, setTab] = useState('leaderboards'); // leaderboards | batting | bowling | fielding

  useEffect(() => {
    getPlayerStatistics()
      .then(setStats)
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const leaders = useMemo(() => {
    const bat = [...stats.batting];
    const bowl = [...stats.bowling];
    const fld = [...stats.fielding];
    return [
      { title: 'Highest Run Scorers', items: bat.sort((a, b) => b.total_runs - a.total_runs).slice(0, 5), val: (x) => `${x.total_runs} runs` },
      { title: 'Highest Wicket Takers', items: bowl.sort((a, b) => b.wickets - a.wickets).slice(0, 5), val: (x) => `${x.wickets} wkts` },
      { title: 'Best Batting Strike Rate', items: bat.filter((x) => x.balls_faced >= 10).sort((a, b) => b.strike_rate - a.strike_rate).slice(0, 5), val: (x) => `SR ${x.strike_rate}` },
      { title: 'Best Bowling Economy', items: bowl.filter((x) => x.balls_bowled >= 6).sort((a, b) => a.economy_rate - b.economy_rate).slice(0, 5), val: (x) => `Econ ${x.economy_rate}` },
      { title: 'Most Sixes', items: [...bat].sort((a, b) => b.sixes - a.sixes).slice(0, 5), val: (x) => `${x.sixes} 6s` },
      { title: 'Most Fours', items: [...bat].sort((a, b) => b.fours - a.fours).slice(0, 5), val: (x) => `${x.fours} 4s` },
      { title: 'Most Catches', items: fld.sort((a, b) => b.catches - a.catches).slice(0, 5), val: (x) => `${x.catches} catches` },
    ];
  }, [stats]);

  const hasAnyStats = stats.batting.length > 0 || stats.bowling.length > 0 || stats.fielding.length > 0;

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Player Statistics' }]} />
          <h1>Player Statistics Centre</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Official TPL batting, bowling, and fielding statistics aggregated from verified match scorecards.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <div className="tabs-row">
          <button type="button" className={`tab-btn ${tab === 'leaderboards' ? 'active' : ''}`} onClick={() => setTab('leaderboards')}>Leaderboards</button>
          <button type="button" className={`tab-btn ${tab === 'batting' ? 'active' : ''}`} onClick={() => setTab('batting')}>Batting ({stats.batting.length})</button>
          <button type="button" className={`tab-btn ${tab === 'bowling' ? 'active' : ''}`} onClick={() => setTab('bowling')}>Bowling ({stats.bowling.length})</button>
          <button type="button" className={`tab-btn ${tab === 'fielding' ? 'active' : ''}`} onClick={() => setTab('fielding')}>Fielding ({stats.fielding.length})</button>
        </div>

        {loading ? (
          <CardSkeleton count={6} />
        ) : !hasAnyStats ? (
          <EmptyState icon={Award} title="Statistics Pending Verified Matches" description="Leaderboards and player stats appear automatically once verified scorecards are recorded." />
        ) : tab === 'leaderboards' ? (
          <div className="grid grid-3">
            {leaders.map((board) => (
              <div key={board.title} className="tpl-card tpl-card-gold">
                <h3 style={{ color: 'var(--gold-300)', marginBottom: '0.75rem' }}>{board.title}</h3>
                {board.items.length > 0 ? (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
                    {board.items.map((item, idx) => (
                      <div key={item.player_id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderBottom: '1px solid rgba(255,255,255,0.06)', paddingBottom: '0.4rem', fontSize: '0.88rem' }}>
                        <span>
                          <strong style={{ color: 'var(--gold-400)', marginRight: '0.45rem' }}>{idx + 1}.</strong>
                          <Link to={`/players/${item.player_id}`} style={{ fontWeight: 600 }}>{item.full_name}</Link>
                        </span>
                        <span className="badge badge-blue">{board.val(item)}</span>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.84rem' }}>Insufficient verified data yet.</p>
                )}
              </div>
            ))}
          </div>
        ) : tab === 'batting' ? (
          <div className="data-table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Player</th>
                  <th>Team</th>
                  <th>M</th>
                  <th>Inn</th>
                  <th>Runs</th>
                  <th>HS</th>
                  <th>Avg</th>
                  <th>SR</th>
                  <th>50s</th>
                  <th>100s</th>
                  <th>4s</th>
                  <th>6s</th>
                </tr>
              </thead>
              <tbody>
                {stats.batting.map((b) => (
                  <tr key={b.player_id}>
                    <td><Link to={`/players/${b.player_id}`}><strong>{b.full_name}</strong></Link></td>
                    <td>{b.team_short_code || b.team_name || '—'}</td>
                    <td>{b.matches}</td>
                    <td>{b.innings}</td>
                    <td><strong style={{ color: 'var(--gold-300)' }}>{b.total_runs}</strong></td>
                    <td>{b.highest_score}</td>
                    <td>{b.batting_average}</td>
                    <td>{b.strike_rate}</td>
                    <td>{b.fifties}</td>
                    <td>{b.hundreds}</td>
                    <td>{b.fours}</td>
                    <td>{b.sixes}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : tab === 'bowling' ? (
          <div className="data-table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Player</th>
                  <th>Team</th>
                  <th>M</th>
                  <th>Overs</th>
                  <th>Maidens</th>
                  <th>Runs</th>
                  <th>Wickets</th>
                  <th>Best</th>
                  <th>Econ</th>
                  <th>Avg</th>
                </tr>
              </thead>
              <tbody>
                {stats.bowling.map((bw) => (
                  <tr key={bw.player_id}>
                    <td><Link to={`/players/${bw.player_id}`}><strong>{bw.full_name}</strong></Link></td>
                    <td>{bw.team_short_code || bw.team_name || '—'}</td>
                    <td>{bw.matches}</td>
                    <td>{bw.overs}</td>
                    <td>{bw.maidens}</td>
                    <td>{bw.runs_conceded}</td>
                    <td><strong style={{ color: 'var(--gold-300)' }}>{bw.wickets}</strong></td>
                    <td>{bw.best_figures || '—'}</td>
                    <td>{bw.economy_rate}</td>
                    <td>{bw.bowling_average ?? '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="data-table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Player</th>
                  <th>Team</th>
                  <th>M</th>
                  <th>Catches</th>
                  <th>Run-Outs</th>
                  <th>Stumpings</th>
                  <th>Total</th>
                </tr>
              </thead>
              <tbody>
                {stats.fielding.map((f) => (
                  <tr key={f.player_id}>
                    <td><Link to={`/players/${f.player_id}`}><strong>{f.full_name}</strong></Link></td>
                    <td>{f.team_short_code || '—'}</td>
                    <td>{f.matches}</td>
                    <td><strong style={{ color: 'var(--gold-300)' }}>{f.catches}</strong></td>
                    <td>{f.run_outs}</td>
                    <td>{f.stumpings}</td>
                    <td>{f.total_dismissals}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
