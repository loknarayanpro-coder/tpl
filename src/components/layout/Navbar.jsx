import React, { useEffect, useState } from 'react';
import { Link, NavLink, useNavigate } from 'react-router-dom';
import { Menu, X, Search, Shield, UserCheck, LogOut, ChevronDown } from 'lucide-react';
import { TplLogo } from '../../assets/tplLogo';
import { useAuth } from '../../auth/AuthContext';
import { getAdminOverviewStats, getAuditLogs } from '../../services/adminService';

const PRIMARY_NAV = [
  { to: '/news', label: 'News' },
  { to: '/gallery', label: 'Videos & Gallery' },
  { to: '/matches', label: 'Matches' },
  { to: '/teams', label: 'Teams' },
  { to: '/auction', label: 'Auction' },
];

const MORE_NAV = [
  { to: '/about', label: 'About TPL' },
  { to: '/fixtures', label: 'Fixtures & Schedule' },
  { to: '/points-table', label: 'Points Table' },
  { to: '/register/status', label: 'Track Application' },
  { to: '/sponsors', label: 'Sponsors & Partners' },
  { to: '/contact', label: 'Contact & FAQ' },
];

export function Navbar({ settings }) {
  const [mobileOpen, setMobileOpen] = useState(false);
  const [moreOpen, setMoreOpen] = useState(false);
  const [searchOpen, setSearchOpen] = useState(false);
  const [searchTerm, setSearchTerm] = useState('');
  const { user, isAdmin, isScorerOrAdmin, signOut } = useAuth();
  const navigate = useNavigate();

  useEffect(() => {
    if (!isScorerOrAdmin) return;
    getAdminOverviewStats().catch(() => {});
    if (isAdmin) {
      getAuditLogs().catch(() => {});
    }
  }, [isScorerOrAdmin, isAdmin]);

  const handleGlobalSearch = (e) => {
    e.preventDefault();
    const q = searchTerm.trim();
    if (!q) return;
    navigate(`/teams?q=${encodeURIComponent(q)}`);
    setMobileOpen(false);
    setSearchOpen(false);
  };

  return (
    <header className="tpl-navbar no-print">
      <div className="container tpl-nav-inner">
        <div className="tpl-nav-left">
          <Link to="/" onClick={() => setMobileOpen(false)} aria-label="Tirupati Premier League Home" className="tpl-brand-link">
            <TplLogo size={46} showText />
          </Link>

          <ul className="tpl-nav-links">
            {PRIMARY_NAV.map((item) => (
              <li key={item.to}>
                <NavLink
                  to={item.to}
                  className={({ isActive }) => `tpl-nav-link ${isActive ? 'active' : ''}`}
                >
                  {item.label}
                </NavLink>
              </li>
            ))}

            <li
              className="nav-more-wrap"
              onMouseEnter={() => setMoreOpen(true)}
              onMouseLeave={() => setMoreOpen(false)}
            >
              <button
                type="button"
                className="tpl-nav-link"
                style={{ background: 'none', border: 0, cursor: 'pointer', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}
                onClick={() => setMoreOpen((v) => !v)}
                aria-expanded={moreOpen}
              >
                More <ChevronDown size={14} />
              </button>
              {moreOpen && (
                <div className="nav-more-menu">
                  {MORE_NAV.map((m) => (
                    <NavLink
                      key={m.to}
                      to={m.to}
                      onClick={() => setMoreOpen(false)}
                      className={({ isActive }) => `nav-more-item ${isActive ? 'active' : ''}`}
                    >
                      {m.label}
                    </NavLink>
                  ))}
                </div>
              )}
            </li>
          </ul>
        </div>

        <div className="tpl-nav-actions desktop-only">
          {searchOpen ? (
            <form onSubmit={handleGlobalSearch} style={{ position: 'relative' }}>
              <input
                type="search"
                autoFocus
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                onBlur={() => { if (!searchTerm) setSearchOpen(false); }}
                placeholder="Search teams..."
                aria-label="Global franchise search"
                className="form-control"
                style={{ minHeight: 36, padding: '0.3rem 0.7rem 0.3rem 2rem', width: 170, fontSize: '0.82rem' }}
              />
              <Search size={14} style={{ position: 'absolute', left: 9, top: '50%', transform: 'translateY(-50%)', color: 'var(--slate-400)' }} />
            </form>
          ) : (
            <button
              type="button"
              className="btn btn-outline btn-sm"
              style={{ minHeight: 36, padding: '0.35rem 0.6rem', borderRadius: '999px' }}
              onClick={() => setSearchOpen(true)}
              aria-label="Search teams"
            >
              <Search size={15} />
            </button>
          )}

          <Link to="/register" className="btn btn-gold btn-sm" style={{ minHeight: 36, borderRadius: '999px' }}>
            {settings?.registration_open ? 'Register' : 'Season 2 Reg'}
          </Link>

          {isScorerOrAdmin ? (
            <Link to="/admin" className="btn btn-royal btn-sm" style={{ minHeight: 36, borderRadius: '999px' }}>
              <Shield size={14} /> Admin
            </Link>
          ) : user ? (
            <button type="button" className="btn btn-outline btn-sm" style={{ minHeight: 36, borderRadius: '999px' }} onClick={signOut}>
              <LogOut size={14} /> Sign Out
            </button>
          ) : (
            <Link to="/login" className="btn btn-outline btn-sm" style={{ minHeight: 36, borderRadius: '999px' }}>
              <UserCheck size={14} /> Login
            </Link>
          )}
        </div>

        <button
          type="button"
          className="mobile-menu-btn"
          aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
          aria-expanded={mobileOpen}
          onClick={() => setMobileOpen((v) => !v)}
        >
          {mobileOpen ? <X size={22} /> : <Menu size={22} />}
        </button>
      </div>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div className="mobile-drawer">
          <form onSubmit={handleGlobalSearch} style={{ display: 'flex', gap: '0.5rem', marginBottom: '0.35rem' }}>
            <input
              type="search"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="Search teams..."
              aria-label="Search teams"
              className="form-control"
              style={{ flex: 1, fontSize: '16px' }}
            />
            <button type="submit" className="btn btn-royal btn-sm">Search</button>
          </form>

          <div className="mobile-drawer-label">Menu</div>
          <div className="mobile-drawer-grid">
            {PRIMARY_NAV.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                onClick={() => setMobileOpen(false)}
                className={({ isActive }) => `tpl-nav-link ${isActive ? 'active' : ''}`}
              >
                {item.label}
              </NavLink>
            ))}
          </div>

          <div className="mobile-drawer-label" style={{ marginTop: '0.35rem' }}>More</div>
          <div className="mobile-drawer-grid">
            {MORE_NAV.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                onClick={() => setMobileOpen(false)}
                className={({ isActive }) => `tpl-nav-link ${isActive ? 'active' : ''}`}
              >
                {item.label}
              </NavLink>
            ))}
          </div>

          <div className="mobile-drawer-actions">
            <Link to="/register" onClick={() => setMobileOpen(false)} className="btn btn-gold" style={{ flex: '1 1 180px' }}>
              {settings?.registration_open ? 'Register Now' : 'Season 2 Reg'}
            </Link>
            {isScorerOrAdmin ? (
              <Link to="/admin" onClick={() => setMobileOpen(false)} className="btn btn-royal" style={{ flex: '1 1 140px' }}>
                Admin Panel
              </Link>
            ) : (
              <Link to="/login" onClick={() => setMobileOpen(false)} className="btn btn-outline" style={{ flex: '1 1 140px', color: '#ffffff', borderColor: 'rgba(255,255,255,0.38)' }}>
                Admin Login
              </Link>
            )}
          </div>
        </div>
      )}
    </header>
  );
}
