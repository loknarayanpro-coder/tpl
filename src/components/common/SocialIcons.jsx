import React from 'react';
import { ExternalLink } from 'lucide-react';

export function SocialBadgeIcon({ network, size = 15 }) {
  if (network === 'youtube') {
    return (
      <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true" style={{ flexShrink: 0 }}>
        <rect x="2" y="4.5" width="20" height="15" rx="4.2" fill="#dc2626" />
        <polygon points="10,8.5 16.5,12 10,15.5" fill="#ffffff" />
      </svg>
    );
  }
  if (network === 'instagram') {
    return (
      <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true" style={{ flexShrink: 0 }}>
        <defs>
          <linearGradient id="tpl-ig-grad" x1="0%" y1="100%" x2="100%" y2="0%">
            <stop offset="0%" stopColor="#f59e0b" />
            <stop offset="50%" stopColor="#ec4899" />
            <stop offset="100%" stopColor="#7c3aed" />
          </linearGradient>
        </defs>
        <rect x="2.5" y="2.5" width="19" height="19" rx="5.5" fill="url(#tpl-ig-grad)" />
        <circle cx="12" cy="12" r="4.2" fill="none" stroke="#ffffff" strokeWidth="1.9" />
        <circle cx="17.2" cy="6.8" r="1.2" fill="#ffffff" />
      </svg>
    );
  }
  return <ExternalLink size={Math.max(11, size - 2)} aria-hidden="true" />;
}
