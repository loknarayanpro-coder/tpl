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
          padding: '3px 7px',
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
            height,
            width: 'auto',
            objectFit: 'contain',
            display: 'block',
          }}
        />
      </div>
      {showText && !compact && (
        <div style={{ lineHeight: 1.08, minWidth: 0 }}>
          <div
            style={{
              fontFamily: 'var(--font-display)',
              fontWeight: 800,
              fontStyle: 'italic',
              fontSize: 'clamp(1.04rem, 4.6vw, 1.5rem)',
              lineHeight: 1.02,
              letterSpacing: '0.035em',
              color: '#ffffff',
              textTransform: 'uppercase',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            TIRUPATI PREMIER LEAGUE
          </div>
          <div
            style={{
              fontSize: 'clamp(0.56rem, 2.25vw, 0.72rem)',
              fontWeight: 700,
              letterSpacing: '0.07em',
              color: '#bfdbfe',
              textTransform: 'uppercase',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            Mana District • Mana Team • Mana Match
          </div>
        </div>
      )}
    </div>
  );
}
