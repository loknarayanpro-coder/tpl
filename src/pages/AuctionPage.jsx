import React, { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Gavel, User, ExternalLink } from 'lucide-react';
import { useAuth } from '../auth/AuthContext';
import { NDSPORT_AUCTION_URL } from '../db/season1Data';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { StatusBadge } from '../components/common/StatusBadge';
import { TeamEmblem } from '../assets/teamLogos';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getAuctionResults } from '../services/auctionService';
import { getTeams } from '../services/teamService';
import { getPublicStorageUrl } from '../services/storageService';
import { formatCurrencyINR } from '../utils/formatters';

export function AuctionPage() {
  usePageMeta('Player Auction Results', 'Official published Tirupati Premier League player auction results, sold prices, and team squads.');
  const { hasAnyRole } = useAuth();
  const canOpenProfile = hasAnyRole(['super_admin', 'tournament_admin']);
  const [auctionData, setAuctionData] = useState({ results: [], summary: { totalRegistered: 0, shortlisted: 0, sold: 0, unsold: 0 } });
  const [teams, setTeams] = useState([]);
  const [loading, setLoading] = useState(true);

  const [statusFilter, setStatusFilter] = useState('all');
  const [teamFilter, setTeamFilter] = useState('');
  const [roleFilter, setRoleFilter] = useState('');
  const [viewMode, setViewMode] = useState('cards'); // cards | table | squads

  useEffect(() => {
    Promise.all([getAuctionResults(), getTeams()])
      .then(([auc, tList]) => {
        setAuctionData(auc);
        setTeams(tList);
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const filtered = useMemo(() => {
    return auctionData.results.filter((item) => {
      if (statusFilter !== 'all' && item.status !== statusFilter) return false;
      if (teamFilter && item.team_id !== teamFilter) return false;
      if (roleFilter && item.playing_category !== roleFilter) return false;
      return true;
    });
  }, [auctionData.results, statusFilter, teamFilter, roleFilter]);

  const teamSpendSummary = useMemo(() => {
    const map = {};
    for (const t of teams) {
      map[t.id] = { team: t, players: [], totalSpend: 0 };
    }
    for (const r of auctionData.results) {
      if (r.status === 'sold' && r.team_id && map[r.team_id]) {
        map[r.team_id].players.push(r);
        map[r.team_id].totalSpend += Number(r.sold_price || 0);
      }
    }
    return Object.values(map);
  }, [teams, auctionData.results]);

  return (
    <div>
      <section className="page-banner">
        <div className="container" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <Breadcrumbs items={[{ label: 'Auction Results' }]} />
            <h1>Player Auction Results</h1>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}>
              Official published TPL auction outcomes, base & sold prices, unsold pool, and final franchise squads.
            </p>
          </div>
          <a href={NDSPORT_AUCTION_URL} target="_blank" rel="noopener noreferrer" className="btn btn-outline btn-sm">
            ND Sport Auction Portal <ExternalLink size={14} />
          </a>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem' }}>
        {/* Summary KPIs */}
        <div className="grid grid-kpi">
          <div className="tpl-card tpl-card-gold">
            <div className="section-eyebrow">Total Registered</div>
            <div className="font-display" style={{ fontSize: '2.1rem', fontWeight: 800, color: 'var(--gold-300)' }}>
              {auctionData.summary.totalRegistered}
            </div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Shortlisted Pool</div>
            <div className="font-display" style={{ fontSize: '2.1rem', fontWeight: 800, color: '#1d4ed8' }}>
              {auctionData.summary.shortlisted}
            </div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Players Sold</div>
            <div className="font-display" style={{ fontSize: '2.1rem', fontWeight: 800, color: '#059669' }}>
              {auctionData.summary.sold}
            </div>
          </div>
          <div className="tpl-card">
            <div className="section-eyebrow">Players Unsold</div>
            <div className="font-display" style={{ fontSize: '2.1rem', fontWeight: 800, color: 'var(--slate-300)' }}>
              {auctionData.summary.unsold}
            </div>
          </div>
        </div>

        {/* Filters & View Switch */}
        <div className="filter-bar" style={{ justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap' }}>
            <select className="form-control" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
              <option value="all">All Statuses</option>
              <option value="sold">Sold Players</option>
              <option value="unsold">Unsold Players</option>
              <option value="shortlisted">Shortlisted</option>
            </select>
            <select className="form-control" value={teamFilter} onChange={(e) => setTeamFilter(e.target.value)}>
              <option value="">All Franchises</option>
              {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
            </select>
            <select className="form-control" value={roleFilter} onChange={(e) => setRoleFilter(e.target.value)}>
              <option value="">All Categories</option>
              <option value="Batsman">Batsmen</option>
              <option value="Bowler">Bowlers</option>
              <option value="All-rounder">All-rounders</option>
              <option value="Wicketkeeper">Wicketkeepers</option>
            </select>
          </div>

          <div className="tabs-row" style={{ margin: 0 }}>
            <button type="button" className={`tab-btn ${viewMode === 'cards' ? 'active' : ''}`} onClick={() => setViewMode('cards')}>Player Cards</button>
            <button type="button" className={`tab-btn ${viewMode === 'table' ? 'active' : ''}`} onClick={() => setViewMode('table')}>Team-wise Table</button>
            <button type="button" className={`tab-btn ${viewMode === 'squads' ? 'active' : ''}`} onClick={() => setViewMode('squads')}>Final Squads</button>
            <a
              href={NDSPORT_AUCTION_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="tab-btn"
              style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem', background: '#0b2463', color: '#ffffff', borderColor: '#1d4ed8' }}
            >
              For More Auction Data — Click Here <ExternalLink size={13} />
            </a>
          </div>
        </div>

        {loading ? (
          <CardSkeleton count={6} />
        ) : auctionData.results.length === 0 ? (
          <EmptyState icon={Gavel} title="Auction Results Not Published Yet" description="Official player auction results will be published here after the TPL selection & auction process." />
        ) : viewMode === 'cards' ? (
          filtered.length > 0 ? (
            <div className="grid grid-3">
              {filtered.map((item) => {
                const photoUrl = item.player?.photo_path ? getPublicStorageUrl('player-photos', item.player.photo_path) : '';
                const body = (
                  <>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <span className="badge badge-blue">{item.playing_category}</span>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                        {item.player?.player_code && <span className="badge badge-slate">{item.player.player_code}</span>}
                        <StatusBadge status={item.status} />
                      </div>
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
                      <div style={{ width: 62, height: 62, borderRadius: '12px', overflow: 'hidden', border: '2px solid #93c5fd', background: '#0b2463', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                        {photoUrl ? <img src={photoUrl} alt={item.player?.full_name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} /> : <User size={26} color="#ffffff" />}
                      </div>
                      <div>
                        <h3 style={{ margin: 0, fontSize: '1.25rem' }}>{item.player?.full_name || 'Player'}</h3>
                        <div style={{ fontSize: '0.82rem', color: 'var(--slate-400)' }}>{item.team?.name || 'Unsold / Pool'}</div>
                      </div>
                    </div>
                    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.5rem', borderTop: '1px solid var(--border-subtle)', paddingTop: '0.65rem', fontSize: '0.84rem' }}>
                      <div>
                        <span style={{ color: 'var(--slate-400)', display: 'block', fontSize: '0.72rem' }}>Base Price</span>
                        <strong>{formatCurrencyINR(item.base_price)}</strong>
                      </div>
                      <div style={{ textAlign: 'right' }}>
                        <span style={{ color: 'var(--slate-400)', display: 'block', fontSize: '0.72rem' }}>Final Sold Price</span>
                        <strong style={{ color: 'var(--gold-300)' }}>{item.status === 'sold' ? formatCurrencyINR(item.sold_price) : '—'}</strong>
                      </div>
                    </div>
                    {canOpenProfile && (
                      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'flex-end', gap: '0.3rem', fontSize: '0.76rem', color: 'var(--gold-300)', fontWeight: 700 }}>
                        View Player Profile →
                      </div>
                    )}
                  </>
                );
                return canOpenProfile ? (
                  <Link key={item.id} to={`/players/${item.player_id}`} className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.8rem' }}>
                    {body}
                  </Link>
                ) : (
                  <div key={item.id} className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.8rem' }}>
                    {body}
                  </div>
                );
              })}
            </div>
          ) : (
            <EmptyState icon={Gavel} title="No Matching Auction Records" description="Try clearing one of your filters." />
          )
        ) : viewMode === 'table' ? (
          <div className="data-table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Franchise</th>
                  <th>Players Bought</th>
                  <th>Total Spend</th>
                </tr>
              </thead>
              <tbody>
                {teamSpendSummary.map((row) => (
                  <tr key={row.team.id}>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
                        <TeamEmblem shortCode={row.team.short_code} primaryColor={row.team.primary_color} secondaryColor={row.team.secondary_color} logoUrl={row.team.logo_url} size={30} name={row.team.name} />
                        <strong>{row.team.name}</strong>
                      </div>
                    </td>
                    <td>{row.players.length}</td>
                    <td><strong style={{ color: 'var(--gold-300)' }}>{formatCurrencyINR(row.totalSpend)}</strong></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="grid grid-2">
            {teamSpendSummary.map((row) => (
              <div key={row.team.id} className="tpl-card">
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem' }}>
                  <h3 style={{ margin: 0 }}>{row.team.name}</h3>
                  <span className="badge badge-gold">{row.players.length} Signed</span>
                </div>
                {row.players.length > 0 ? (
                  <ul style={{ margin: 0, paddingLeft: '1.1rem', color: 'var(--slate-200)', fontSize: '0.88rem' }}>
                    {row.players.map((p) => (
                      <li key={p.id} style={{ marginBottom: '0.3rem' }}>
                        {canOpenProfile ? (
                          <Link to={`/players/${p.player_id}`} style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem' }}>
                            <strong>{p.player?.full_name}</strong> ({p.playing_category}) — <span style={{ color: 'var(--gold-300)', fontWeight: 700 }}>{formatCurrencyINR(p.sold_price)}</span>
                          </Link>
                        ) : (
                          <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem' }}>
                            <strong>{p.player?.full_name}</strong> ({p.playing_category}) — <span style={{ color: 'var(--gold-300)', fontWeight: 700 }}>{formatCurrencyINR(p.sold_price)}</span>
                          </span>
                        )}
                      </li>
                    ))}
                  </ul>
                ) : (
                  <p style={{ margin: 0, color: 'var(--slate-400)', fontSize: '0.84rem' }}>No auction signings published yet.</p>
                )}
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}
