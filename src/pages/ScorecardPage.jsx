import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { ScorecardView } from '../components/cricket/ScorecardView';
import { PageSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getMatchScorecard } from '../services/matchService';

export function ScorecardPage() {
  const { id } = useParams();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    setLoading(true);
    getMatchScorecard(id)
      .then(setData)
      .catch(() => setData(null))
      .finally(() => setLoading(false));
  }, [id]);

  usePageMeta(
    data?.match ? `Scorecard: ${data.match.team_a?.short_code} vs ${data.match.team_b?.short_code}` : 'Match Scorecard',
    'Detailed TPL cricket scorecard with batting, bowling, extras, fall of wickets, and partnerships.'
  );

  if (loading) return <div className="container page-section"><PageSkeleton /></div>;

  if (!data?.match) {
    return (
      <div className="container page-section">
        <EmptyState
          title="Scorecard Not Found"
          description="This match scorecard is unavailable."
          action={<Link to="/matches" className="btn btn-gold btn-sm">Back to Match Centre</Link>}
        />
      </div>
    );
  }

  return (
    <div>
      <section className="page-banner no-print">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Match Centre', to: '/matches' }, { label: `Match #${data.match.match_number} Scorecard` }]} />
          <h1>Official Match Scorecard</h1>
        </div>
      </section>

      <section className="container page-section">
        <ScorecardView data={data} />
        <div style={{ marginTop: '1.5rem' }} className="no-print">
          <Link to="/matches" className="btn btn-outline btn-sm"><ArrowLeft size={15} /> Back to Match Centre</Link>
        </div>
      </section>
    </div>
  );
}
