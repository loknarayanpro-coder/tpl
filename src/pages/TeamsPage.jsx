import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Search, Users } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { TeamEmblem, TeamJersey } from '../assets/teamLogos';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getTeams } from '../services/teamService';

export function TeamsPage() {
  usePageMeta('Teams — 10 Franchises', 'Explore the 10 Tirupati Premier League T20 cricket franchises, captains, coaches, and squads.');
  const [teams, setTeams] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');

  useEffect(() => {
    getTeams()
      .then(setTeams)
      .catch(() => setTeams([]))
      .finally(() => setLoading(false));
  }, []);

  const filtered = teams.filter((t) =>
    !search ||
    t.name.toLowerCase().includes(search.toLowerCase()) ||
    (t.short_code || '').toLowerCase().includes(search.toLowerCase())
  );

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Teams' }]} />
          <h1>TPL Franchises</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Discover the 10 franchises competing in the Tirupati Premier League T20 championship.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <div className="filter-bar">
          <div style={{ position: 'relative', flex: '1 1 260px' }}>
            <Search size={16} style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--slate-400)' }} />
            <input
              type="search"
              className="form-control"
              style={{ width: '100%', paddingLeft: '2.1rem' }}
              placeholder="Search franchise by name or code..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>
          <span className="badge badge-gold">{filtered.length} Franchises</span>
        </div>

        {loading ? (
          <CardSkeleton count={6} />
        ) : filtered.length > 0 ? (
          <div className="grid grid-2">
            {filtered.map((team) => (
              <Link
                key={team.id}
                to={`/teams/${team.slug}`}
                className="tpl-card tpl-card-hover"
                style={{
                  borderTop: `4px solid ${team.primary_color || 'var(--gold-400)'}`,
                  display: 'grid',
                  gridTemplateColumns: 'auto 1fr auto',
                  gap: '1rem',
                  alignItems: 'center',
                }}
              >
                <TeamEmblem
                  shortCode={team.short_code}
                  primaryColor={team.primary_color}
                  secondaryColor={team.secondary_color}
                  logoUrl={team.logo_url}
                  size={74}
                  name={team.name}
                />

                <div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
                    <span className="badge badge-gold">{team.short_code}</span>
                    <span className="badge badge-blue">{team.squad_count || 0} Players</span>
                  </div>
                  <h2 style={{ margin: '0.35rem 0 0.25rem', fontSize: '1.55rem' }}>{team.name}</h2>
                  <div style={{ fontSize: '0.82rem', color: 'var(--slate-300)' }}>
                    Captain: <strong>{team.captain_name || 'TBA'}</strong> • Coach: <strong>{team.head_coach || 'TBA'}</strong>
                  </div>
                  {team.owner_name && (
                    <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)', marginTop: '0.15rem' }}>
                      Management: {team.owner_name}
                    </div>
                  )}
                </div>

                <div className="desktop-only">
                  <TeamJersey
                    shortCode={team.short_code}
                    primaryColor={team.primary_color}
                    secondaryColor={team.secondary_color}
                    size={76}
                  />
                </div>
              </Link>
            ))}
          </div>
        ) : (
          <EmptyState icon={Users} title="No Franchises Found" description="No published franchises match your search or none have been published yet." />
        )}
      </section>
    </div>
  );
}
