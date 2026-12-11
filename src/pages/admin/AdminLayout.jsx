import React from 'react';
import { NavLink, Outlet, Link } from 'react-router-dom';
import {
  LayoutDashboard, UserPlus, Shield, Users, Gavel, Calendar,
  ClipboardList, Trophy, Newspaper, Mail, Settings, LogOut, ArrowLeft,
} from 'lucide-react';
import { useAuth } from '../../auth/AuthContext';

export function AdminLayout() {
  const { user, roles, isAdmin, isSuperAdmin, signOut } = useAuth();

  const navItems = [
    { to: '/admin', label: 'Overview', icon: LayoutDashboard, end: true, show: true },
    { to: '/admin/registrations', label: 'Registrations', icon: UserPlus, show: isAdmin },
    { to: '/admin/teams', label: 'Teams (10)', icon: Shield, show: isAdmin },
    { to: '/admin/players', label: 'Players', icon: Users, show: isAdmin },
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
        <div style={{ marginBottom: '1rem', padding: '0 0.5rem' }}>
          <div className="section-eyebrow">TPL Control Panel</div>
          <div style={{ fontSize: '0.8rem', color: 'var(--slate-300)', wordBreak: 'break-all' }}>{user?.email}</div>
          <div style={{ display: 'flex', gap: '0.3rem', flexWrap: 'wrap', marginTop: '0.35rem' }}>
            {roles.map((r) => (
              <span key={r} className="badge badge-gold">{r.replace('_', ' ')}</span>
            ))}
          </div>
        </div>

        <nav className="admin-nav">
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

        <div style={{ marginTop: '1.5rem', borderTop: '1px solid rgba(255,255,255,0.08)', paddingTop: '1rem', display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
          <Link to="/" className="btn btn-outline btn-sm">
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
