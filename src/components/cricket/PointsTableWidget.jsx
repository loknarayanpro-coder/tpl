import React from 'react';
import { Link } from 'react-router-dom';
import { TeamEmblem } from '../../assets/teamLogos';
import { formatNRR } from '../../utils/cricketMath';

export function PointsTableWidget({ rows = [], compact = false }) {
  const displayRows = compact ? rows.slice(0, 6) : rows;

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
                    <span>{compact ? (t.short_code || t.name) : t.name}</span>
                  </Link>
                </td>
                <td>{row.matches_played}</td>
                <td>{row.won}</td>
                <td>{row.lost}</td>
                <td>{row.no_result}</td>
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
