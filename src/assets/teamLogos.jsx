import React from 'react';
import { resolveTeamLogoUrl } from '../db/season1Data';

const ICON_MOTIFS = {
  TTN: 'crown',
  SST: 'mountain',
  CCH: 'bolt',
  RRY: 'star',
  SSK: 'sun',
  KKN: 'shield',
  VVP: 'flame',
  RRK: 'rocket',
  BBL: 'blast',
  AAV: 'wing',
};

const DARK_BG_CODES = new Set(['AEC', 'SKS', 'R11', 'SRR', 'PTC', 'RKT']);

export function TeamEmblem({
  shortCode = 'TPL',
  primaryColor = '#12327a',
  secondaryColor = '#f59e0b',
  logoUrl = '',
  slug = '',
  size = 56,
  name = 'Team Logo',
}) {
  const resolvedLogo = resolveTeamLogoUrl({ logoUrl, slug, shortCode });
  if (resolvedLogo) {
    const isDarkBackdrop = DARK_BG_CODES.has(String(shortCode || '').toUpperCase());
    return (
      <img
        src={resolvedLogo}
        alt={`${name} logo`}
        width={size}
        height={size}
        loading="lazy"
        style={{
          width: size,
          height: size,
          objectFit: 'contain',
          borderRadius: '14px',
          background: isDarkBackdrop ? '#081224' : '#ffffff',
          border: '2px solid rgba(191, 219, 254, 0.72)',
          boxShadow: '0 4px 12px rgba(11, 36, 99, 0.14)',
          padding: size >= 64 ? '4px' : '2px',
          flexShrink: 0,
          display: 'block',
        }}
      />
    );
  }

  const motif = ICON_MOTIFS[shortCode?.toUpperCase()] || 'shield';
  const uid = `emblem-${(shortCode || 'tpl').replace(/[^a-zA-Z0-9]/g, '')}-${size}`;

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 64 64"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-label={`${name} Emblem`}
    >
      <defs>
        <linearGradient id={uid} x1="6" y1="4" x2="58" y2="60" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor={primaryColor} />
          <stop offset="100%" stopColor="#060d1f" />
        </linearGradient>
      </defs>
      <path
        d="M32 4L56 13V31C56 45 45.8 55.8 32 60C18.2 55.8 8 45 8 31V13L32 4Z"
        fill={`url(#${uid})`}
        stroke={secondaryColor}
        strokeWidth="2.6"
      />
      <circle cx="32" cy="27" r="13" fill="rgba(255,255,255,0.08)" stroke={secondaryColor} strokeWidth="1.4" />

      {motif === 'bolt' && (
        <path d="M35 16L24 29H32L29 39L40 26H32L35 16Z" fill={secondaryColor} />
      )}
      {motif === 'crown' && (
        <path d="M21 33L23 21L29 26L32 18L35 26L41 21L43 33H21Z" fill={secondaryColor} />
      )}
      {motif === 'mountain' && (
        <path d="M19 34L28 20L34 28L38 22L45 34H19Z" fill={secondaryColor} />
      )}
      {motif === 'star' && (
        <path d="M32 17L35.2 24.4L43.2 25.1L37.1 30.3L39 38.1L32 33.9L25 38.1L26.9 30.3L20.8 25.1L28.8 24.4L32 17Z" fill={secondaryColor} />
      )}
      {motif === 'sun' && (
        <g>
          <circle cx="32" cy="27" r="6" fill={secondaryColor} />
          <path d="M32 16V19M32 35V38M21 27H24M40 27H43M24.2 19.2L26.4 21.4M37.6 32.6L39.8 34.8M39.8 19.2L37.6 21.4M26.4 32.6L24.2 34.8" stroke={secondaryColor} strokeWidth="2" strokeLinecap="round" />
        </g>
      )}
      {(motif === 'shield' || motif === 'flame' || motif === 'rocket' || motif === 'blast' || motif === 'wing') && (
        <path d="M26 20L32 16L38 20V31C38 34.5 35.4 37.3 32 38.5C28.6 37.3 26 34.5 26 31V20Z" fill={secondaryColor} />
      )}

      <text
        x="32"
        y="50"
        textAnchor="middle"
        fill="#ffffff"
        fontSize="10"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="1"
      >
        {(shortCode || 'TPL').toUpperCase().slice(0, 4)}
      </text>
    </svg>
  );
}

export function TeamJersey({
  shortCode = 'TPL',
  primaryColor = '#12327a',
  secondaryColor = '#f59e0b',
  size = 110,
}) {
  return (
    <svg width={size} height={size} viewBox="0 0 120 120" fill="none" xmlns="http://www.w3.org/2000/svg" aria-label={`${shortCode} Jersey`}>
      {/* Jersey torso & sleeves */}
      <path
        d="M36 18L48 14C52 20 68 20 72 14L84 18L104 34L93 52L83 45V104H37V45L27 52L16 34L36 18Z"
        fill={primaryColor}
        stroke={secondaryColor}
        strokeWidth="3"
        strokeLinejoin="round"
      />
      {/* Collar & shoulder accents */}
      <path d="M48 14C52 22 68 22 72 14" stroke={secondaryColor} strokeWidth="4" strokeLinecap="round" />
      <path d="M37 64L83 54V62L37 72V64Z" fill={secondaryColor} fillOpacity="0.88" />
      <path d="M37 76L83 66V70L37 80V76Z" fill="#ffffff" fillOpacity="0.35" />
      <text
        x="60"
        y="48"
        textAnchor="middle"
        fill="#ffffff"
        fontSize="14"
        fontWeight="800"
        fontFamily="Barlow Condensed, sans-serif"
        letterSpacing="1.5"
      >
        {(shortCode || 'TPL').toUpperCase().slice(0, 4)}
      </text>
    </svg>
  );
}
