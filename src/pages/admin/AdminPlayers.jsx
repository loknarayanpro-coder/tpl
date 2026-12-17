import React, { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Plus, Edit3, Search, Eye } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { adminGetAllPlayers, adminCreatePlayer, adminUpdatePlayer } from '../../services/playerService';
import { getTeams } from '../../services/teamService';
import { uploadFileToBucket } from '../../services/storageService';

const EMPTY_PLAYER = {
  full_name: '', dob: '2000-01-01', gender: 'Male', mobile: '', email: '',
  city: 'Tirupati', district: 'Tirupati', state: 'Andhra Pradesh',
  playing_role: 'Batsman', batting_style: 'Right hand', bowling_style: 'Not applicable',
  years_experience: 2, current_team_id: '', jersey_number: '', player_code: '',
  application_status: 'approved', is_published: true, is_featured: false, photo_path: '',
};

export function AdminPlayers() {
  usePageMeta('Manage Players', 'Add players, edit profiles, assign teams, jersey numbers, and publish player directory.');
  const toast = useToast();
  const [players, setPlayers] = useState([]);
  const [teams, setTeams] = useState([]);
  const [editing, setEditing] = useState(null);
  const [search, setSearch] = useState('');
  const [teamFilter, setTeamFilter] = useState('');
  const [roleFilter, setRoleFilter] = useState('');

  const load = () => {
    adminGetAllPlayers().then(setPlayers).catch(() => {});
    getTeams({ includeUnpublished: true }).then(setTeams).catch(() => {});
  };

  useEffect(() => { load(); }, []);

  const filteredPlayers = useMemo(() => {
    const q = search.trim().toLowerCase();
    return players.filter((p) => {
      if (q && !p.full_name.toLowerCase().includes(q) && !(p.player_code || p.registration_code || '').toLowerCase().includes(q)) {
        return false;
      }
      if (teamFilter && p.current_team_id !== teamFilter) return false;
      if (roleFilter && p.playing_role !== roleFilter) return false;
      return true;
    });
  }, [players, search, teamFilter, roleFilter]);

  const handlePhoto = async (file) => {
    if (!file) return;
    try {
      const res = await uploadFileToBucket('player-photos', file, 'profiles');
      setEditing((prev) => ({ ...prev, photo_path: res.previewUrl || res.path }));
      toast.success('Photo uploaded.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleSave = async (e) => {
    e.preventDefault();
    try {
      const payload = {
        ...editing,
        current_team_id: editing.current_team_id || null,
        jersey_number: editing.jersey_number === '' || editing.jersey_number === null ? null : Number(editing.jersey_number),
        years_experience: Number(editing.years_experience || 0),
      };
      if (editing.id) {
        const { id, player_documents, created_at, updated_at, ...clean } = payload;
        await adminUpdatePlayer(id, clean);
      } else {
        await adminCreatePlayer(payload);
      }
      toast.success('Player profile saved.');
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
          <div className="section-eyebrow">Squad Roster</div>
          <h1 className="section-title">Manage Players</h1>
        </div>
        <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
          <Link to="/players" className="btn btn-outline btn-sm">
            <Eye size={15} /> Player Directory
          </Link>
          <button type="button" className="btn btn-gold btn-sm" onClick={() => setEditing({ ...EMPTY_PLAYER })}>
            <Plus size={15} /> Add Approved Player
          </button>
        </div>
      </div>

      <div className="filter-bar">
        <div className="filter-search-wrap">
          <Search size={16} style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--slate-400)', pointerEvents: 'none' }} />
          <input
            type="search"
            className="form-control"
            style={{ width: '100%', paddingLeft: '2.1rem' }}
            placeholder="Search player name or code..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
        </div>
        <select className="form-control" style={{ maxWidth: 200 }} value={teamFilter} onChange={(e) => setTeamFilter(e.target.value)}>
          <option value="">All Franchises</option>
          {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
        </select>
        <select className="form-control" style={{ maxWidth: 160 }} value={roleFilter} onChange={(e) => setRoleFilter(e.target.value)}>
          <option value="">All Roles</option>
          <option value="Batsman">Batsman</option>
          <option value="Bowler">Bowler</option>
          <option value="All-rounder">All-rounder</option>
          <option value="Wicketkeeper">Wicketkeeper</option>
        </select>
        <span className="badge badge-blue">{filteredPlayers.length} / {players.length}</span>
      </div>

      <div className="data-table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>Player</th>
              <th>Role</th>
              <th>Team</th>
              <th>Jersey</th>
              <th>Active</th>
              <th>Featured</th>
              <th>Edit</th>
            </tr>
          </thead>
          <tbody>
            {filteredPlayers.map((p) => {
              const team = teams.find((t) => t.id === p.current_team_id);
              return (
                <tr key={p.id}>
                  <td>
                    <Link to={`/players/${p.id}`} style={{ fontWeight: 700, color: 'var(--navy-900)' }}>{p.full_name}</Link>
                    <div style={{ fontSize: '0.74rem', color: 'var(--slate-400)' }}>{p.player_code || p.registration_code}</div>
                  </td>
                  <td>{p.playing_role}</td>
                  <td>{team?.name || 'Unassigned'}</td>
                  <td>{p.jersey_number ?? '—'}</td>
                  <td>{p.is_published ? <span className="badge badge-green">Yes</span> : <span className="badge badge-slate">No</span>}</td>
                  <td>{p.is_featured ? <span className="badge badge-gold">Featured</span> : '—'}</td>
                  <td>
                    <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing({ ...p })}><Edit3 size={14} /></button>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      {editing && (
        <div className="modal-backdrop" onClick={() => setEditing(null)}>
          <form className="modal-panel" onClick={(e) => e.stopPropagation()} onSubmit={handleSave}>
            <h2>{editing.id ? 'Edit Player Profile' : 'Add Player'}</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Full Name</label>
                <input required className="form-control" value={editing.full_name} onChange={(e) => setEditing({ ...editing, full_name: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Player Code</label>
                <input className="form-control" value={editing.player_code || ''} onChange={(e) => setEditing({ ...editing, player_code: e.target.value })} placeholder="e.g., TPL-2026-001" />
              </div>
              {!editing.id && (
                <>
                  <div className="form-group">
                    <label className="form-label">Email</label>
                    <input type="email" required className="form-control" value={editing.email} onChange={(e) => setEditing({ ...editing, email: e.target.value })} />
                  </div>
                  <div className="form-group">
                    <label className="form-label">Mobile</label>
                    <input required className="form-control" value={editing.mobile} onChange={(e) => setEditing({ ...editing, mobile: e.target.value })} />
                  </div>
                </>
              )}
              <div className="form-group">
                <label className="form-label">Playing Role</label>
                <select className="form-control" value={editing.playing_role} onChange={(e) => setEditing({ ...editing, playing_role: e.target.value })}>
                  <option value="Batsman">Batsman</option>
                  <option value="Bowler">Bowler</option>
                  <option value="All-rounder">All-rounder</option>
                  <option value="Wicketkeeper">Wicketkeeper</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Assign Team</label>
                <select className="form-control" value={editing.current_team_id || ''} onChange={(e) => setEditing({ ...editing, current_team_id: e.target.value })}>
                  <option value="">Unassigned / Pool</option>
                  {teams.map((t) => <option key={t.id} value={t.id}>{t.name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Jersey Number</label>
                <input type="number" min="0" max="999" className="form-control" value={editing.jersey_number ?? ''} onChange={(e) => setEditing({ ...editing, jersey_number: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">District</label>
                <input className="form-control" value={editing.district || ''} onChange={(e) => setEditing({ ...editing, district: e.target.value })} />
              </div>
              <div className="form-group full">
                <label className="form-label">Upload Player Photo</label>
                <input type="file" accept="image/*" className="form-control" onChange={(e) => handlePhoto(e.target.files?.[0])} />
              </div>
              <label className="form-group" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={Boolean(editing.is_published)} onChange={(e) => setEditing({ ...editing, is_published: e.target.checked })} />
                <span>Active in Admin Directory</span>
              </label>
              <label className="form-group" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={Boolean(editing.is_featured)} onChange={(e) => setEditing({ ...editing, is_featured: e.target.checked })} />
                <span>Featured Star Player</span>
              </label>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', justifyContent: 'flex-end', marginTop: '1rem' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing(null)}>Cancel</button>
              <button type="submit" className="btn btn-gold btn-sm">Save Player</button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
