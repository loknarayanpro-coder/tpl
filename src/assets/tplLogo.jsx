import React from 'react';

export function TplLogo({ size = 44, showText = true, compact = false }) {
  const height = compact ? Math.max(36, size - 4) : Math.max(44, size);

  return (
    <div
      className="tpl-brand-lockup"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: '0.55rem',
        minWidth: 0,
      }}
    >
      <div
        style={{
          background: '#ffffff',
          borderRadius: '10px',
          padding: '2px 6px',
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          boxShadow: '0 2px 10px rgba(7, 25, 71, 0.25)',
          border: '1px solid rgba(255, 255, 255, 0.9)',
          flexShrink: 0,
        }}
      >
        <img
          src="/tpl-logo.jpg"
          alt="Tirupati Premier League (TPL) — Season 1"
          style={{
            height: compact ? height : `clamp(34px, 8.5vw, ${height}px)`,
            width: 'auto',
            objectFit: 'contain',
            display: 'block',
          }}
        />
      </div>
      {showText && !compact && (
        <div className="tpl-brand-text">
          <div className="tpl-brand-title">
            TIRUPATI PREMIER LEAGUE
          </div>
          <div className="tpl-brand-sub">
            Mana District • Mana Team • Mana Match
          </div>
        </div>
      )}
    </div>
  );
}
