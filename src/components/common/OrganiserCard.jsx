import React from 'react';
import { Phone, Mail, ShieldCheck } from 'lucide-react';
import { sanitizeEmail, sanitizeMediaUrl } from '../../utils/validators';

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
  const safePhotoUrl = sanitizeMediaUrl(member.photo_url);
  const safeEmail = sanitizeEmail(member.email);
  const cleanPhone = String(member.phone || '').replace(/[^+\d]/g, '');
  const telHref = cleanPhone ? `tel:${cleanPhone}` : null;
  const mailHref = safeEmail ? `mailto:${safeEmail}` : null;

  return (
    <div className="tpl-card tpl-card-hover organiser-card">
      <div className="organiser-portrait">
        {safePhotoUrl ? (
          <img
            src={safePhotoUrl}
            alt={member.name}
            loading="lazy"
          />
        ) : (
          <span>{initials}</span>
        )}
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.45rem', minWidth: 0 }}>
        <span className="badge badge-gold" style={{ alignSelf: 'flex-start' }}>
          <ShieldCheck size={12} style={{ marginRight: 4 }} />
          {member.role || 'Organiser'}
        </span>
        <h3 style={{ margin: 0, fontSize: '1.22rem', color: 'var(--navy-900)', lineHeight: 1.2 }}>
          {member.name}
        </h3>
        {member.bio && (
          <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--slate-400)', lineHeight: 1.45 }}>
            {member.bio}
          </p>
        )}
        {(telHref || mailHref) && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.28rem', marginTop: '0.2rem' }}>
            {telHref && (
              <a
                href={telHref}
                style={{
                  fontSize: '0.84rem',
                  color: '#1d4ed8',
                  fontWeight: 700,
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: '0.35rem',
                  alignSelf: 'flex-start',
                }}
              >
                <Phone size={14} /> {member.phone}
              </a>
            )}
            {mailHref && (
              <a
                href={mailHref}
                style={{
                  fontSize: '0.8rem',
                  color: '#0b2463',
                  fontWeight: 600,
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: '0.35rem',
                  alignSelf: 'flex-start',
                  wordBreak: 'break-word',
                }}
              >
                <Mail size={14} color="#1d4ed8" /> {member.email}
              </a>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
