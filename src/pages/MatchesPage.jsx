import React, { useEffect, useState } from 'react';
import { Activity, Calendar, Trophy, ExternalLink } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { MatchCard } from '../components/cricket/MatchCard';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getMatches } from '../services/matchService';
import { CRICHEROES_TOURNAMENT_URL } from '../db/season1Data';

export function MatchesPage({ settings }) {
  usePageMeta('Match Centre', 'Live match centre, upcoming matches, and verified completed match results for TPL.');
  const [matches, setMatches] = useState([]);
  const [loading, setLoading] = useState(true);
  const [tab, setTab] = useState('all');

  useEffect(() => {
    getMatches()
      .then(setMatches)
      .catch(() => setMatches([]))
      .finally(() => setLoading(false));
  }, []);

  const liveMatches = matches.filter((m) => m.status === 'live' && m.is_live_enabled && settings?.live_scoring_enabled);
  const upcoming = matches.filter((m) => m.status === 'upcoming');
  const completed = matches.filter((m) => m.status === 'completed');

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Match Centre' }]} />
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', flexWrap: 'wrap', gap: '1rem' }}>
            <div>
              <h1>Match Centre</h1>
              <p style={{ color: 'var(--slate-300)', margin: 0 }}>
                Official TPL upcoming matches, verified results, scorecards, and authorized live scoring updates.
              </p>
            </div>
            <a
              href={CRICHEROES_TOURNAMENT_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-gold btn-sm"
            >
              Follow Matches on CricHeroes <ExternalLink size={14} />
            </a>
          </div>
        </div>
      </section>

      <section className="container page-section">
        <div className="tabs-row">
          <button type="button" className={`tab-btn ${tab === 'all' ? 'active' : ''}`} onClick={() => setTab('all')}>All ({matches.length})</button>
          <button type="button" className={`tab-btn ${tab === 'upcoming' ? 'active' : ''}`} onClick={() => setTab('upcoming')}>Upcoming ({upcoming.length})</button>
          <button type="button" className={`tab-btn ${tab === 'completed' ? 'active' : ''}`} onClick={() => setTab('completed')}>Completed ({completed.length})</button>
        </div>

        {/* Live Match Section — Only rendered if live scoring is enabled and match is genuinely live */}
        {settings?.live_scoring_enabled && liveMatches.length > 0 && (
          <div style={{ marginBottom: '2rem' }}>
            <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', color: '#fca5a5', marginBottom: '1rem' }}>
              <Activity size={20} /> Live Now
            </h2>
            <div className="grid grid-2">
              {liveMatches.map((m) => <MatchCard key={m.id} match={m} liveScoringEnabled />)}
            </div>
          </div>
        )}

        {loading ? (
          <CardSkeleton count={6} />
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '2rem' }}>
            {(tab === 'all' || tab === 'upcoming') && (
              <div>
                <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '1rem' }}>
                  <Calendar size={20} color="var(--gold-400)" /> Upcoming Matches
                </h2>
                {upcoming.length > 0 ? (
                  <div className="grid grid-3">
                    {upcoming.map((m) => <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />)}
                  </div>
                ) : (
                  <EmptyState icon={Calendar} title="No Upcoming Matches" description="Upcoming fixtures will be displayed once published by administrators." />
                )}
              </div>
            )}

            {(tab === 'all' || tab === 'completed') && (
              <div>
                <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '1rem' }}>
                  <Trophy size={20} color="var(--gold-400)" /> Completed Matches
                </h2>
                {completed.length > 0 ? (
                  <div className="grid grid-3">
                    {completed.map((m) => <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />)}
                  </div>
                ) : (
                  <EmptyState icon={Trophy} title="No Completed Matches" description="Completed match results and scorecards appear here once verified." />
                )}
              </div>
            )}
          </div>
        )}
      </section>
    </div>
  );
}
