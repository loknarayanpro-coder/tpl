import React from 'react';
import { Link } from 'react-router-dom';
import { Megaphone, ArrowRight } from 'lucide-react';
import { SEASON2_ANNOUNCEMENT_POSTER } from '../../db/season1Data';

export function OfficialAnnouncementLetter({ showActionLinks = true }) {
  return (
    <article
      className="tpl-card tpl-card-gold"
      aria-label="Official Announcement Letter Regarding TPL Season 2 Registrations"
      style={{
        maxWidth: 780,
        margin: '0 auto',
        padding: '1rem',
        display: 'flex',
        flexDirection: 'column',
        gap: '0.9rem',
      }}
    >
      <div
        style={{
          borderRadius: '12px',
          overflow: 'hidden',
          border: '1px solid #bfdbfe',
          background: '#071947',
        }}
      >
        <img
          src={SEASON2_ANNOUNCEMENT_POSTER}
          alt="Tirupati Premier League Season 2 Official Announcement Letter dated 17-12-2026"
          style={{ width: '100%', height: 'auto', display: 'block', objectFit: 'contain' }}
        />
      </div>

      {showActionLinks && (
        <div style={{ display: 'flex', justifyContent: 'center', gap: '0.7rem', flexWrap: 'wrap' }}>
          <Link to="/register" className="btn btn-gold btn-sm" style={{ borderRadius: '999px' }}>
            Season 2 Registration Portal <ArrowRight size={14} />
          </Link>
          <Link to="/contact" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
            <Megaphone size={14} /> Contact Organising Committee
          </Link>
        </div>
      )}
    </article>
  );
}
