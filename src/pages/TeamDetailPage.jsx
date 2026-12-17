import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { Printer, Shield, Users, X } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { TeamEmblem, TeamJersey } from '../assets/teamLogos';
import { PlayerCard } from '../components/cricket/PlayerCard';
import { MatchCard } from '../components/cricket/MatchCard';
import { PageSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import {
  SEASON1_WINNERS_POSTER,
  SEASON1_WINNERS_PHOTO_1,
  SEASON1_WINNERS_PHOTO_2,
  SEASON1_WINNERS_PHOTO_3,
  SEASON1_RUNNERS_PHOTO,
} from '../db/season1Data';
import { getTeamDetailBySlug } from '../services/teamService';

const ROLE_GROUPS = ['Batsman', 'Wicketkeeper', 'All-rounder', 'Bowler'];

export function TeamDetailPage({ settings }) {
  const { slug } = useParams();
  const [detail, setDetail] = useState(null);
  const [loading, setLoading] = useState(true);
  const [lightboxPhoto, setLightboxPhoto] = useState(null);

  useEffect(() => {
    setLoading(true);
    getTeamDetailBySlug(slug)
      .then(setDetail)
      .catch(() => setDetail(null))
      .finally(() => setLoading(false));
  }, [slug]);

  usePageMeta(
    detail?.team?.name || 'Team Profile',
    (detail?.team?.description || 'Tirupati Premier League franchise squad, captains, coaches, and match schedule.').replace(/Amigos TPL/gi, 'TPL')
  );

  if (loading) {
    return (
      <div className="container page-section">
        <PageSkeleton />
      </div>
    );
  }

  if (!detail?.team) {
    return (
      <div className="container page-section">
        <EmptyState
          icon={Users}
          title="Franchise Not Found"
          description="The requested TPL team could not be found."
          action={<Link to="/teams" className="btn btn-gold btn-sm">Back to Teams</Link>}
        />
      </div>
    );
  }

  const { team, squad, matches } = detail;
  const captain = squad.find((p) => p.id === team.captain_player_id);
  const viceCaptain = squad.find((p) => p.id === team.vice_captain_player_id);
  const completed = matches.filter((m) => m.status === 'completed');
  const won = completed.filter((m) => m.winner_team_id === team.id).length;

  return (
    <div>
      <section
        className="page-banner"
        style={{
          background: `linear-gradient(135deg, ${team.primary_color || '#1644b0'} 0%, #0b2463 85%)`,
          borderBottom: `3px solid #2563eb`,
        }}
      >
        <div className="container">
          <Breadcrumbs items={[{ label: 'Teams', to: '/teams' }, { label: team.name }]} />
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1.5rem' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '1.25rem', flexWrap: 'wrap' }}>
              <TeamEmblem
                shortCode={team.short_code}
                primaryColor={team.primary_color}
                secondaryColor={team.secondary_color}
                logoUrl={team.logo_url}
                size={92}
                name={team.name}
              />
              <div>
                <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                  <span className="badge badge-gold">{team.short_code}</span>
                  <span className="badge badge-blue">{squad.length} Squad Members</span>
                </div>
                <h1 style={{ margin: '0.35rem 0 0.25rem' }}>{team.name}</h1>
                <p style={{ color: 'var(--slate-200)', margin: 0, maxWidth: '58ch' }}>
                  {(team.description || '').replace(/Amigos TPL/gi, 'TPL')}
                </p>
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: '1rem' }}>
              <TeamJersey
                shortCode={team.short_code}
                primaryColor={team.primary_color}
                secondaryColor={team.secondary_color}
                size={96}
              />
              <button type="button" className="btn btn-outline btn-sm no-print" onClick={() => window.print()}>
                <Printer size={15} /> Print Squad
              </button>
            </div>
          </div>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '2rem' }}>
        {team.slug === 'sks-tiruchanoor' && (
          <div className="tpl-card tpl-card-gold" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem' }}>
              <div>
                <div className="section-eyebrow">Official TPL Honours</div>
                <h2 className="section-title" style={{ margin: 0 }}>SKS BCA Tiruchanoor — Season 1 Champions</h2>
              </div>
              <span className="badge badge-gold">₹1,50,000 Champions</span>
            </div>

            <div className="poster-spotlight-grid" style={{ marginBottom: 0 }}>
              <button
                type="button"
                onClick={() => setLightboxPhoto({ src: SEASON1_WINNERS_POSTER, title: 'SKS BCA Tiruchanoor — Season 1 Champions Poster' })}
                style={{ border: '1px solid #bfdbfe', padding: 0, borderRadius: '12px', overflow: 'hidden', aspectRatio: '3 / 2', background: '#0b2463', cursor: 'pointer' }}
              >
                <img src={SEASON1_WINNERS_POSTER} alt="SKS BCA Tiruchanoor — Season 1 Champions Poster" style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }} />
              </button>
              <div style={{ display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: '0.65rem', padding: '0.25rem 0.5rem' }}>
                <div style={{ fontWeight: 800, fontSize: '1.15rem', color: 'var(--navy-900)' }}>TPL Season 1 Winners</div>
                <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--slate-400)', lineHeight: 1.55 }}>
                  SKS BCA Tiruchanoor captured the inaugural Tirupati Premier League Season 1 title, lifting the Championship Trophy and winning the ₹1,50,000 top prize.
                </p>
              </div>
            </div>

            <div className="grid grid-3" style={{ gap: '0.85rem' }}>
              {[
                { src: SEASON1_WINNERS_PHOTO_1, alt: 'SKS BCA Tiruchanoor — Trophy & ₹1,50,000 Cheque' },
                { src: SEASON1_WINNERS_PHOTO_2, alt: 'SKS BCA Tiruchanoor — Trophy Lift on Stage' },
                { src: SEASON1_WINNERS_PHOTO_3, alt: 'SKS BCA Tiruchanoor — Stage Celebration' },
              ].map((img) => (
                <button
                  key={img.src}
                  type="button"
                  onClick={() => setLightboxPhoto({ src: img.src, title: img.alt })}
                  style={{ border: '1px solid #bfdbfe', padding: 0, borderRadius: '10px', overflow: 'hidden', aspectRatio: '16 / 9', background: '#0b2463', cursor: 'pointer' }}
                >
                  <img src={img.src} alt={img.alt} style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }} />
                </button>
              ))}
            </div>
          </div>
        )}

        {team.slug === 'pai-viceroy-tirupati' && (
          <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem', borderTop: '4px solid #1d4ed8' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem' }}>
              <div>
                <div className="section-eyebrow">Official TPL Honours</div>
                <h2 className="section-title" style={{ margin: 0 }}>Pai Viceroy Tirupati — Season 1 Runners-Up</h2>
              </div>
              <span className="badge badge-blue">₹75,000 Runners-Up</span>
            </div>

            <div className="poster-spotlight-grid" style={{ marginBottom: 0 }}>
              <button
                type="button"
                onClick={() => setLightboxPhoto({ src: SEASON1_RUNNERS_PHOTO, title: 'Pai Viceroy Tirupati — TPL Season 1 Runners-Up (₹75,000 Prize)' })}
                style={{ border: '1px solid #dbe6fb', padding: 0, borderRadius: '12px', overflow: 'hidden', aspectRatio: '16 / 9', background: '#0b2463', cursor: 'pointer' }}
              >
                <img src={SEASON1_RUNNERS_PHOTO} alt="Pai Viceroy Tirupati — TPL Season 1 Runners-Up" style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }} />
              </button>
              <div style={{ display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: '0.65rem', padding: '0.25rem 0.5rem' }}>
                <div style={{ fontWeight: 800, fontSize: '1.15rem', color: 'var(--navy-900)' }}>TPL Season 1 Runners-Up</div>
                <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--slate-400)', lineHeight: 1.55 }}>
                  Pai Viceroy Tirupati finished as TPL Season 1 Runners-Up in the grand final, receiving the Runners-Up award and ₹75,000 cash prize on stage.
                </p>
              </div>
            </div>
          </div>
        )}

        {/* Leadership & Performance Stats */}
        <div className="grid grid-4">
          <div className="tpl-card">
            <div className="section-eyebrow">Captain</div>
            <div style={{ fontWeight: 700, fontSize: '1.05rem' }}>{captain?.full_name || 'To Be Announced'}</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Vice-Captain</div>
            <div style={{ fontWeight: 700, fontSize: '1.05rem' }}>{viceCaptain?.full_name || 'To Be Announced'}</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Head Coach & Owner</div>
            <div style={{ fontWeight: 700, fontSize: '0.96rem' }}>{team.head_coach || 'TBA'}</div>
            <div style={{ fontSize: '0.8rem', color: 'var(--slate-400)' }}>{team.owner_name || team.management_details || 'Franchise Management'}</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Match Record</div>
            <div className="font-display" style={{ fontSize: '1.5rem', fontWeight: 800, color: 'var(--gold-300)' }}>
              {won}W - {completed.length - won}L
            </div>
            <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{matches.length} Total Fixtures</div>
          </div>
        </div>

        {/* Squad Grouped by Category */}
        <div>
          <h2 className="section-title" style={{ marginBottom: '1.25rem' }}>
            <Shield size={22} style={{ verticalAlign: 'middle', color: 'var(--gold-400)' }} /> Official Squad
          </h2>
          {squad.length > 0 ? (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem' }}>
              {ROLE_GROUPS.map((role) => {
                const groupPlayers = squad.filter((p) => p.playing_role === role);
                if (groupPlayers.length === 0) return null;
                return (
                  <div key={role}>
                    <h3 style={{ color: 'var(--gold-300)', marginBottom: '0.75rem', borderBottom: '1px solid rgba(255,255,255,0.08)', paddingBottom: '0.35rem' }}>
                      {role}s ({groupPlayers.length})
                    </h3>
                    <div className="grid grid-4">
                      {groupPlayers.map((p) => <PlayerCard key={p.id} player={p} />)}
                    </div>
                  </div>
                );
              })}
            </div>
          ) : (
            <EmptyState icon={Users} title="Squad Pending Assignment" description="Approved squad members for this franchise will appear once assigned by admins or published after auction." />
          )}
        </div>

        {/* Match Schedule & Results */}
        <div>
          <h2 className="section-title" style={{ marginBottom: '1.25rem' }}>Team Fixtures & Results</h2>
          {matches.length > 0 ? (
            <div className="grid grid-3">
              {matches.map((m) => (
                <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />
              ))}
            </div>
          ) : (
            <EmptyState title="No Fixtures Scheduled Yet" description="Matches involving this franchise will appear here once scheduled." />
          )}
        </div>
      </section>

      {lightboxPhoto && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" onClick={() => setLightboxPhoto(null)}>
          <div className="modal-panel" style={{ maxWidth: 920 }} onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem', gap: '0.75rem' }}>
              <h3 style={{ margin: 0 }}>{lightboxPhoto.title}</h3>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setLightboxPhoto(null)} aria-label="Close photo">
                <X size={16} />
              </button>
            </div>
            <img src={lightboxPhoto.src} alt={lightboxPhoto.title} style={{ width: '100%', maxHeight: '75vh', objectFit: 'contain', borderRadius: 'var(--radius-sm)', background: '#0b2463' }} />
          </div>
        </div>
      )}
    </div>
  );
}
