import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { ExternalLink, Award } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getSponsors } from '../services/contentService';
import { sanitizeExternalUrl } from '../utils/validators';

const TIERS = [
  { key: 'title', label: 'Title Sponsor' },
  { key: 'associate', label: 'Associate Sponsors' },
  { key: 'team', label: 'Team Sponsors' },
  { key: 'official_partner', label: 'Official Partners' },
];

export function SponsorsPage() {
  usePageMeta('Sponsors & Partners', 'Official Title, Associate, Team sponsors and partners of Tirupati Premier League.');
  const [sponsors, setSponsors] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    getSponsors()
      .then(setSponsors)
      .catch(() => setSponsors([]))
      .finally(() => setLoading(false));
  }, []);

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Sponsors & Partners' }]} />
          <h1>Sponsors & Partners</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Organizations supporting the Tirupati Premier League T20 championship.
          </p>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '2rem' }}>
        {loading ? (
          <CardSkeleton count={4} />
        ) : sponsors.length === 0 ? (
          <EmptyState
            icon={Award}
            title="Sponsorship Announcements Coming Soon"
            description="Interested in partnering with the Tirupati Premier League?"
            action={<Link to="/contact" className="btn btn-gold btn-sm">Contact TPL Secretariat</Link>}
          />
        ) : (
          TIERS.map((tier) => {
            const list = sponsors.filter((s) => s.tier === tier.key);
            if (list.length === 0) return null;
            return (
              <div key={tier.key}>
                <h2 style={{ color: 'var(--gold-300)', marginBottom: '1rem' }}>{tier.label}</h2>
                <div className="grid grid-3">
                  {list.map((sp) => {
                    const safeUrl = sanitizeExternalUrl(sp.website_url);
                    return (
                      <div key={sp.id} className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
                        {sp.logo_url && <img src={sp.logo_url} alt={sp.name} style={{ height: 64, objectFit: 'contain', alignSelf: 'flex-start' }} />}
                        <h3 style={{ margin: 0 }}>{sp.name}</h3>
                        {sp.description && <p style={{ margin: 0, color: 'var(--slate-300)', fontSize: '0.88rem' }}>{sp.description}</p>}
                        {safeUrl && (
                          <a href={safeUrl} target="_blank" rel="noopener noreferrer" className="btn btn-outline btn-sm" style={{ alignSelf: 'flex-start', marginTop: 'auto' }}>
                            Visit Website <ExternalLink size={14} />
                          </a>
                        )}
                      </div>
                    );
                  })}
                </div>
              </div>
            );
          })
        )}
      </section>
    </div>
  );
}
