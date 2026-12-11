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
            <stop offset="0%" stopColor="#0b1633" />
            <stop offset="60%" stopColor="#12327a" />
            <stop offset="100%" stopColor="#1d4ed8" />
          </linearGradient>
          <linearGradient id="tplGoldGrad" x1="10" y1="6" x2="54" y2="58" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#fef08a" />
            <stop offset="50%" stopColor="#f59e0b" />
            <stop offset="100%" stopColor="#b45309" />
          </linearGradient>
        </defs>
        {/* Shield */}
        <path
          d="M32 3L57 12V31C57 46 46.2 56.8 32 61C17.8 56.8 7 46 7 31V12L32 3Z"
          fill="url(#tplShieldGrad)"
          stroke="url(#tplGoldGrad)"
          strokeWidth="2.8"
        />
        {/* Hills crown */}
        <path
          d="M15 16L22 11L27 15L32 9L37 15L42 11L49 16"
          stroke="url(#tplGoldGrad)"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        {/* Cricket stumps */}
        <path d="M24 23V44M32 21V44M40 23V44" stroke="#f8fafc" strokeWidth="2.5" strokeLinecap="round" />
        <path d="M22 22L32 19.5L42 22" stroke="url(#tplGoldGrad)" strokeWidth="2.4" strokeLinecap="round" />
        {/* Cricket ball */}
        <circle cx="44" cy="41" r="6.5" fill="url(#tplGoldGrad)" stroke="#060d1f" strokeWidth="1.5" />
        <path d="M40 37.5C42.5 39.5 45.5 41.5 48 44.5" stroke="#060d1f" strokeWidth="1.4" strokeLinecap="round" />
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
            TPL <span style={{ color: 'var(--gold-400)' }}>T20</span>
          </div>
          {!compact && (
            <div
              style={{
                fontSize: '0.62rem',
                fontWeight: 600,
                letterSpacing: '0.16em',
                color: 'var(--gold-300)',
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
