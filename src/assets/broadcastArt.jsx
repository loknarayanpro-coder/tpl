import React from 'react';

/**
 * Original TPL Broadcast Illustrations — Crisp White & Royal Blue Edition
 */

export function HeroRayBursts() {
  return (
    <div className="hero-rays" aria-hidden="true">
      <svg className="hero-ray-left" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayL" x1="0" y1="0" x2="360" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#ffffff" stopOpacity="0.85" />
            <stop offset="50%" stopColor="#60a5fa" stopOpacity="0.7" />
            <stop offset="100%" stopColor="#2563eb" stopOpacity="0.04" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <path
            key={i}
            d={`M ${-40 + i * 26} -30 Q ${125 + i * 15} 195 ${10 + i * 44} 470`}
            stroke="url(#rayL)"
            strokeWidth={13 - i * 1.1}
            strokeLinecap="round"
            opacity={0.78 - i * 0.08}
          />
        ))}
        <circle cx="90" cy="390" r="8" fill="#93c5fd" opacity="0.65" />
        <circle cx="152" cy="425" r="10" fill="#ffffff" opacity="0.45" />
      </svg>

      <svg className="hero-ray-right" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayR" x1="420" y1="0" x2="60" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#ffffff" stopOpacity="0.85" />
            <stop offset="50%" stopColor="#60a5fa" stopOpacity="0.7" />
            <stop offset="100%" stopColor="#2563eb" stopOpacity="0.04" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <path
            key={i}
            d={`M ${460 - i * 26} -30 Q ${295 - i * 15} 195 ${410 - i * 44} 470`}
            stroke="url(#rayR)"
            strokeWidth={13 - i * 1.1}
            strokeLinecap="round"
            opacity={0.78 - i * 0.08}
          />
        ))}
        <circle cx="325" cy="385" r="9" fill="#93c5fd" opacity="0.65" />
        <circle cx="264" cy="420" r="10" fill="#ffffff" opacity="0.45" />
      </svg>
    </div>
  );
}

/**
 * Centerpiece artwork for the Main Left Hero Card (Royal Blue & Silver-White Stadium)
 */
export function HeroStadiumCenterpiece({ seasonYear = 2026 }) {
  return (
    <svg
      viewBox="0 0 900 460"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      style={{
        position: 'absolute',
        inset: 0,
        width: '100%',
        height: '100%',
        objectFit: 'cover',
        pointerEvents: 'none',
      }}
      preserveAspectRatio="xMidYMid slice"
      aria-hidden="true"
    >
      <defs>
        <radialGradient id="heroGlow" cx="62%" cy="36%" r="58%">
          <stop offset="0%" stopColor="#2563eb" stopOpacity="0.95" />
          <stop offset="52%" stopColor="#123896" stopOpacity="0.96" />
          <stop offset="100%" stopColor="#091d52" stopOpacity="1" />
        </radialGradient>
        <linearGradient id="silverCup" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#ffffff" />
          <stop offset="50%" stopColor="#dbeafe" />
          <stop offset="100%" stopColor="#60a5fa" />
        </linearGradient>
        <linearGradient id="scrimBottom" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#071947" stopOpacity="0" />
          <stop offset="55%" stopColor="#071947" stopOpacity="0.42" />
          <stop offset="100%" stopColor="#071947" stopOpacity="0.94" />
        </linearGradient>
      </defs>

      <rect width="900" height="460" fill="url(#heroGlow)" />

      {/* Stadium Floodlights */}
      <polygon points="120,0 380,320 260,320" fill="#ffffff" opacity="0.07" />
      <polygon points="780,0 520,320 640,320" fill="#93c5fd" opacity="0.1" />
      <circle cx="450" cy="185" r="195" stroke="#93c5fd" strokeOpacity="0.22" strokeWidth="1.5" />
      <circle cx="450" cy="185" r="145" stroke="#ffffff" strokeOpacity="0.22" strokeWidth="1.5" strokeDasharray="6 6" />

      {/* Stadium bowl silhouette */}
      <path d="M40 355 Q450 250 860 355 L900 460 L0 460 Z" fill="#0a205c" opacity="0.78" />
      <path d="M90 365 Q450 280 810 365" stroke="#93c5fd" strokeOpacity="0.35" strokeWidth="2" />

      {/* Giant Watermark Season Typography */}
      <text
        x="450"
        y="175"
        textAnchor="middle"
        fill="#ffffff"
        fillOpacity="0.08"
        fontSize="118"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="10"
      >
        TPL {seasonYear}
      </text>

      <rect width="900" height="460" fill="url(#scrimBottom)" />
    </svg>
  );
}

const CARD_MEDIA_MAP = {
  registration: '/images/cards/player-entry.jpg',
  auction: '/images/cards/auction-list.jpg',
  teams: '/images/cards/franchises-squads.jpg',
  match: '/images/cards/match-centre.jpg',
  trophy: '/images/tpl-trophy.jpg',
};

/**
 * Custom 16:9 Broadcast Card Thumbnails (Generated Photography + Royal Blue Framing)
 */
export function BroadcastCardArtwork({ variant = 'trophy', label = 'TPL 2026', badge = '', compact = false }) {
  const imageSrc = CARD_MEDIA_MAP[variant] || CARD_MEDIA_MAP.trophy;
  const imgPosition = variant === 'registration' || variant === 'trophy' ? 'center 22%' : 'center center';

  return (
    <div
      style={{
        position: 'relative',
        width: '100%',
        height: '100%',
        overflow: 'hidden',
        background: '#0b2463',
      }}
      aria-hidden="true"
    >
      <img
        src={imageSrc}
        alt=""
        loading="lazy"
        style={{
          width: '100%',
          height: '100%',
          objectFit: 'cover',
          objectPosition: imgPosition,
          display: 'block',
        }}
      />
      {!compact && label && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            background: 'linear-gradient(180deg, rgba(11,36,99,0.05) 35%, rgba(8,22,62,0.88) 100%)',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'flex-end',
            padding: '0.6rem 0.75rem',
          }}
        >
          {badge && (
            <span style={{ fontSize: '0.68rem', fontWeight: 700, color: '#bfdbfe', letterSpacing: '0.08em', textTransform: 'uppercase' }}>
              {badge}
            </span>
          )}
          <span style={{ fontSize: '0.96rem', fontWeight: 800, color: '#ffffff', textTransform: 'uppercase', letterSpacing: '0.02em', lineHeight: 1.15 }}>
            {label}
          </span>
        </div>
      )}
    </div>
  );
}
