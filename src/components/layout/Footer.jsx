import React from 'react';
import { Link } from 'react-router-dom';
import { TplLogo } from '../../assets/tplLogo';
import { sanitizeExternalUrl } from '../../utils/validators';
import { SocialBadgeIcon } from '../common/SocialIcons';
import {
  OFFICIAL_CONTACT_EMAIL,
  OFFICIAL_CONTACT_PHONE,
  CRICHEROES_TOURNAMENT_URL,
  NDSPORT_AUCTION_URL,
  YOUTUBE_URL,
  INSTAGRAM_URL,
  formatSocialLabel,
} from '../../db/season1Data';
import { Mail, Phone, MapPin } from 'lucide-react';

export function Footer({ settings }) {
  const contact = settings?.contact_info || {};
  const social = {
    cricheroes: CRICHEROES_TOURNAMENT_URL,
    ndsport: NDSPORT_AUCTION_URL,
    youtube: YOUTUBE_URL,
    instagram: INSTAGRAM_URL,
    ...(contact.social || {}),
    ...(contact.social?.youtube ? {} : { youtube: YOUTUBE_URL }),
    ...(contact.social?.instagram ? {} : { instagram: INSTAGRAM_URL }),
  };
  const email = contact.email && !contact.email.includes('.example') ? contact.email : OFFICIAL_CONTACT_EMAIL;
  const phone = contact.phone && !contact.phone.includes('00000') ? contact.phone : OFFICIAL_CONTACT_PHONE;
  const year = new Date().getFullYear();

  return (
    <footer className="tpl-footer no-print">
      <div className="container">
        <div className="footer-grid">
          <div>
            <TplLogo size={58} showText={false} />
            <p style={{ color: 'var(--slate-400)', fontSize: '0.88rem', marginTop: '0.9rem', maxWidth: '34ch' }}>
              Official digital cricket management platform for the Tirupati Premier League (TPL) — 10 franchises, verified scorecards, and transparent talent recruitment.
            </p>
            <div style={{ display: 'flex', gap: '0.75rem', marginTop: '0.9rem', flexWrap: 'wrap' }}>
              {Object.entries(social).map(([network, rawUrl]) => {
                const safe = sanitizeExternalUrl(rawUrl);
                if (!safe) return null;
                const isSocial = network === 'youtube' || network === 'instagram';
                return (
                  <a
                    key={network}
                    href={safe}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="badge badge-blue"
                    style={{
                      textTransform: 'none',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.35rem',
                      background: isSocial ? '#fef9c3' : undefined,
                      color: isSocial ? '#0b2463' : undefined,
                      borderColor: isSocial ? '#facc15' : undefined,
                      fontWeight: isSocial ? 800 : undefined,
                    }}
                  >
                    <SocialBadgeIcon network={network} size={14} /> {formatSocialLabel(network, { compact: true })}
                  </a>
                );
              })}
            </div>
          </div>

          <div>
            <div className="footer-heading">Tournament</div>
            <ul className="footer-links">
              <li><Link to="/about">About TPL</Link></li>
              <li><Link to="/teams">10 Franchises</Link></li>
              <li><Link to="/matches">Match Centre</Link></li>
              <li><Link to="/fixtures">Fixtures & Schedule</Link></li>
              <li><Link to="/points-table">Points Table</Link></li>
            </ul>
          </div>

          <div>
            <div className="footer-heading">Players & Media</div>
            <ul className="footer-links">
              <li><Link to="/register">Player Registration</Link></li>
              <li><Link to="/register/status">Application Status</Link></li>
              <li><Link to="/players">Player Directory</Link></li>
              <li><Link to="/auction">Auction Results</Link></li>
              <li><Link to="/news">News & Announcements</Link></li>
              <li><Link to="/gallery">Photo & Video Gallery</Link></li>
            </ul>
          </div>

          <div>
            <div className="footer-heading">Secretariat</div>
            <ul className="footer-links">
              <li style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                <Mail size={14} color="var(--gold-400)" />
                <a href={`mailto:${email}`}>{email}</a>
              </li>
              <li style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                <Phone size={14} color="var(--gold-400)" />
                <a href={`tel:${phone.replace(/[^+\d]/g, '')}`}>{phone}</a>
              </li>
              <li style={{ display: 'flex', alignItems: 'flex-start', gap: '0.4rem' }}>
                <MapPin size={14} color="var(--gold-400)" style={{ flexShrink: 0, marginTop: 3 }} />
                <span>{contact.address || 'Tirupati, Andhra Pradesh, India'}</span>
              </li>
              <li style={{ marginTop: '0.5rem' }}><Link to="/sponsors">Sponsors & Partners</Link></li>
              <li><Link to="/contact">Contact & FAQ</Link></li>
              <li><Link to="/privacy">Privacy Policy</Link></li>
              <li><Link to="/terms">Terms & Conditions</Link></li>
            </ul>
          </div>
        </div>

        <div
          style={{
            borderTop: '1px solid rgba(255,255,255,0.08)',
            paddingTop: '1.25rem',
            display: 'flex',
            justifyContent: 'space-between',
            flexWrap: 'wrap',
            gap: '0.75rem',
            fontSize: '0.8rem',
            color: 'var(--slate-400)',
          }}
        >
          <span>© {year} Tirupati Premier League (TPL). All rights reserved. Original TPL branding.</span>
          <span>T20 Cricket League Management Platform</span>
        </div>
      </div>
    </footer>
  );
}
