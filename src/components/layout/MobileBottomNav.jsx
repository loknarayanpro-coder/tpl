import React from 'react';
import { NavLink } from 'react-router-dom';
import { Home, Shield, Calendar, BarChart3, UserPlus } from 'lucide-react';

const MOBILE_TABS = [
  { to: '/', label: 'Home', icon: Home, end: true },
  { to: '/teams', label: 'Teams', icon: Shield },
  { to: '/matches', label: 'Matches', icon: Calendar },
  { to: '/stats', label: 'Stats', icon: BarChart3 },
  { to: '/register', label: 'Register', icon: UserPlus },
];

export function MobileBottomNav() {
  return (
    <nav className="mobile-bottom-nav no-print" aria-label="Mobile quick navigation">
      {MOBILE_TABS.map((item) => {
        const Icon = item.icon;
        return (
          <NavLink
            key={item.to}
            to={item.to}
            end={item.end}
            className={({ isActive }) => `mobile-bottom-item ${isActive ? 'active' : ''}`}
          >
            <Icon size={20} strokeWidth={2.1} />
            <span>{item.label}</span>
          </NavLink>
        );
      })}
    </nav>
  );
}
