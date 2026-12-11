import React from 'react';

/**
 * Original TPL Broadcast Illustrations — Obsidian Black & Championship Gold Edition
 */

export function HeroRayBursts() {
  return (
    <div className="hero-rays" aria-hidden="true">
      <svg className="hero-ray-left" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayL" x1="0" y1="0" x2="360" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#fde68a" stopOpacity="0.9" />
            <stop offset="48%" stopColor="#f59e0b" stopOpacity="0.72" />
            <stop offset="100%" stopColor="#f59e0b" stopOpacity="0.02" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <path
            key={i}
            d={`M ${-40 + i * 26} -30 Q ${125 + i * 15} 195 ${10 + i * 44} 470`}
            stroke="url(#rayL)"
            strokeWidth={13 - i * 1.1}
            strokeLinecap="round"
            opacity={0.75 - i * 0.08}
          />
        ))}
        <circle cx="90" cy="390" r="8" fill="#fbbf24" opacity="0.55" />
        <circle cx="152" cy="425" r="10" fill="#d97706" opacity="0.45" />
      </svg>

      <svg className="hero-ray-right" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayR" x1="420" y1="0" x2="60" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#fef08a" stopOpacity="0.9" />
            <stop offset="48%" stopColor="#f59e0b" stopOpacity="0.7" />
            <stop offset="100%" stopColor="#f59e0b" stopOpacity="0.02" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <path
            key={i}
            d={`M ${460 - i * 26} -30 Q ${295 - i * 15} 195 ${410 - i * 44} 470`}
            stroke="url(#rayR)"
            strokeWidth={13 - i * 1.1}
            strokeLinecap="round"
            opacity={0.75 - i * 0.08}
          />
        ))}
        <circle cx="325" cy="385" r="9" fill="#fde68a" opacity="0.55" />
        <circle cx="264" cy="420" r="10" fill="#f59e0b" opacity="0.48" />
      </svg>
    </div>
  );
}

/**
 * Centerpiece artwork for the Main Left Hero Card (Obsidian & Gold Stadium)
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
          <stop offset="0%" stopColor="#3b2809" stopOpacity="0.95" />
          <stop offset="48%" stopColor="#161822" stopOpacity="0.96" />
          <stop offset="100%" stopColor="#08090d" stopOpacity="1" />
        </radialGradient>
        <linearGradient id="goldMetallic" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#fef08a" />
          <stop offset="45%" stopColor="#f59e0b" />
          <stop offset="100%" stopColor="#92400e" />
        </linearGradient>
        <linearGradient id="scrimBottom" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#050609" stopOpacity="0" />
          <stop offset="55%" stopColor="#050609" stopOpacity="0.48" />
          <stop offset="100%" stopColor="#050609" stopOpacity="0.96" />
        </linearGradient>
      </defs>

      <rect width="900" height="460" fill="url(#heroGlow)" />

      {/* Warm Gold Stadium Floodlights */}
      <polygon points="120,0 380,320 260,320" fill="#f59e0b" opacity="0.06" />
      <polygon points="780,0 520,320 640,320" fill="#fde68a" opacity="0.08" />
      <circle cx="450" cy="185" r="195" stroke="#f59e0b" strokeOpacity="0.16" strokeWidth="1.5" />
      <circle cx="450" cy="185" r="145" stroke="#fbbf24" strokeOpacity="0.22" strokeWidth="1.5" strokeDasharray="6 6" />

      {/* Stadium bowl silhouette */}
      <path d="M40 355 Q450 250 860 355 L900 460 L0 460 Z" fill="#0d0e14" opacity="0.82" />
      <path d="M90 365 Q450 280 810 365" stroke="#f59e0b" strokeOpacity="0.28" strokeWidth="2" />

      {/* Giant Watermark Season Typography */}
      <text
        x="450"
        y="175"
        textAnchor="middle"
        fill="#fbbf24"
        fillOpacity="0.07"
        fontSize="118"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="10"
      >
        TPL {seasonYear}
      </text>

      {/* Championship Gold Trophy */}
      <g transform="translate(565, 58)">
        <ellipse cx="115" cy="242" rx="68" ry="12" fill="#f59e0b" fillOpacity="0.24" />
        <path d="M72 34H158V104C158 148 139 178 115 184C91 178 72 148 72 104V34Z" fill="url(#goldMetallic)" fillOpacity="0.92" stroke="#fef08a" strokeWidth="2.5" />
        <path d="M72 50H36C36 86 52 108 72 112M158 50H194C194 86 178 108 158 112" stroke="url(#goldMetallic)" strokeWidth="7" strokeLinecap="round" />
        <rect x="103" y="184" width="24" height="36" fill="url(#goldMetallic)" />
        <path d="M74 220H156L164 240H66L74 220Z" fill="url(#goldMetallic)" stroke="#fef08a" strokeWidth="1.8" />
        <path d="M104 72V122M115 66V122M126 72V122" stroke="#090a0f" strokeWidth="3.5" strokeLinecap="round" opacity="0.6" />
      </g>

      <rect width="900" height="460" fill="url(#scrimBottom)" />
    </svg>
  );
}

/**
 * Distinct 16:9 Broadcast Card Thumbnails (Obsidian + Gold + Accent Motifs)
 */
export function BroadcastCardArtwork({ variant = 'trophy', label = 'TPL 2026', badge = '' }) {
  return (
    <svg
      viewBox="0 0 320 180"
      xmlns="http://www.w3.org/2000/svg"
      style={{ width: '100%', height: '100%', display: 'block' }}
      preserveAspectRatio="xMidYMid slice"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={`bg-${variant}`} x1="0" y1="0" x2="1" y2="1">
          {variant === 'auction' && (<><stop offset="0%" stopColor="#2a1f0a" /><stop offset="100%" stopColor="#0a0b10" /></>)}
          {variant === 'registration' && (<><stop offset="0%" stopColor="#1e202b" /><stop offset="100%" stopColor="#08090d" /></>)}
          {variant === 'teams' && (<><stop offset="0%" stopColor="#251a10" /><stop offset="100%" stopColor="#090a0f" /></>)}
          {variant === 'match' && (<><stop offset="0%" stopColor="#0e261f" /><stop offset="100%" stopColor="#080a0e" /></>)}
          {(variant === 'trophy' || !['auction', 'registration', 'teams', 'match'].includes(variant)) && (
            <><stop offset="0%" stopColor="#261d0b" /><stop offset="100%" stopColor="#08090d" /></>
          )}
        </linearGradient>
      </defs>

      <rect width="320" height="180" fill={`url(#bg-${variant})`} />

      {variant === 'registration' && (
        <g opacity="0.92">
          <circle cx="255" cy="90" r="64" fill="#f59e0b" fillOpacity="0.12" stroke="#fbbf24" strokeOpacity="0.4" />
          <path d="M255 44L286 56V86C286 106 273 121 255 128C237 121 224 106 224 86V56L255 44Z" fill="#f59e0b" fillOpacity="0.9" stroke="#fef08a" strokeWidth="2" />
          <path d="M244 86L252 94L268 76" stroke="#06070a" strokeWidth="4.5" strokeLinecap="round" strokeLinejoin="round" />
        </g>
      )}

      {variant === 'auction' && (
        <g opacity="0.92">
          <circle cx="245" cy="90" r="66" fill="#f59e0b" fillOpacity="0.12" />
          <rect x="215" y="54" width="52" height="24" rx="5" transform="rotate(-25 215 54)" fill="#fbbf24" stroke="#fef08a" strokeWidth="2" />
          <rect x="242" y="75" width="12" height="62" rx="4" transform="rotate(-25 242 75)" fill="#fde68a" />
          <rect x="198" y="132" width="84" height="12" rx="6" fill="#f59e0b" fillOpacity="0.55" />
        </g>
      )}

      {variant === 'teams' && (
        <g opacity="0.9">
          <circle cx="245" cy="90" r="62" fill="#f59e0b" fillOpacity="0.1" />
          {[
            { x: 205, y: 48, c: '#d97706' },
            { x: 245, y: 42, c: '#fbbf24' },
            { x: 285, y: 48, c: '#10b981' },
            { x: 225, y: 92, c: '#f59e0b' },
            { x: 265, y: 92, c: '#eab308' },
          ].map((s, idx) => (
            <path
              key={idx}
              d={`M${s.x} ${s.y}L${s.x + 16} ${s.y + 6}V${s.y + 20}C${s.x + 16} ${s.y + 30} ${s.x + 8} ${s.y + 37} ${s.x} ${s.y + 40}C${s.x - 8} ${s.y + 37} ${s.x - 16} ${s.y + 30} ${s.x - 16} ${s.y + 20}V${s.y + 6}L${s.x} ${s.y}Z`}
              fill={s.c}
              stroke="#fef08a"
              strokeWidth="1.4"
              strokeOpacity="0.75"
            />
          ))}
        </g>
      )}

      {variant === 'match' && (
        <g opacity="0.92">
          <path d="M170 180 L250 92 L320 180 Z" fill="#10b981" fillOpacity="0.18" />
          <path d="M235 66V134M250 60V134M265 66V134" stroke="#f8fafc" strokeWidth="4" strokeLinecap="round" />
          <path d="M231 63L250 57L269 63" stroke="#fbbf24" strokeWidth="4" strokeLinecap="round" />
          <circle cx="288" cy="78" r="14" fill="#ef4444" stroke="#fde68a" strokeWidth="2" />
        </g>
      )}

      {(variant === 'trophy' || !['auction', 'registration', 'teams', 'match'].includes(variant)) && (
        <g opacity="0.92">
          <circle cx="248" cy="90" r="64" fill="#f59e0b" fillOpacity="0.12" stroke="#fbbf24" strokeOpacity="0.35" />
          <path d="M224 52H272V86C272 104 261 117 248 120C235 117 224 104 224 86V52Z" fill="#f59e0b" stroke="#fef08a" strokeWidth="2" />
          <path d="M224 60H208C208 76 215 86 224 88M272 60H288C288 76 281 86 272 88" stroke="#fbbf24" strokeWidth="3.5" strokeLinecap="round" />
          <path d="M248 120V138M230 138H266" stroke="#fef08a" strokeWidth="4" strokeLinecap="round" />
        </g>
      )}

      <text
        x="18"
        y="86"
        fill="#fbbf24"
        fontSize="14"
        fontWeight="700"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="1.6"
      >
        {(badge || 'TPL T20').toUpperCase()}
      </text>
      <text
        x="18"
        y="114"
        fill="#ffffff"
        fontSize="24"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="0.6"
      >
        {label.toUpperCase().slice(0, 20)}
      </text>
    </svg>
  );
}
