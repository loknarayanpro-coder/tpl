import React from 'react';
import { NavLink, Outlet, Link } from 'react-router-dom';
import {
  LayoutDashboard, UserPlus, Shield, Users, Gavel, Calendar,
  ClipboardList, Trophy, Newspaper, Mail, Settings, LogOut, ArrowLeft, Eye,
} from 'lucide-react';
import { useAuth } from '../../auth/AuthContext';

export function AdminLayout() {
  const { user, roles, isAdmin, isSuperAdmin, signOut } = useAuth();

  const navItems = [
    { to: '/admin', label: 'Overview', icon: LayoutDashboard, end: true, show: true },
    { to: '/admin/registrations', label: 'Registrations', icon: UserPlus, show: isAdmin },
    { to: '/admin/teams', label: 'Teams (10)', icon: Shield, show: isAdmin },
    { to: '/admin/players', label: 'Players', icon: Users, show: isAdmin },
    { to: '/players', label: 'Player Directory', icon: Eye, show: isAdmin },
    { to: '/admin/auction', label: 'Auction', icon: Gavel, show: isAdmin },
    { to: '/admin/matches', label: 'Fixtures & Matches', icon: Calendar, show: isAdmin },
    { to: '/admin/scorecards', label: 'Scorecards & Scoring', icon: ClipboardList, show: true },
    { to: '/admin/points-table', label: 'Points Table', icon: Trophy, show: true },
    { to: '/admin/content', label: 'Content & About', icon: Newspaper, show: isAdmin },
    { to: '/admin/messages', label: 'Contact Messages', icon: Mail, show: isAdmin },
    { to: '/admin/settings', label: isSuperAdmin ? 'Settings & Roles' : 'Settings', icon: Settings, show: isAdmin },
  ];

  return (
    <div className="admin-shell">
      <aside className="admin-sidebar no-print">
        <div className="admin-sidebar-top">
          <div style={{ minWidth: 0 }}>
            <div className="section-eyebrow" style={{ color: '#93c5fd', marginBottom: '0.15rem' }}>TPL Control Panel</div>
            <div style={{ fontSize: '0.78rem', color: '#e2e8f0', wordBreak: 'break-all' }}>{user?.email}</div>
            <div style={{ display: 'flex', gap: '0.3rem', flexWrap: 'wrap', marginTop: '0.3rem' }}>
              {roles.map((r) => (
                <span key={r} className="badge badge-gold">{r.replace('_', ' ')}</span>
              ))}
            </div>
          </div>

          <div className="admin-mobile-actions">
            <Link to="/" className="admin-ghost-btn" aria-label="View Public Site">
              <ArrowLeft size={14} /> Site
            </Link>
            <button type="button" className="btn btn-danger btn-sm" style={{ minHeight: 36, padding: '0.35rem 0.65rem' }} onClick={signOut} aria-label="Sign Out">
              <LogOut size={14} />
            </button>
          </div>
        </div>

        <nav className="admin-nav" aria-label="Admin sections">
          {navItems.filter((i) => i.show).map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                end={item.end}
                className={({ isActive }) => `admin-nav-item ${isActive ? 'active' : ''}`}
              >
                <Icon size={17} /> {item.label}
              </NavLink>
            );
          })}
        </nav>

        <div className="admin-sidebar-footer">
          <Link to="/" className="admin-ghost-btn">
            <ArrowLeft size={14} /> Public Site
          </Link>
          <button type="button" className="btn btn-danger btn-sm" onClick={signOut}>
            <LogOut size={14} /> Sign Out
          </button>
        </div>
      </aside>

      <div className="admin-main">
        <Outlet />
      </div>
    </div>
  );
}
