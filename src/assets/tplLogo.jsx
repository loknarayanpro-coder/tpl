import React from 'react';

export function TplLogo({ size = 44, showText = true, compact = false }) {
  return (
    <div className="tpl-brand-lockup" style={{ display: 'inline-flex', alignItems: 'center', gap: compact ? '0.55rem' : '0.75rem' }}>
      <svg
        width={size}
        height={size}
        viewBox="0 0 64 64"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
        aria-label="Tirupati Premier League Emblem"
      >
        <defs>
          <linearGradient id="tplShieldGrad" x1="6" y1="4" x2="58" y2="60" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#0b2463" />
            <stop offset="60%" stopColor="#1644b0" />
            <stop offset="100%" stopColor="#2563eb" />
          </linearGradient>
          <linearGradient id="tplSilverBlueGrad" x1="10" y1="6" x2="54" y2="58" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#ffffff" />
            <stop offset="55%" stopColor="#93c5fd" />
            <stop offset="100%" stopColor="#3b82f6" />
          </linearGradient>
        </defs>
        <path
          d="M32 3L57 12V31C57 46 46.2 56.8 32 61C17.8 56.8 7 46 7 31V12L32 3Z"
          fill="url(#tplShieldGrad)"
          stroke="url(#tplSilverBlueGrad)"
          strokeWidth="2.8"
        />
        <path
          d="M15 16L22 11L27 15L32 9L37 15L42 11L49 16"
          stroke="#93c5fd"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <path d="M24 23V44M32 21V44M40 23V44" stroke="#ffffff" strokeWidth="2.5" strokeLinecap="round" />
        <path d="M22 22L32 19.5L42 22" stroke="#93c5fd" strokeWidth="2.4" strokeLinecap="round" />
        <circle cx="44" cy="41" r="6.5" fill="#ffffff" stroke="#0b2463" strokeWidth="1.5" />
        <path d="M40 37.5C42.5 39.5 45.5 41.5 48 44.5" stroke="#1d4ed8" strokeWidth="1.4" strokeLinecap="round" />
      </svg>
      {showText && (
        <div style={{ lineHeight: 1 }}>
          <div
            style={{
              fontFamily: 'var(--font-display)',
              fontWeight: 800,
              fontSize: compact ? '1.15rem' : '1.35rem',
              letterSpacing: '0.06em',
              color: '#ffffff',
            }}
          >
            TPL <span style={{ color: '#93c5fd' }}>T20</span>
          </div>
          {!compact && (
            <div
              style={{
                fontSize: '0.62rem',
                fontWeight: 600,
                letterSpacing: '0.16em',
                color: '#dbeafe',
                textTransform: 'uppercase',
                marginTop: '2px',
              }}
            >
              Tirupati Premier League
            </div>
          )}
        </div>
      )}
    </div>
  );
}
