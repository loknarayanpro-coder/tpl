import React, { useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { PointsTableWidget } from '../../components/cricket/PointsTableWidget';
import { getPointsTable } from '../../services/statsService';
import { recalculateStandings } from '../../services/matchService';

export function AdminPointsTable({ settings }) {
  usePageMeta('Points Table Management', 'Recalculate and inspect official TPL points table standings and NRR.');
  const toast = useToast();
  const [rows, setRows] = useState([]);
  const [busy, setBusy] = useState(false);

  const load = () => {
    getPointsTable(settings?.season_year || 2026).then(setRows).catch(() => {});
  };

  useEffect(() => { load(); }, [settings?.season_year]);

  const handleRecalc = async () => {
    setBusy(true);
    try {
      await recalculateStandings(settings?.season_year || 2026);
      load();
      toast.success('Points table recalculated from verified league matches.');
    } catch (err) {
      toast.error(err.message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Verified Standings</div>
          <h1 className="section-title">Points Table Management</h1>
        </div>
        <button type="button" className="btn btn-gold btn-sm" onClick={handleRecalc} disabled={busy}>
          <RefreshCw size={15} /> {busy ? 'Recalculating...' : 'Recalculate from Verified Matches'}
        </button>
      </div>
      <PointsTableWidget rows={rows} />
    </div>
  );
}
