import React, { useEffect, useMemo, useState } from 'react';
import { Calendar, ExternalLink } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { MatchCard } from '../components/cricket/MatchCard';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getMatches } from '../services/matchService';
import { getTeams } from '../services/teamService';
import { CRICHEROES_TOURNAMENT_URL } from '../db/season1Data';

const STAGES = [
  { value: '', label: 'All Stages' },
  { value: 'league', label: 'League Stage' },
  { value: 'group_a', label: 'Group A' },
  { value: 'group_b', label: 'Group B' },
  { value: 'qualifier_1', label: 'Qualifier 1' },
  { value: 'eliminator', label: 'Eliminator' },
  { value: 'qualifier_2', label: 'Qualifier 2' },
  { value: 'semi_final', label: 'Semi-Finals' },
  { value: 'final', label: 'Grand Final' },
];

export function FixturesPage({ settings }) {
  usePageMeta('Fixtures & Schedule', 'Complete Tirupati Premier League T20 match schedule, stages, venues, and timings.');
  const [matches, setMatches] = useState([]);
  const [teams, setTeams] = useState([]);
  const [loading, setLoading] = useState(true);
  const [teamFilter, setTeamFilter] = useState('');
  const [stageFilter, setStageFilter] = useState('');
  const [dateFilter, setDateFilter] = useState('');

  useEffect(() => {
    Promise.all([getMatches(), getTeams()])
      .then(([mList, tList]) => {
        setMatches(mList);
        setTeams(tList);
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const filtered = useMemo(() => {
    return matches.filter((m) => {
      if (teamFilter && m.team_a_id !== teamFilter && m.team_b_id !== teamFilter) return false;
      if (stageFilter && m.stage !== stageFilter) return false;
      if (dateFilter && m.match_date !== dateFilter) return false;
      return true;
    });
  }, [matches, teamFilter, stageFilter, dateFilter]);

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Fixtures & Schedule' }]} />
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', flexWrap: 'wrap', gap: '1rem' }}>
            <div>
              <h1>Fixtures & Schedule</h1>
              <p style={{ color: 'var(--slate-300)', margin: 0 }}>
                Full TPL tournament schedule across League, Playoffs, Semi-Finals, and Final.
              </p>
            </div>
            <a
              href={CRICHEROES_TOURNAMENT_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-gold btn-sm"
            >
              Follow Tournament on CricHeroes <ExternalLink size={14} />
            </a>
          </div>
        </div>
      </section>

      <section className="container page-section">
        <div className="filter-bar">
          <select className="form-control" value={teamFilter} onChange={(e) => setTeamFilter(e.target.value)}>
            <option value="">All Teams</option>
            {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
          </select>
          <select className="form-control" value={stageFilter} onChange={(e) => setStageFilter(e.target.value)}>
            {STAGES.map((s) => <option key={s.value} value={s.value}>{s.label}</option>)}
          </select>
          <input type="date" className="form-control" value={dateFilter} onChange={(e) => setDateFilter(e.target.value)} aria-label="Filter by date" />
          {(teamFilter || stageFilter || dateFilter) && (
            <button type="button" className="btn btn-outline btn-sm" onClick={() => { setTeamFilter(''); setStageFilter(''); setDateFilter(''); }}>
              Clear Filters
            </button>
          )}
        </div>

        {loading ? (
          <CardSkeleton count={6} />
        ) : filtered.length > 0 ? (
          <div className="grid grid-3">
            {filtered.map((m) => <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />)}
          </div>
        ) : (
          <EmptyState icon={Calendar} title="No Fixtures Match Filters" description="No fixtures found for the selected team, stage, or date." />
        )}
      </section>
    </div>
  );
}
