import React, { useEffect, useState } from 'react';
import { Trophy } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { PointsTableWidget } from '../components/cricket/PointsTableWidget';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getPointsTable } from '../services/statsService';

export function PointsTablePage({ settings }) {
  usePageMeta('Points Table', 'Official Tirupati Premier League standings, points, and Net Run Rate.');
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    getPointsTable(settings?.season_year || 2026)
      .then(setRows)
      .catch(() => setRows([]))
      .finally(() => setLoading(false));
  }, [settings?.season_year]);

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Points Table' }]} />
          <h1>Official Points Table</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Ranked by Points, Wins, Team Score (Runs For), and Net Run Rate (Win: {settings?.points_win ?? 2} pts, NR: {settings?.points_no_result ?? 1} pt). Top {settings?.playoff_spots ?? 4} qualify for Playoffs.
          </p>
        </div>
      </section>

      <section className="container page-section">
        {loading ? (
          <CardSkeleton count={3} />
        ) : rows.length > 0 ? (
          <PointsTableWidget rows={rows} />
        ) : (
          <EmptyState icon={Trophy} title="Points Table Pending Matches" description="Standings will populate automatically once teams are published and verified league matches are recorded." />
        )}
      </section>
    </div>
  );
}
