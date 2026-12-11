import React from 'react';

/**
 * Original TPL Broadcast Illustrations & Stadium Light Ray Bursts
 * Distinct visual compositions per card type (no repeated generic icons).
 */

export function HeroRayBursts() {
  return (
    <div className="hero-rays" aria-hidden="true">
      <svg className="hero-ray-left" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayL" x1="0" y1="0" x2="360" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#f97316" stopOpacity="0.95" />
            <stop offset="48%" stopColor="#ec4899" stopOpacity="0.88" />
            <stop offset="100%" stopColor="#2563eb" stopOpacity="0.05" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7, 8].map((i) => (
          <path
            key={i}
            d={`M ${-40 + i * 26} -30 Q ${125 + i * 15} 195 ${10 + i * 44} 470`}
            stroke="url(#rayL)"
            strokeWidth={15 - i * 1.1}
            strokeLinecap="round"
            opacity={0.9 - i * 0.08}
          />
        ))}
        <circle cx="90" cy="390" r="10" fill="#ec4899" opacity="0.75" />
        <circle cx="152" cy="425" r="13" fill="#f59e0b" opacity="0.65" />
        <circle cx="215" cy="435" r="8" fill="#a855f7" opacity="0.7" />
      </svg>

      <svg className="hero-ray-right" viewBox="0 0 420 500" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="rayR" x1="420" y1="0" x2="60" y2="460" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stopColor="#facc15" stopOpacity="0.95" />
            <stop offset="48%" stopColor="#22c55e" stopOpacity="0.82" />
            <stop offset="100%" stopColor="#2563eb" stopOpacity="0.05" />
          </linearGradient>
        </defs>
        {[0, 1, 2, 3, 4, 5, 6, 7, 8].map((i) => (
          <path
            key={i}
            d={`M ${460 - i * 26} -30 Q ${295 - i * 15} 195 ${410 - i * 44} 470`}
            stroke="url(#rayR)"
            strokeWidth={15 - i * 1.1}
            strokeLinecap="round"
            opacity={0.9 - i * 0.08}
          />
        ))}
        <circle cx="325" cy="385" r="11" fill="#facc15" opacity="0.75" />
        <circle cx="264" cy="420" r="13" fill="#10b981" opacity="0.68" />
        <circle cx="198" cy="435" r="9" fill="#38bdf8" opacity="0.72" />
      </svg>
    </div>
  );
}

/**
 * Centerpiece artwork for the Main Left Hero Card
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
        <radialGradient id="heroGlow" cx="55%" cy="38%" r="58%">
          <stop offset="0%" stopColor="#12758a" stopOpacity="0.95" />
          <stop offset="52%" stopColor="#10347a" stopOpacity="0.92" />
          <stop offset="100%" stopColor="#071336" stopOpacity="1" />
        </radialGradient>
        <linearGradient id="goldMetallic" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#fef08a" />
          <stop offset="45%" stopColor="#f59e0b" />
          <stop offset="100%" stopColor="#b45309" />
        </linearGradient>
        <linearGradient id="scrimBottom" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#050c24" stopOpacity="0" />
          <stop offset="55%" stopColor="#050c24" stopOpacity="0.45" />
          <stop offset="100%" stopColor="#050c24" stopOpacity="0.94" />
        </linearGradient>
      </defs>

      <rect width="900" height="460" fill="url(#heroGlow)" />

      {/* Stadium floodlight towers & beams */}
      <polygon points="120,0 380,320 260,320" fill="#38bdf8" opacity="0.06" />
      <polygon points="780,0 520,320 640,320" fill="#fbbf24" opacity="0.07" />
      <circle cx="450" cy="185" r="195" stroke="#38bdf8" strokeOpacity="0.18" strokeWidth="1.5" />
      <circle cx="450" cy="185" r="145" stroke="#fbbf24" strokeOpacity="0.22" strokeWidth="1.5" strokeDasharray="6 6" />

      {/* Stadium bowl silhouette */}
      <path d="M40 355 Q450 250 860 355 L900 460 L0 460 Z" fill="#091944" opacity="0.72" />
      <path d="M90 365 Q450 280 810 365" stroke="#38bdf8" strokeOpacity="0.25" strokeWidth="2" />

      {/* Giant Watermark Season Typography */}
      <text
        x="450"
        y="175"
        textAnchor="middle"
        fill="#ffffff"
        fillOpacity="0.07"
        fontSize="118"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="10"
      >
        TPL {seasonYear}
      </text>

      {/* Championship Trophy Silhouette (right-center focal point) */}
      <g transform="translate(565, 58)">
        <ellipse cx="115" cy="242" rx="68" ry="12" fill="#f59e0b" fillOpacity="0.22" />
        <path d="M72 34H158V104C158 148 139 178 115 184C91 178 72 148 72 104V34Z" fill="url(#goldMetallic)" fillOpacity="0.88" stroke="#fef08a" strokeWidth="2.5" />
        <path d="M72 50H36C36 86 52 108 72 112M158 50H194C194 86 178 108 158 112" stroke="url(#goldMetallic)" strokeWidth="7" strokeLinecap="round" />
        <rect x="103" y="184" width="24" height="36" fill="url(#goldMetallic)" />
        <path d="M74 220H156L164 240H66L74 220Z" fill="url(#goldMetallic)" stroke="#fef08a" strokeWidth="1.8" />
        {/* Stumps emblem etched on cup */}
        <path d="M104 72V122M115 66V122M126 72V122" stroke="#0b1633" strokeWidth="3.5" strokeLinecap="round" opacity="0.55" />
      </g>

      {/* Bottom Scrim for legible typography */}
      <rect width="900" height="460" fill="url(#scrimBottom)" />
    </svg>
  );
}

/**
 * Distinct 16:9 Broadcast Card Thumbnails for Sidebar & Latest News Carousel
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
          {variant === 'auction' && (<><stop offset="0%" stopColor="#0d5f75" /><stop offset="100%" stopColor="#0f1e4d" /></>)}
          {variant === 'registration' && (<><stop offset="0%" stopColor="#283578" /><stop offset="100%" stopColor="#081232" /></>)}
          {variant === 'teams' && (<><stop offset="0%" stopColor="#431c76" /><stop offset="100%" stopColor="#09153a" /></>)}
          {variant === 'match' && (<><stop offset="0%" stopColor="#0b4e43" /><stop offset="100%" stopColor="#071633" /></>)}
          {(variant === 'trophy' || !['auction', 'registration', 'teams', 'match'].includes(variant)) && (
            <><stop offset="0%" stopColor="#14408f" /><stop offset="100%" stopColor="#081332" /></>
          )}
        </linearGradient>
      </defs>

      <rect width="320" height="180" fill={`url(#bg-${variant})`} />

      {/* Variant-specific graphic motif */}
      {variant === 'registration' && (
        <g opacity="0.9">
          <circle cx="255" cy="90" r="64" fill="#f59e0b" fillOpacity="0.14" stroke="#fbbf24" strokeOpacity="0.4" />
          <path d="M255 44L286 56V86C286 106 273 121 255 128C237 121 224 106 224 86V56L255 44Z" fill="#f59e0b" fillOpacity="0.88" stroke="#fef08a" strokeWidth="2" />
          <path d="M244 86L252 94L268 76" stroke="#060d1f" strokeWidth="4.5" strokeLinecap="round" strokeLinejoin="round" />
        </g>
      )}

      {variant === 'auction' && (
        <g opacity="0.92">
          <circle cx="245" cy="90" r="66" fill="#ec4899" fillOpacity="0.16" />
          <rect x="215" y="54" width="52" height="24" rx="5" transform="rotate(-25 215 54)" fill="#fbbf24" stroke="#fef08a" strokeWidth="2" />
          <rect x="242" y="75" width="12" height="62" rx="4" transform="rotate(-25 242 75)" fill="#fde68a" />
          <rect x="198" y="132" width="84" height="12" rx="6" fill="#38bdf8" fillOpacity="0.65" />
        </g>
      )}

      {variant === 'teams' && (
        <g opacity="0.9">
          <circle cx="245" cy="90" r="62" fill="#a78bfa" fillOpacity="0.14" />
          {[
            { x: 205, y: 48, c: '#2563eb' },
            { x: 245, y: 42, c: '#f59e0b' },
            { x: 285, y: 48, c: '#10b981' },
            { x: 225, y: 92, c: '#ec4899' },
            { x: 265, y: 92, c: '#38bdf8' },
          ].map((s, idx) => (
            <path
              key={idx}
              d={`M${s.x} ${s.y}L${s.x + 16} ${s.y + 6}V${s.y + 20}C${s.x + 16} ${s.y + 30} ${s.x + 8} ${s.y + 37} ${s.x} ${s.y + 40}C${s.x - 8} ${s.y + 37} ${s.x - 16} ${s.y + 30} ${s.x - 16} ${s.y + 20}V${s.y + 6}L${s.x} ${s.y}Z`}
              fill={s.c}
              stroke="#ffffff"
              strokeWidth="1.5"
              strokeOpacity="0.7"
            />
          ))}
        </g>
      )}

      {variant === 'match' && (
        <g opacity="0.92">
          <path d="M170 180 L250 92 L320 180 Z" fill="#10b981" fillOpacity="0.22" />
          <path d="M235 66V134M250 60V134M265 66V134" stroke="#f8fafc" strokeWidth="4" strokeLinecap="round" />
          <path d="M231 63L250 57L269 63" stroke="#fbbf24" strokeWidth="4" strokeLinecap="round" />
          <circle cx="288" cy="78" r="14" fill="#ef4444" stroke="#fde68a" strokeWidth="2" />
        </g>
      )}

      {(variant === 'trophy' || !['auction', 'registration', 'teams', 'match'].includes(variant)) && (
        <g opacity="0.92">
          <circle cx="248" cy="90" r="64" fill="#38bdf8" fillOpacity="0.14" stroke="#fbbf24" strokeOpacity="0.35" />
          <path d="M224 52H272V86C272 104 261 117 248 120C235 117 224 104 224 86V52Z" fill="#f59e0b" stroke="#fef08a" strokeWidth="2" />
          <path d="M224 60H208C208 76 215 86 224 88M272 60H288C288 76 281 86 272 88" stroke="#fbbf24" strokeWidth="3.5" strokeLinecap="round" />
          <path d="M248 120V138M230 138H266" stroke="#fef08a" strokeWidth="4" strokeLinecap="round" />
        </g>
      )}

      {/* Left-aligned clean broadcast typography */}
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
