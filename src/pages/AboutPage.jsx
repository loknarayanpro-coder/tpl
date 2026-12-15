import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { FileDown, Shield, Award, MapPin, Users } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { SponsorLogoBox } from '../components/common/SponsorLogoBox';
import { OrganiserCard } from '../components/common/OrganiserCard';
import {
  TPL_TROPHY_IMAGE,
  TPL_SCHEDULE_POSTER_IMAGE,
  SEASON1_WINNERS_POSTER,
  SEASON1_WINNERS_PHOTO_1,
  SEASON1_WINNERS_PHOTO_2,
  SEASON1_RUNNERS_PHOTO,
} from '../db/season1Data';
import { getSponsors, getGallery } from '../services/contentService';
import { sanitizeExternalUrl } from '../utils/validators';

export function AboutPage({ settings }) {
  usePageMeta('About TPL', 'Vision, mission, rules, eligibility, format, organizing committee, ground info, and sponsors of Tirupati Premier League.');
  const about = settings?.about_content || {};
  const docs = settings?.official_documents || [];
  const [sponsors, setSponsors] = useState([]);
  const [gallery, setGallery] = useState([]);

  useEffect(() => {
    getSponsors().then(setSponsors).catch(() => {});
    getGallery().then(setGallery).catch(() => {});
  }, []);

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'About TPL' }]} />
          <h1>About Tirupati Premier League</h1>
          <p style={{ color: 'var(--slate-300)', maxWidth: '68ch', margin: 0 }}>
            Official league overview, governance, tournament format, playing conditions, and cricket ground details.
          </p>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem' }}>
        <div className="tpl-card tpl-card-gold">
          <h2>Introduction</h2>
          <p style={{ color: 'var(--slate-200)', margin: 0 }}>{about.introduction}</p>
        </div>

        <div className="grid grid-2">
          <div className="tpl-card">
            <h3 style={{ color: 'var(--gold-300)' }}>Vision</h3>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}>{about.vision}</p>
          </div>
          <div className="tpl-card">
            <h3 style={{ color: 'var(--gold-300)' }}>Mission</h3>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}>{about.mission}</p>
          </div>
        </div>

        <div className="grid grid-2">
          <div className="tpl-card">
            <h3>Tournament Objectives</h3>
            <ul style={{ color: 'var(--slate-300)', paddingLeft: '1.2rem', margin: 0 }}>
              {(about.objectives || []).map((obj, idx) => <li key={idx} style={{ marginBottom: '0.4rem' }}>{obj}</li>)}
            </ul>
          </div>
          <div className="tpl-card">
            <h3>History of the League</h3>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}>{about.history}</p>
          </div>
        </div>

        <div className="grid grid-2">
          <div className="tpl-card">
            <h3><Shield size={18} style={{ verticalAlign: 'middle', color: 'var(--gold-400)' }} /> Tournament Format & Playing Conditions</h3>
            <p style={{ color: 'var(--slate-300)' }}><strong>Format:</strong> {about.format}</p>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}><strong>Playing Conditions:</strong> {about.playing_conditions}</p>
          </div>
          <div className="tpl-card">
            <h3><Award size={18} style={{ verticalAlign: 'middle', color: 'var(--gold-400)' }} /> Rules, Regulations & Eligibility</h3>
            <p style={{ color: 'var(--slate-300)' }}><strong>Rules:</strong> {about.rules}</p>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}><strong>Eligibility:</strong> {about.eligibility}</p>
          </div>
        </div>

        <div className="tpl-card">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.75rem', marginBottom: '1rem' }}>
            <h3 style={{ margin: 0 }}><Users size={18} style={{ verticalAlign: 'middle', color: 'var(--gold-400)' }} /> Organizing Committee & League Officials</h3>
            <Link to="/contact" className="btn btn-outline btn-sm">Contact Secretariat</Link>
          </div>
          {(about.committee || []).length > 0 ? (
            <div className={about.committee.length <= 2 ? 'grid grid-2' : 'grid grid-3'}>
              {about.committee.map((m, i) => (
                <OrganiserCard key={`${m.name}-${i}`} member={m} />
              ))}
            </div>
          ) : (
            <p style={{ color: 'var(--slate-400)', margin: 0 }}>Organizing committee directory managed via Admin Dashboard (/admin/content → Organisers).</p>
          )}
        </div>

        <div className="tpl-card">
          <h3><MapPin size={18} style={{ verticalAlign: 'middle', color: 'var(--gold-400)' }} /> Cricket Ground Information</h3>
          <p style={{ color: 'var(--slate-200)', fontWeight: 600, marginBottom: '0.35rem' }}>
            {settings?.venue_name} — {settings?.venue_city}
          </p>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>{about.ground_info}</p>
        </div>

        {/* Downloadable Official Documents */}
        <div className="tpl-card">
          <h3>Official Tournament Documents</h3>
          {docs.length > 0 ? (
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem' }}>
              {docs.map((doc, idx) => {
                const safeUrl = sanitizeExternalUrl(doc.url);
                if (!safeUrl) return null;
                return (
                  <a key={idx} href={safeUrl} target="_blank" rel="noopener noreferrer" className="btn btn-outline btn-sm">
                    <FileDown size={15} /> {doc.title || 'Official Document'}
                  </a>
                );
              })}
            </div>
          ) : (
            <p style={{ color: 'var(--slate-400)', margin: 0 }}>Official tournament rulebook PDFs uploaded by admins will appear here for download.</p>
          )}
        </div>

        {/* Championship Trophy & Schedule */}
        <div className="grid grid-2">
          <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
            <h3 style={{ margin: 0 }}>Official Championship Trophy</h3>
            <div style={{ borderRadius: '12px', overflow: 'hidden', border: '1px solid #dbe6fb', background: '#0b2463', aspectRatio: '16 / 10' }}>
              <img src={TPL_TROPHY_IMAGE} alt="Tirupati Premier League Season 1 Championship Trophy" style={{ width: '100%', height: '100%', objectFit: 'cover', objectPosition: 'center 22%', display: 'block' }} />
            </div>
            <p style={{ color: 'var(--slate-300)', margin: 0, fontSize: '0.88rem' }}>
              The official Tirupati Premier League (TPL) Season 1 Champions Cup awarded to the tournament winner.
            </p>
          </div>

          <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
            <h3 style={{ margin: 0 }}>Season 1 Groups & Official Schedule</h3>
            <div style={{ borderRadius: '12px', overflow: 'hidden', border: '1px solid #dbe6fb', background: '#081b4b', aspectRatio: '16 / 10' }}>
              <img src={TPL_SCHEDULE_POSTER_IMAGE} alt="Tirupati Premier League Season 1 Schedule Poster" style={{ width: '100%', height: '100%', objectFit: 'contain', objectPosition: 'center center', display: 'block' }} />
            </div>
            <p style={{ color: 'var(--slate-300)', margin: 0, fontSize: '0.88rem' }}>
              Two groups of five teams competing across 10 days (Sept 1-10, 2026), followed by Semifinals (Sept 11) and Final (Sept 12).
            </p>
          </div>
        </div>

        {/* Sponsors & Gallery Preview */}
        <div className="grid grid-2">
          <div className="tpl-card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem' }}>
              <h3 style={{ margin: 0 }}>Sponsors</h3>
              <Link to="/sponsors" className="btn btn-outline btn-sm">View All</Link>
            </div>
            {sponsors.length > 0 ? (
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(110px, 1fr))', gap: '0.6rem' }}>
                {sponsors.slice(0, 6).map((sp) => (
                  <SponsorLogoBox key={sp.id} sponsor={sp} height={54} />
                ))}
              </div>
            ) : (
              <p style={{ color: 'var(--slate-300)', margin: 0 }}>Official sponsors listed on the Sponsors page.</p>
            )}
          </div>

          <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <h3 style={{ margin: 0 }}>Photo Gallery</h3>
              <Link to="/gallery" className="btn btn-outline btn-sm">Open Gallery</Link>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, minmax(0, 1fr))', gap: '0.5rem' }}>
              {[
                { src: SEASON1_WINNERS_POSTER, alt: 'SKS BCA Tiruchanoor Champions Poster' },
                { src: SEASON1_WINNERS_PHOTO_1, alt: 'SKS BCA Tiruchanoor Trophy & Cheque' },
                { src: SEASON1_WINNERS_PHOTO_2, alt: 'SKS BCA Tiruchanoor Stage Celebration' },
                { src: SEASON1_RUNNERS_PHOTO, alt: 'Pai Viceroy Tirupati Runners-Up' },
              ].map((img) => (
                <Link key={img.src} to="/gallery" style={{ borderRadius: '8px', overflow: 'hidden', border: '1px solid #dbe6fb', aspectRatio: '16 / 10', background: '#0b2463' }}>
                  <img src={img.src} alt={img.alt} style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }} loading="lazy" />
                </Link>
              ))}
            </div>
            <p style={{ color: 'var(--slate-300)', margin: 0, fontSize: '0.84rem' }}>
              {gallery.length > 0 ? `${gallery.length} published tournament, Season 1 Winners/Runners, trophy, and franchise photos available.` : 'Tournament and ground photos appear in the Gallery.'}
            </p>
          </div>
        </div>
      </section>
    </div>
  );
}
