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
  const [district, setDistrict] = useState('');
  const [sortBy, setSortBy] = useState('name');
  const [page, setPage] = useState(1);

  useEffect(() => {
    setSearch(searchParams.get('q') || '');
  }, [searchParams]);

  useEffect(() => {
    Promise.all([getPublicPlayers(), getTeams()])
      .then(([pList, tList]) => {
        setPlayers(pList);
        setTeams(tList);
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const districts = useMemo(() => {
    return Array.from(new Set(players.map((p) => p.district).filter(Boolean))).sort();
  }, [players]);

  const filtered = useMemo(() => {
    let list = [...players];
    if (search.trim()) {
      const q = search.trim().toLowerCase();
      list = list.filter((p) => p.full_name.toLowerCase().includes(q) || (p.player_code || '').toLowerCase().includes(q));
    }
    if (role !== 'All') list = list.filter((p) => p.playing_role === role);
    if (teamId) list = list.filter((p) => p.current_team_id === teamId);
    if (district) list = list.filter((p) => p.district === district);
    list.sort((a, b) => sortBy === 'name' ? a.full_name.localeCompare(b.full_name) : new Date(b.created_at) - new Date(a.created_at));
    return list;
  }, [players, search, role, teamId, district, sortBy]);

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
          <div style={{ position: 'relative', flex: '1 1 220px' }}>
            <Search size={15} style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--slate-400)' }} />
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

          <select className="form-control" value={district} onChange={(e) => handleFilterChange(setDistrict)(e.target.value)}>
            <option value="">All Districts</option>
            {districts.map((d) => <option key={d} value={d}>{d}</option>)}
          </select>

          <select className="form-control" value={sortBy} onChange={(e) => setSortBy(e.target.value)}>
            <option value="name">Sort: Name (A–Z)</option>
            <option value="recent">Sort: Recently Added</option>
          </select>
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
