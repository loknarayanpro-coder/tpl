import React from 'react';
import { Link } from 'react-router-dom';
import { ChevronRight, Home } from 'lucide-react';

export function Breadcrumbs({ items = [] }) {
  return (
    <nav className="breadcrumbs no-print" aria-label="Breadcrumb">
      <Link to="/" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}>
        <Home size={14} /> Home
      </Link>
      {items.map((item, idx) => (
        <React.Fragment key={item.label || idx}>
          <ChevronRight size={14} style={{ opacity: 0.6 }} />
          {item.to && idx < items.length - 1 ? (
            <Link to={item.to}>{item.label}</Link>
          ) : (
            <span style={{ color: 'var(--gold-300)', fontWeight: 600 }}>{item.label}</span>
          )}
        </React.Fragment>
      ))}
    </nav>
  );
}
