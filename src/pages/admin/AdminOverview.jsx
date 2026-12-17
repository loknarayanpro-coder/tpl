import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { UserPlus, Users, Gavel, Newspaper, Settings, Eye } from 'lucide-react';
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

  const kpis = [
    { label: 'Total Registrations', value: stats ? stats.totalRegistrations : '—', to: '/admin/registrations' },
    { label: 'Pending Applications', value: stats ? stats.pendingApplications : '—', to: '/admin/registrations' },
    { label: 'Approved Players', value: stats ? stats.approvedPlayers : '—', to: '/admin/players' },
    { label: 'Rejected Players', value: stats ? stats.rejectedPlayers : '—', to: '/admin/registrations' },
    { label: 'Franchise Teams', value: stats ? stats.teamCount : '—', to: '/admin/teams' },
    { label: 'Auction Sold', value: stats ? stats.auctionSoldCount : '—', to: '/admin/auction' },
    { label: 'Upcoming Matches', value: stats ? stats.upcomingMatches : '—', to: '/admin/matches' },
    { label: 'Completed Matches', value: stats ? stats.completedMatches : '—', to: '/admin/matches' },
  ];

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Command Center</div>
          <h1 className="section-title">Tournament Overview</h1>
        </div>
        <Link to="/admin/scorecards" className="btn btn-gold btn-sm">Open Scorecard Editor</Link>
      </div>

      {isAdmin && (
        <div className="admin-quick-actions" aria-label="Quick admin shortcuts">
          <Link to="/admin/registrations" className="admin-quick-link"><UserPlus size={16} color="#1d4ed8" /> Registrations</Link>
          <Link to="/admin/players" className="admin-quick-link"><Users size={16} color="#1d4ed8" /> Manage Players</Link>
          <Link to="/players" className="admin-quick-link"><Eye size={16} color="#1d4ed8" /> Player Directory</Link>
          <Link to="/admin/auction" className="admin-quick-link"><Gavel size={16} color="#1d4ed8" /> Auction Desk</Link>
          <Link to="/admin/content" className="admin-quick-link"><Newspaper size={16} color="#1d4ed8" /> Content & News</Link>
          <Link to="/admin/settings" className="admin-quick-link"><Settings size={16} color="#1d4ed8" /> Settings</Link>
        </div>
      )}

      <div className="kpi-grid">
        {kpis.map((k) => (
          <Link key={k.label} to={k.to} className="kpi-card tpl-card-hover">
            <div className="kpi-value">{k.value}</div>
            <div className="kpi-label">{k.label}</div>
          </Link>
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
