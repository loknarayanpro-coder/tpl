import React from 'react';
import { Phone } from 'lucide-react';

function getInitials(name = '') {
  return String(name)
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((w) => w[0]?.toUpperCase() || '')
    .join('') || 'TPL';
}

export function OrganiserCard({ member }) {
  if (!member) return null;
  const initials = getInitials(member.name);

  return (
    <div
      className="tpl-card tpl-card-hover"
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        textAlign: 'center',
        gap: '0.6rem',
        padding: '1.15rem 1rem',
        borderTop: '3px solid #1d4ed8',
      }}
    >
      <div
        style={{
          width: 82,
          height: 82,
          borderRadius: '50%',
          overflow: 'hidden',
          border: '2px solid #93c5fd',
          background: 'linear-gradient(145deg, #1d4ed8, #0b2463)',
          color: '#ffffff',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontWeight: 800,
          fontSize: '1.35rem',
          flexShrink: 0,
          boxShadow: '0 6px 16px rgba(11, 36, 99, 0.16)',
        }}
      >
        {member.photo_url ? (
          <img
            src={member.photo_url}
            alt={member.name}
            loading="lazy"
            style={{ width: '100%', height: '100%', objectFit: 'cover', objectPosition: 'center top', display: 'block' }}
          />
        ) : (
          <span>{initials}</span>
        )}
      </div>

      <span className="badge badge-gold">{member.role || 'Organiser'}</span>
      <div style={{ fontWeight: 800, fontSize: '1rem', color: 'var(--navy-900)', lineHeight: 1.25 }}>
        {member.name}
      </div>

      {member.bio && (
        <p style={{ margin: 0, fontSize: '0.82rem', color: 'var(--slate-400)', lineHeight: 1.4 }}>
          {member.bio}
        </p>
      )}

      {member.phone && (
        <div style={{ marginTop: 'auto', fontSize: '0.8rem', color: '#1d4ed8', fontWeight: 600, display: 'inline-flex', alignItems: 'center', gap: '0.35rem' }}>
          <Phone size={13} /> {member.phone}
        </div>
      )}
    </div>
  );
}
