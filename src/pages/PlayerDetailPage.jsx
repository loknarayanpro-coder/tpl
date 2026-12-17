import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { MapPin, Award, ArrowLeft, ExternalLink, Gavel } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { PageSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { useToast } from '../components/common/ToastContext';
import { getPublicPlayerById } from '../services/playerService';
import { getPlayerStatistics } from '../services/statsService';
import { getAuctionResultByPlayerId } from '../services/auctionService';
import { getPublicStorageUrl } from '../services/storageService';
import { NDSPORT_AUCTION_URL } from '../db/season1Data';
import { formatCurrencyINR } from '../utils/formatters';

export function PlayerDetailPage() {
  const { id } = useParams();
  const toast = useToast();
  const [player, setPlayer] = useState(null);
  const [auction, setAuction] = useState(null);
  const [stats, setStats] = useState({ batting: null, bowling: null, fielding: null });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    setLoading(true);
    Promise.all([getPublicPlayerById(id), getPlayerStatistics(), getAuctionResultByPlayerId(id)])
      .then(([p, allStats, auc]) => {
        setPlayer(p);
        setAuction(auc);
        if (p) {
          setStats({
            batting: allStats.batting.find((b) => b.player_id === p.id) || null,
            bowling: allStats.bowling.find((bw) => bw.player_id === p.id) || null,
            fielding: allStats.fielding.find((f) => f.player_id === p.id) || null,
          });
        }
      })
      .catch(() => setPlayer(null))
      .finally(() => setLoading(false));
  }, [id]);

  usePageMeta(player?.full_name || 'Player Profile (Admin)', 'Admin-only TPL player profile and official match statistics.', { noIndex: true });

  if (loading) return <div className="container page-section"><PageSkeleton /></div>;

  if (!player) {
    return (
      <div className="container page-section">
        <EmptyState
          title="Player Profile Not Found"
          description="This player profile is either unavailable or pending approval."
          action={<Link to="/players" className="btn btn-gold btn-sm">Back to Directory</Link>}
        />
      </div>
    );
  }

  const photoUrl = player.photo_path ? getPublicStorageUrl('player-photos', player.photo_path) : '';
  const initials = (player.full_name || 'PL').replace(/\(demo.*?\)/gi, '').trim().split(/\s+/).slice(0, 2).map((w) => w[0]?.toUpperCase() || '').join('');
  const ndsportUrl = auction?.external_url || NDSPORT_AUCTION_URL;

  const handleOpenNdSport = () => {
    navigator.clipboard?.writeText(player.full_name).catch(() => { });
    toast.info(`Copied "${player.full_name}" — paste or search in ND Sport if needed.`);
  };

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Players', to: '/players' }, { label: player.full_name }]} />
          <div style={{ display: 'flex', alignItems: 'center', gap: '1.5rem', flexWrap: 'wrap' }}>
            <div style={{ width: 112, height: 112, borderRadius: '18px', overflow: 'hidden', border: '3px solid #93c5fd', background: `linear-gradient(145deg, ${player.team_primary_color || '#1d4ed8'}, #0b2463)`, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
              {photoUrl ? (
                <img src={photoUrl} alt={player.full_name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
              ) : (
                <>
                  <span className="font-display" style={{ fontSize: '2.35rem', fontWeight: 800, color: '#ffffff', lineHeight: 1 }}>{initials}</span>
                  {player.jersey_number !== null && player.jersey_number !== undefined && (
                    <span style={{ fontSize: '0.82rem', color: '#dbeafe', fontWeight: 700, marginTop: 4 }}>#{player.jersey_number}</span>
                  )}
                </>
              )}
            </div>
            <div>
              <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                <span className="badge badge-gold">{player.playing_role}</span>
                {player.player_code && <span className="badge badge-blue">{player.player_code}</span>}
                {player.jersey_number !== null && player.jersey_number !== undefined && (
                  <span className="badge badge-green">Jersey #{player.jersey_number}</span>
                )}
              </div>
              <h1 style={{ margin: '0.35rem 0 0.25rem' }}>{player.full_name}</h1>
              <div style={{ color: 'var(--slate-200)', display: 'flex', gap: '1rem', flexWrap: 'wrap', fontSize: '0.9rem' }}>
                <span>{player.team_name ? <Link to={`/teams/${player.team_slug}`} style={{ color: 'var(--gold-300)', textDecoration: 'underline' }}>{player.team_name}</Link> : 'Unassigned / Pool'}</span>
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}><MapPin size={14} color="var(--gold-400)" /> {player.city}, {player.district}, {player.state}</span>
              </div>
            </div>
          </div>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem' }}>
        <div className="grid grid-4">
          <div className="tpl-card">
            <div className="section-eyebrow">Batting Style</div>
            <div style={{ fontWeight: 700, fontSize: '1.1rem' }}>{player.batting_style}</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Bowling Style</div>
            <div style={{ fontWeight: 700, fontSize: '1.1rem' }}>{player.bowling_style}</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Experience</div>
            <div style={{ fontWeight: 700, fontSize: '1.1rem' }}>{player.years_experience} Years</div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Previous Club / Role</div>
            <div style={{ fontWeight: 700, fontSize: '1rem' }}>{player.previous_club || '—'}</div>
            <div style={{ fontSize: '0.8rem', color: 'var(--slate-400)' }}>{player.preferred_position || ''}</div>
          </div>
        </div>

        {/* Season 1 Auction Card */}
        {auction && (
          <div className="tpl-card tpl-card-gold" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
            <div>
              <div className="section-eyebrow" style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                <Gavel size={14} /> Official Auction Record
              </div>
              <h2 style={{ margin: '0.2rem 0 0.25rem', fontSize: '1.55rem' }}>
                {auction.status === 'sold'
                  ? `Sold to ${auction.team?.name || player.team_name} — ${formatCurrencyINR(auction.sold_price)}`
                  : `Auction Status: ${auction.status}`}
              </h2>
              <div style={{ fontSize: '0.86rem', color: 'var(--slate-400)' }}>
                {player.player_code || `UID-${player.jersey_number}`} • Category: {auction.playing_category} • Base Price: {formatCurrencyINR(auction.base_price)}
              </div>
            </div>

            <a
              href={ndsportUrl}
              target="_blank"
              rel="noopener noreferrer"
              onClick={handleOpenNdSport}
              className="btn btn-outline btn-sm"
            >
              ND Sport Auction Portal <ExternalLink size={15} />
            </a>
          </div>
        )}

        {/* Career TPL Statistics from Verified Scorecards */}
        <div className="tpl-card tpl-card-gold">
          <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '1rem' }}>
            <Award size={20} color="var(--gold-400)" /> Verified TPL Career Statistics
          </h2>

          <div className="grid grid-3">
            <div style={{ background: '#eef4ff', border: '1px solid #dbe5f5', padding: '1rem', borderRadius: 'var(--radius-md)' }}>
              <div className="section-eyebrow">Batting</div>
              {stats.batting ? (
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.45rem', fontSize: '0.88rem' }}>
                  <div>Matches: <strong>{stats.batting.matches}</strong></div>
                  <div>Innings: <strong>{stats.batting.innings}</strong></div>
                  <div>Runs: <strong style={{ color: 'var(--gold-300)' }}>{stats.batting.total_runs}</strong></div>
                  <div>Highest: <strong>{stats.batting.highest_score}</strong></div>
                  <div>Average: <strong>{stats.batting.batting_average}</strong></div>
                  <div>Strike Rate: <strong>{stats.batting.strike_rate}</strong></div>
                  <div>50s / 100s: <strong>{stats.batting.fifties} / {stats.batting.hundreds}</strong></div>
                  <div>4s / 6s: <strong>{stats.batting.fours} / {stats.batting.sixes}</strong></div>
                </div>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.85rem' }}>No batting innings recorded yet.</p>
              )}
            </div>

            <div style={{ background: '#eef4ff', border: '1px solid #dbe5f5', padding: '1rem', borderRadius: 'var(--radius-md)' }}>
              <div className="section-eyebrow">Bowling</div>
              {stats.bowling ? (
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.45rem', fontSize: '0.88rem' }}>
                  <div>Matches: <strong>{stats.bowling.matches}</strong></div>
                  <div>Overs: <strong>{stats.bowling.overs}</strong></div>
                  <div>Wickets: <strong style={{ color: 'var(--gold-300)' }}>{stats.bowling.wickets}</strong></div>
                  <div>Best: <strong>{stats.bowling.best_figures}</strong></div>
                  <div>Economy: <strong>{stats.bowling.economy_rate}</strong></div>
                  <div>Average: <strong>{stats.bowling.bowling_average ?? '—'}</strong></div>
                  <div>Runs: <strong>{stats.bowling.runs_conceded}</strong></div>
                  <div>Maidens: <strong>{stats.bowling.maidens}</strong></div>
                </div>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.85rem' }}>No bowling figures recorded yet.</p>
              )}
            </div>

            <div style={{ background: '#eef4ff', border: '1px solid #dbe5f5', padding: '1rem', borderRadius: 'var(--radius-md)' }}>
              <div className="section-eyebrow">Fielding</div>
              {stats.fielding ? (
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.45rem', fontSize: '0.88rem' }}>
                  <div>Matches: <strong>{stats.fielding.matches}</strong></div>
                  <div>Catches: <strong style={{ color: 'var(--gold-300)' }}>{stats.fielding.catches}</strong></div>
                  <div>Run-outs: <strong>{stats.fielding.run_outs}</strong></div>
                  <div>Stumpings: <strong>{stats.fielding.stumpings}</strong></div>
                </div>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.85rem' }}>No fielding dismissals recorded yet.</p>
              )}
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', gap: '0.75rem', flexWrap: 'wrap' }}>
          <Link to="/players" className="btn btn-outline btn-sm">
            <ArrowLeft size={15} /> Back to Player Directory
          </Link>
          <a
            href={ndsportUrl}
            target="_blank"
            rel="noopener noreferrer"
            onClick={handleOpenNdSport}
            className="btn btn-outline btn-sm"
          >
            Open Full ND Sport Auction Portal <ExternalLink size={15} />
          </a>
        </div>
      </section>
    </div>
  );
}
