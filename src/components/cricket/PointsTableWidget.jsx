import React from 'react';
import { Link } from 'react-router-dom';
import { TeamEmblem } from '../../assets/teamLogos';
import { formatNRR, ballsToOversString } from '../../utils/cricketMath';

function formatTeamScore(runs, balls) {
  const r = Number(runs || 0);
  const b = Number(balls || 0);
  if (r === 0 && b === 0) return '—';
  return `${r} (${ballsToOversString(b)} ov)`;
}

export function PointsTableWidget({ rows = [], compact = false }) {
  const displayRows = compact ? rows.slice(0, 10) : rows;

  return (
    <div className="data-table-wrap">
      <table className="data-table">
        <thead>
          <tr>
            <th>Pos</th>
            <th>Team</th>
            <th>M</th>
            <th>W</th>
            <th>L</th>
            <th>NR</th>
            <th>Team Score</th>
            {!compact && <th>Against</th>}
            <th>Pts</th>
            <th>NRR</th>
            {!compact && <th>Status</th>}
          </tr>
        </thead>
        <tbody>
          {displayRows.map((row, index) => {
            const t = row.team || {};
            return (
              <tr key={row.team_id || index}>
                <td>
                  <strong style={{ color: row.is_qualified ? 'var(--gold-300)' : 'inherit' }}>
                    {index + 1}
                  </strong>
                </td>
                <td>
                  <Link
                    to={t.slug ? `/teams/${t.slug}` : '/teams'}
                    style={{ display: 'inline-flex', alignItems: 'center', gap: '0.6rem', fontWeight: 600 }}
                  >
                    <TeamEmblem
                      shortCode={t.short_code}
                      primaryColor={t.primary_color}
                      secondaryColor={t.secondary_color}
                      logoUrl={t.logo_url}
                      size={28}
                      name={t.name}
                    />
                    <span style={{ display: 'inline-flex', flexDirection: 'column', lineHeight: 1.2 }}>
                      <span>{compact ? (t.short_code || t.name) : t.name}</span>
                      {row.group_name && (
                        <span style={{ fontSize: '0.7rem', color: 'var(--slate-400)', fontWeight: 600 }}>
                          {row.group_name}
                        </span>
                      )}
                    </span>
                  </Link>
                </td>
                <td>{row.matches_played}</td>
                <td><strong style={{ color: '#059669' }}>{row.won}</strong></td>
                <td><strong style={{ color: row.lost > 0 ? '#dc2626' : 'inherit' }}>{row.lost}</strong></td>
                <td>{row.no_result}</td>
                <td style={{ fontVariantNumeric: 'tabular-nums', whiteSpace: 'nowrap', fontWeight: 600 }}>
                  {formatTeamScore(row.runs_for, row.balls_faced)}
                </td>
                {!compact && (
                  <td style={{ fontVariantNumeric: 'tabular-nums', whiteSpace: 'nowrap' }}>
                    {formatTeamScore(row.runs_against, row.balls_bowled)}
                  </td>
                )}
                <td><strong style={{ color: 'var(--gold-300)' }}>{row.points}</strong></td>
                <td style={{ fontVariantNumeric: 'tabular-nums' }}>{formatNRR(row.net_run_rate)}</td>
                {!compact && (
                  <td>
                    {row.is_qualified ? (
                      <span className="badge badge-green">Q • Playoff Zone</span>
                    ) : (
                      <span className="badge badge-slate">—</span>
                    )}
                  </td>
                )}
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
