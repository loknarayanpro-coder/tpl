import React from 'react';
import { Award } from 'lucide-react';
import { sanitizeMediaUrl } from '../../utils/validators';

const DARK_SPONSOR_NAMES = [
  'aarunya',
  'akshara',
  'mm creations',
  'rk makeup',
];

export function isDarkSponsorLogo(sponsor) {
  if (!sponsor) return false;
  if (sponsor.bg_tone === 'dark') return true;
  if (sponsor.bg_tone === 'light') return false;
  const lower = String(sponsor.name || '').toLowerCase();
  return DARK_SPONSOR_NAMES.some((k) => lower.includes(k));
}

export function SponsorLogoBox({ sponsor, height = 68, width = '100%' }) {
  const dark = isDarkSponsorLogo(sponsor);
  const safeLogoUrl = sanitizeMediaUrl(sponsor?.logo_url);

  if (!safeLogoUrl) {
    return (
      <div
        style={{
          width,
          height,
          borderRadius: '12px',
          background: '#eef4ff',
          border: '1px solid #bfdbfe',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          color: '#1d4ed8',
        }}
      >
        <Award size={26} />
      </div>
    );
  }

  return (
    <div
      style={{
        width,
        height,
        borderRadius: '12px',
        background: dark ? '#060a14' : '#ffffff',
        border: dark ? '1px solid rgba(255,255,255,0.14)' : '1px solid #dbe6fb',
        padding: '0.45rem 0.7rem',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        overflow: 'hidden',
      }}
    >
      <img
        src={safeLogoUrl}
        alt={`${sponsor.name} logo`}
        loading="lazy"
        style={{
          maxWidth: '100%',
          maxHeight: '100%',
          objectFit: 'contain',
          display: 'block',
        }}
      />
    </div>
  );
}
