import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Plus, Edit3, ClipboardList } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { StatusBadge } from '../../components/common/StatusBadge';
import { getMatches, saveMatch } from '../../services/matchService';
import { getTeams } from '../../services/teamService';
import { formatDate, formatTime12h } from '../../utils/formatters';

export function AdminMatches() {
  usePageMeta('Match & Fixture Management', 'Create, edit, postpone, and cancel TPL fixtures.');
  const toast = useToast();
  const [matches, setMatches] = useState([]);
  const [teams, setTeams] = useState([]);
  const [editing, setEditing] = useState(null);

  const load = () => {
    getMatches().then(setMatches).catch(() => {});
    getTeams({ includeUnpublished: true }).then(setTeams).catch(() => {});
  };

  useEffect(() => { load(); }, []);

  const handleSave = async (e) => {
    e.preventDefault();
    if (editing.team_a_id === editing.team_b_id) {
      toast.error('Team A and Team B must be different.');
      return;
    }
    try {
      await saveMatch(editing);
      toast.success('Fixture saved.');
      setEditing(null);
      load();
    } catch (err) {
      toast.error(err.message);
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Schedule Control</div>
          <h1 className="section-title">Fixtures & Matches</h1>
        </div>
        <button
          type="button"
          className="btn btn-gold btn-sm"
          onClick={() =>
            setEditing({
              match_number: matches.length + 1,
              season: 2026,
              stage: 'league',
              team_a_id: teams[0]?.id || '',
              team_b_id: teams[1]?.id || '',
              match_date: new Date().toISOString().slice(0, 10),
              match_time: '19:30:00',
              venue: 'Tirupati TPL Stadium',
              status: 'upcoming',
              overs_limit: 20,
              is_live_enabled: false,
            })
          }
        >
          <Plus size={15} /> Create Fixture
        </button>
      </div>

      <div className="data-table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>#</th>
              <th>Stage</th>
              <th>Matchup</th>
              <th>Date & Time</th>
              <th>Venue</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {matches.map((m) => (
              <tr key={m.id}>
                <td><strong>M{m.match_number}</strong></td>
                <td style={{ textTransform: 'capitalize' }}>{String(m.stage).replace('_', ' ')}</td>
                <td>{m.team_a?.short_code} vs {m.team_b?.short_code}</td>
                <td>{formatDate(m.match_date)} • {formatTime12h(m.match_time)}</td>
                <td>{m.venue}</td>
                <td><StatusBadge status={m.status} /></td>
                <td style={{ display: 'flex', gap: '0.4rem' }}>
                  <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing({ ...m })}><Edit3 size={14} /></button>
                  <Link to={`/admin/scorecards?match=${m.id}`} className="btn btn-royal btn-sm" title="Manage Scorecard">
                    <ClipboardList size={14} /> Score
                  </Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {editing && (
        <div className="modal-backdrop" onClick={() => setEditing(null)}>
          <form className="modal-panel" onClick={(e) => e.stopPropagation()} onSubmit={handleSave}>
            <h2>{editing.id ? `Edit Match #${editing.match_number}` : 'Create Match Fixture'}</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Match Number</label>
                <input type="number" min="1" required className="form-control" value={editing.match_number} onChange={(e) => setEditing({ ...editing, match_number: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Stage</label>
                <select className="form-control" value={editing.stage} onChange={(e) => setEditing({ ...editing, stage: e.target.value })}>
                  <option value="league">League Stage</option>
                  <option value="group_a">Group A</option>
                  <option value="group_b">Group B</option>
                  <option value="qualifier_1">Qualifier 1</option>
                  <option value="eliminator">Eliminator</option>
                  <option value="qualifier_2">Qualifier 2</option>
                  <option value="semi_final">Semi-Final</option>
                  <option value="final">Final</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Team A</label>
                <select required className="form-control" value={editing.team_a_id} onChange={(e) => setEditing({ ...editing, team_a_id: e.target.value })}>
                  {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Team B</label>
                <select required className="form-control" value={editing.team_b_id} onChange={(e) => setEditing({ ...editing, team_b_id: e.target.value })}>
                  {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Match Date</label>
                <input type="date" required className="form-control" value={editing.match_date} onChange={(e) => setEditing({ ...editing, match_date: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Match Time</label>
                <input type="time" required className="form-control" value={String(editing.match_time || '19:30').slice(0, 5)} onChange={(e) => setEditing({ ...editing, match_time: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Venue</label>
                <input required className="form-control" value={editing.venue} onChange={(e) => setEditing({ ...editing, venue: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Match Status</label>
                <select className="form-control" value={editing.status} onChange={(e) => setEditing({ ...editing, status: e.target.value })}>
                  <option value="upcoming">Upcoming</option>
                  <option value="live">Live</option>
                  <option value="completed">Completed</option>
                  <option value="postponed">Postponed</option>
                  <option value="cancelled">Cancelled</option>
                  <option value="no_result">No Result</option>
                </select>
              </div>
              <label className="form-group full" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={Boolean(editing.is_live_enabled)} onChange={(e) => setEditing({ ...editing, is_live_enabled: e.target.checked })} />
                <span>Enable Live Match Display (only when live scoring is active)</span>
              </label>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', justifyContent: 'flex-end', marginTop: '1rem' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing(null)}>Cancel</button>
              <button type="submit" className="btn btn-gold btn-sm">Save Fixture</button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
