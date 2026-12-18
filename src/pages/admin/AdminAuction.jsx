import React, { useEffect, useState } from 'react';
import { Plus, Trash2, Edit3 } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { StatusBadge } from '../../components/common/StatusBadge';
import { getAuctionResults, saveAuctionEntry, deleteAuctionEntry } from '../../services/auctionService';
import { adminGetAllPlayers } from '../../services/playerService';
import { getTeams } from '../../services/teamService';
import { formatCurrencyINR } from '../../utils/formatters';

export function AdminAuction() {
  usePageMeta('Auction Management', 'Enter base/sold prices, assign teams, mark sold/unsold, and publish TPL auction results.');
  const toast = useToast();
  const [results, setResults] = useState([]);
  const [players, setPlayers] = useState([]);
  const [teams, setTeams] = useState([]);
  const [editing, setEditing] = useState(null);

  const load = () => {
    getAuctionResults({ includeUnpublished: true }).then((d) => setResults(d.results)).catch(() => {});
    adminGetAllPlayers({ status: 'approved' }).then(setPlayers).catch(() => {});
    getTeams({ includeUnpublished: true }).then(setTeams).catch(() => {});
  };

  useEffect(() => { load(); }, []);

  const handleSave = async (e) => {
    e.preventDefault();
    try {
      await saveAuctionEntry(editing);
      toast.success('Auction record saved.');
      setEditing(null);
      load();
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleDelete = async (id) => {
    if (!window.confirm('Remove this auction entry?')) return;
    try {
      await deleteAuctionEntry(id);
      toast.success('Auction record deleted.');
      load();
    } catch (err) {
      toast.error(err.message || 'Could not delete auction record.');
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Published Auction Portal</div>
          <h1 className="section-title">Auction Management</h1>
        </div>
        <button
          type="button"
          className="btn btn-gold btn-sm"
          onClick={() =>
            setEditing({
              player_id: players[0]?.id || '',
              team_id: '',
              playing_category: players[0]?.playing_role || 'Batsman',
              base_price: 50000,
              sold_price: 50000,
              status: 'sold',
              auction_order: results.length + 1,
              is_published: true,
            })
          }
        >
          <Plus size={15} /> Add Auction Result
        </button>
      </div>

      <div className="data-table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>Player</th>
              <th>Category</th>
              <th>Base Price</th>
              <th>Sold Price</th>
              <th>Purchased Team</th>
              <th>Status</th>
              <th>Published</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {results.map((r) => (
              <tr key={r.id}>
                <td><strong>{r.player?.full_name || 'Player'}</strong></td>
                <td>{r.playing_category}</td>
                <td>{formatCurrencyINR(r.base_price)}</td>
                <td><strong style={{ color: 'var(--gold-300)' }}>{r.status === 'sold' ? formatCurrencyINR(r.sold_price) : '—'}</strong></td>
                <td>{r.team?.name || '—'}</td>
                <td><StatusBadge status={r.status} /></td>
                <td>{r.is_published ? 'Yes' : 'Draft'}</td>
                <td style={{ display: 'flex', gap: '0.4rem' }}>
                  <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing({ ...r })}><Edit3 size={14} /></button>
                  <button type="button" className="btn btn-danger btn-sm" onClick={() => handleDelete(r.id)}><Trash2 size={14} /></button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {editing && (
        <div className="modal-backdrop" onClick={() => setEditing(null)}>
          <form className="modal-panel" onClick={(e) => e.stopPropagation()} onSubmit={handleSave}>
            <h2>{editing.id ? 'Edit Auction Entry' : 'New Auction Result'}</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Approved Player</label>
                <select
                  required
                  className="form-control"
                  value={editing.player_id}
                  onChange={(e) => {
                    const p = players.find((x) => x.id === e.target.value);
                    setEditing({ ...editing, player_id: e.target.value, playing_category: p?.playing_role || editing.playing_category });
                  }}
                >
                  <option value="">Select Player</option>
                  {players.map((p) => <option key={p.id} value={p.id}>{p.full_name} ({p.playing_role})</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Category</label>
                <select className="form-control" value={editing.playing_category} onChange={(e) => setEditing({ ...editing, playing_category: e.target.value })}>
                  <option value="Batsman">Batsman</option>
                  <option value="Bowler">Bowler</option>
                  <option value="All-rounder">All-rounder</option>
                  <option value="Wicketkeeper">Wicketkeeper</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Status</label>
                <select className="form-control" value={editing.status} onChange={(e) => setEditing({ ...editing, status: e.target.value })}>
                  <option value="shortlisted">Shortlisted</option>
                  <option value="sold">Sold</option>
                  <option value="unsold">Unsold</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Purchased Team</label>
                <select className="form-control" value={editing.team_id || ''} onChange={(e) => setEditing({ ...editing, team_id: e.target.value })} disabled={editing.status !== 'sold'}>
                  <option value="">None</option>
                  {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Base Price (INR)</label>
                <input type="number" min="0" className="form-control" value={editing.base_price} onChange={(e) => setEditing({ ...editing, base_price: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Sold Price (INR)</label>
                <input type="number" min="0" className="form-control" value={editing.sold_price || ''} onChange={(e) => setEditing({ ...editing, sold_price: e.target.value })} disabled={editing.status !== 'sold'} />
              </div>
              <label className="form-group full" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={Boolean(editing.is_published)} onChange={(e) => setEditing({ ...editing, is_published: e.target.checked })} />
                <span>Publish publicly on Auction Results page</span>
              </label>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', justifyContent: 'flex-end', marginTop: '1rem' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing(null)}>Cancel</button>
              <button type="submit" className="btn btn-gold btn-sm">Save Auction Result</button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
