import React from 'react';

export function TplLogo({ size = 44, showText = true, compact = false }) {
  const height = compact ? Math.max(36, size - 4) : Math.max(44, size);

  return (
    <div
      className="tpl-brand-lockup"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: '0.6rem',
      }}
    >
      <div
        style={{
          background: '#ffffff',
          borderRadius: '10px',
          padding: '3px 8px',
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          boxShadow: '0 2px 10px rgba(7, 25, 71, 0.25)',
          border: '1px solid rgba(255, 255, 255, 0.9)',
        }}
      >
        <img
          src="/tpl-logo.jpg"
          alt="Tirupati Premier League (TPL) — Season 1"
          style={{
            height,
            width: 'auto',
            objectFit: 'contain',
            display: 'block',
          }}
        />
      </div>
      {showText && !compact && (
        <div className="desktop-only" style={{ lineHeight: 1.1 }}>
          <div
            style={{
              fontFamily: 'var(--font-display)',
              fontWeight: 800,
              fontSize: '1.15rem',
              letterSpacing: '0.05em',
              color: '#ffffff',
            }}
          >
            TIRUPATI <span style={{ color: '#93c5fd' }}>TPL</span>
          </div>
          <div
            style={{
              fontSize: '0.6rem',
              fontWeight: 600,
              letterSpacing: '0.14em',
              color: '#dbeafe',
              textTransform: 'uppercase',
            }}
          >
            Premier League
          </div>
        </div>
      )}
    </div>
  );
}
