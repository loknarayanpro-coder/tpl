import React from 'react';
import { Link } from 'react-router-dom';
import { Calendar, Megaphone, ArrowRight } from 'lucide-react';

const UPCOMING_ITEMS = [
  {
    number: '1',
    title: 'FRANCHISE REGISTRATION',
    description: 'Inviting interested franchise owners to register their teams for TPL Season 2.',
  },
  {
    number: '2',
    title: 'PLAYERS REGISTRATION',
    description: 'Player registration opportunities will soon be announced for eligible cricket players across Tirupati District.',
  },
  {
    number: '3',
    title: 'FRANCHISE AGREEMENT',
    description: 'Official franchise agreements, terms and conditions, and other important guidelines will be communicated to the selected franchise owners.',
  },
];

export function OfficialAnnouncementLetter({ showActionLinks = true }) {
  return (
    <article className="tpl-letter-shell" aria-label="Official Announcement Letter Regarding TPL Season 2 Registrations">
      {/* Letterhead */}
      <header className="tpl-letter-head">
        <div className="tpl-letter-brand">
          <div className="tpl-letter-logo-wrap">
            <img src="/tpl-logo.jpg" alt="Tirupati Premier League (TPL) Logo" className="tpl-letter-logo" />
          </div>
          <div className="tpl-letter-head-text">
            <div className="tpl-letter-league-name">TIRUPATI PREMIER LEAGUE</div>
            <div className="tpl-letter-season-pill">SEASON 2</div>
            <div className="tpl-letter-motto-top">Mana District • Mana Team • Mana Match</div>
          </div>
        </div>
        <div className="tpl-letter-banner">
          <span aria-hidden="true">★</span> OFFICIAL ANNOUNCEMENT LETTER <span aria-hidden="true">★</span>
        </div>
      </header>

      {/* Letter Body */}
      <div className="tpl-letter-body">
        <div className="tpl-letter-meta-row">
          <div className="tpl-letter-to">
            <div className="tpl-letter-to-label">To,</div>
            <div>The Cricket Fraternity of Tirupati District,</div>
            <div>Franchise Owners, Players and Cricket Enthusiasts.</div>
          </div>
          <div className="tpl-letter-date">
            <Calendar size={14} aria-hidden="true" />
            <span>Date: 17-12-2026</span>
          </div>
        </div>

        <div className="tpl-letter-subject">
          <span className="tpl-letter-subject-label">Subject:</span> Official Announcement Regarding TPL Season 2 Registrations
        </div>

        <div className="tpl-letter-prose">
          <p><strong>Dear Sir/Madam,</strong></p>
          <p>
            We are pleased to announce that the <strong>Tirupati Premier League (TPL) – Season 2</strong> is
            getting ready to bring another exciting season of competitive cricket to Tirupati District.
          </p>
          <p>
            The TPL Organising Committee is pleased to inform all interested franchise owners and players that
            the following important activities will be commencing very soon:
          </p>
        </div>

        {/* Upcoming Announcements */}
        <div className="tpl-letter-section-divider">
          <span>UPCOMING ANNOUNCEMENTS</span>
        </div>

        <div className="tpl-letter-points">
          {UPCOMING_ITEMS.map((item) => (
            <div key={item.number} className="tpl-letter-point">
              <div className="tpl-letter-point-badge" aria-hidden="true">{item.number}</div>
              <div className="tpl-letter-point-content">
                <div className="tpl-letter-point-title">{item.title}</div>
                <p className="tpl-letter-point-desc">{item.description}</p>
              </div>
            </div>
          ))}
        </div>

        {/* Important Information */}
        <div className="tpl-letter-section-divider tpl-letter-section-divider-gold">
          <span>IMPORTANT INFORMATION</span>
        </div>

        <div className="tpl-letter-info-box">
          <p>
            Detailed information regarding registration procedures, eligibility criteria, franchise requirements,
            agreements, rules and regulations, and important dates will be officially announced by the TPL
            Organising Committee.
          </p>
          <p>
            For further details and enquiries, please contact the <strong>TPL Organising Committee</strong>. We
            invite all franchise owners, players, sponsors and cricket supporters to be part of this exciting
            journey.
          </p>
          <p className="tpl-letter-callout">
            Let&apos;s work together to make TPL Season 2 bigger, better and more successful!
          </p>
        </div>

        <div className="tpl-letter-tagline-bar">
          MANA DISTRICT • MANA TEAM • MANA MATCH
        </div>

        {/* Sign-off & Organisers */}
        <footer className="tpl-letter-footer">
          <div className="tpl-letter-sign">
            <div className="tpl-letter-closing">Thank you, Yours faithfully,</div>
            <div className="tpl-letter-sign-name">KARTHIK MATHAIAH</div>
            <div className="tpl-letter-sign-role">Organizer – Tirupati Premier League</div>
            <div className="tpl-letter-sign-season">Season 2</div>
          </div>

          <div className="tpl-letter-seal" aria-label="Official Seal: Tirupati Premier League Season 2">
            <div className="tpl-letter-seal-inner">
              <span className="tpl-letter-seal-ring-top">TIRUPATI PREMIER LEAGUE</span>
              <span className="tpl-letter-seal-core">TPL</span>
              <span className="tpl-letter-seal-ring-bottom">SEASON 2</span>
            </div>
          </div>

          <div className="tpl-letter-sign">
            <div className="tpl-letter-closing" aria-hidden="true">&nbsp;</div>
            <div className="tpl-letter-sign-name">VALLABHA</div>
            <div className="tpl-letter-sign-role">Co-Organizer – Tirupati Premier League</div>
            <div className="tpl-letter-sign-season">Season 2</div>
          </div>
        </footer>

        {showActionLinks && (
          <div className="tpl-letter-actions">
            <Link to="/contact" className="btn btn-gold btn-sm" style={{ borderRadius: '999px' }}>
              <Megaphone size={14} /> Contact Organising Committee
            </Link>
            <Link to="/register" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
              Season 2 Registration Portal <ArrowRight size={14} />
            </Link>
          </div>
        )}
      </div>
    </article>
  );
}
