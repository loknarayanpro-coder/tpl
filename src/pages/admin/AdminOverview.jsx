import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { usePageMeta } from '../../utils/seo';
import { getAdminOverviewStats, getAuditLogs } from '../../services/adminService';
import { formatDate } from '../../utils/formatters';
import { useAuth } from '../../auth/AuthContext';

export function AdminOverview() {
  usePageMeta('Admin Dashboard', 'TPL administrative overview and KPIs.');
  const { isAdmin } = useAuth();
  const [stats, setStats] = useState(null);
  const [logs, setLogs] = useState([]);

  useEffect(() => {
    getAdminOverviewStats().then(setStats).catch(() => {});
    if (isAdmin) {
      getAuditLogs().then(setLogs).catch(() => {});
    }
  }, [isAdmin]);

  const kpis = stats
    ? [
        { label: 'Total Registrations', value: stats.totalRegistrations },
        { label: 'Pending Applications', value: stats.pendingApplications },
        { label: 'Approved Players', value: stats.approvedPlayers },
        { label: 'Rejected Players', value: stats.rejectedPlayers },
        { label: 'Franchise Teams', value: stats.teamCount },
        { label: 'Auction Sold', value: stats.auctionSoldCount },
        { label: 'Upcoming Matches', value: stats.upcomingMatches },
        { label: 'Completed Matches', value: stats.completedMatches },
      ]
    : [];

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Command Center</div>
          <h1 className="section-title">Tournament Overview</h1>
        </div>
        <Link to="/admin/scorecards" className="btn btn-gold btn-sm">Open Scorecard Editor</Link>
      </div>

      <div className="kpi-grid">
        {kpis.map((k) => (
          <div key={k.label} className="kpi-card">
            <div className="kpi-value">{k.value}</div>
            <div className="kpi-label">{k.label}</div>
          </div>
        ))}
      </div>

      {isAdmin && (
        <div className="tpl-card">
          <h3 style={{ marginBottom: '0.75rem' }}>Recent Administrative Audit Logs</h3>
          {logs.length > 0 ? (
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Time</th>
                    <th>Actor</th>
                    <th>Role</th>
                    <th>Action</th>
                    <th>Entity</th>
                  </tr>
                </thead>
                <tbody>
                  {logs.slice(0, 12).map((l) => (
                    <tr key={l.id}>
                      <td>{formatDate(l.created_at)}</td>
                      <td>{l.actor_email || 'System'}</td>
                      <td><span className="badge badge-blue">{l.actor_role || 'admin'}</span></td>
                      <td><strong>{l.action}</strong></td>
                      <td>{l.entity_table}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.88rem' }}>
              Administrative actions (approvals, settings changes, role assignments) are recorded here automatically.
            </p>
          )}
        </div>
      )}
    </div>
  );
}
