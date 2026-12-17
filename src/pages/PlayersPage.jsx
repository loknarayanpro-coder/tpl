import React, { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Search, Users } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { PlayerCard } from '../components/cricket/PlayerCard';
import { Pagination } from '../components/common/Pagination';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getPublicPlayers } from '../services/playerService';
import { getTeams } from '../services/teamService';
import { getAuctionResults } from '../services/auctionService';

const ROLE_TABS = ['All', 'Batsman', 'Bowler', 'All-rounder', 'Wicketkeeper'];
const PAGE_SIZE = 12;

export function PlayersPage() {
  usePageMeta('Player Directory', 'Browse verified Tirupati Premier League players across Batsmen, Bowlers, All-rounders, and Wicketkeepers.');
  const [searchParams] = useSearchParams();
  const [players, setPlayers] = useState([]);
  const [teams, setTeams] = useState([]);
  const [loading, setLoading] = useState(true);

  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [role, setRole] = useState('All');
  const [teamId, setTeamId] = useState('');
  const [sortBy, setSortBy] = useState('bid_desc');
  const [page, setPage] = useState(1);

  useEffect(() => {
    setSearch(searchParams.get('q') || '');
  }, [searchParams]);

  useEffect(() => {
    Promise.all([getPublicPlayers(), getTeams(), getAuctionResults()])
      .then(([pList, tList, aucData]) => {
        const aucMap = {};
        for (const r of aucData?.results || []) {
          aucMap[r.player_id] = r;
        }
        const enriched = pList.map((p) => {
          const auc = aucMap[p.id];
          return {
            ...p,
            sold_price: auc?.status === 'sold' ? Number(auc.sold_price || 0) : 0,
            base_price: Number(auc?.base_price || 0),
            auction_status: auc?.status || null,
          };
        });
        setPlayers(enriched);
        setTeams(tList);
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const filtered = useMemo(() => {
    let list = [...players];
    if (search.trim()) {
      const q = search.trim().toLowerCase();
      list = list.filter((p) => p.full_name.toLowerCase().includes(q) || (p.player_code || '').toLowerCase().includes(q));
    }
    if (role !== 'All') list = list.filter((p) => p.playing_role === role);
    if (teamId) list = list.filter((p) => p.current_team_id === teamId);
    list.sort((a, b) => {
      if (sortBy === 'bid_desc') {
        const diff = Number(b.sold_price || 0) - Number(a.sold_price || 0);
        if (diff !== 0) return diff;
        const baseDiff = Number(b.base_price || 0) - Number(a.base_price || 0);
        if (baseDiff !== 0) return baseDiff;
        return a.full_name.localeCompare(b.full_name);
      }
      if (sortBy === 'bid_asc') {
        const diff = Number(a.sold_price || 0) - Number(b.sold_price || 0);
        if (diff !== 0) return diff;
        return a.full_name.localeCompare(b.full_name);
      }
      if (sortBy === 'name') return a.full_name.localeCompare(b.full_name);
      return new Date(b.created_at) - new Date(a.created_at);
    });
    return list;
  }, [players, search, role, teamId, sortBy]);

  const totalPages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const paginated = filtered.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);

  const handleFilterChange = (setter) => (val) => {
    setter(val);
    setPage(1);
  };

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Player Directory' }]} />
          <h1>Player Directory</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Verified & approved TPL players across all 10 franchises and player categories.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <div className="tabs-row">
          {ROLE_TABS.map((r) => (
            <button
              key={r}
              type="button"
              className={`tab-btn ${role === r ? 'active' : ''}`}
              onClick={() => handleFilterChange(setRole)(r)}
            >
              {r === 'All' ? 'All Players' : `${r}s`}
            </button>
          ))}
        </div>

        <div className="filter-bar">
          <div className="filter-search-wrap">
            <Search size={15} style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--slate-400)', pointerEvents: 'none' }} />
            <input
              type="search"
              className="form-control"
              style={{ width: '100%', paddingLeft: '2rem' }}
              placeholder="Search player name or ID..."
              value={search}
              onChange={(e) => handleFilterChange(setSearch)(e.target.value)}
            />
          </div>

          <select className="form-control" value={teamId} onChange={(e) => handleFilterChange(setTeamId)(e.target.value)}>
            <option value="">All Teams</option>
            {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
          </select>

          <select className="form-control" value={sortBy} onChange={(e) => handleFilterChange(setSortBy)(e.target.value)}>
            <option value="bid_desc">Sort: Highest Bid → Lowest Bid</option>
            <option value="bid_asc">Sort: Lowest Bid → Highest Bid</option>
            <option value="name">Sort: Name (A–Z)</option>
            <option value="recent">Sort: Recently Added</option>
          </select>

          <span className="badge badge-blue" style={{ justifyContent: 'center' }}>Tirupati District</span>
        </div>

        {loading ? (
          <CardSkeleton count={8} />
        ) : paginated.length > 0 ? (
          <>
            <div className="grid grid-4">
              {paginated.map((p) => <PlayerCard key={p.id} player={p} />)}
            </div>
            <Pagination page={page} totalPages={totalPages} onPageChange={setPage} />
          </>
        ) : (
          <EmptyState icon={Users} title="No Players Found" description="No approved & published players match your current filters." />
        )}
      </section>
    </div>
  );
}
