import React, { useEffect, useState } from 'react';
import { Plus, Trash2, Edit3 } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { TeamEmblem } from '../../assets/teamLogos';
import { getTeams, saveTeam, deleteTeam } from '../../services/teamService';
import { adminGetAllPlayers } from '../../services/playerService';
import { uploadFileToBucket } from '../../services/storageService';

const EMPTY_TEAM = {
  name: '', short_code: '', slug: '', primary_color: '#12327a', secondary_color: '#f59e0b',
  owner_name: '', head_coach: '', home_ground: 'Tirupati TPL Stadium', description: '',
  captain_player_id: '', vice_captain_player_id: '', logo_url: '', banner_url: '', is_published: true,
};

export function AdminTeams() {
  usePageMeta('Manage Teams', 'Create and manage the 10 TPL franchises, logos, colors, captains, and coaches.');
  const toast = useToast();
  const [teams, setTeams] = useState([]);
  const [players, setPlayers] = useState([]);
  const [editing, setEditing] = useState(null);

  const load = () => {
    getTeams({ includeUnpublished: true }).then(setTeams).catch(() => {});
    adminGetAllPlayers({ status: 'approved' }).then(setPlayers).catch(() => {});
  };

  useEffect(() => { load(); }, []);

  const handleUpload = async (field, file) => {
    if (!file) return;
    try {
      const res = await uploadFileToBucket('team-assets', file, 'teams');
      setEditing((prev) => ({ ...prev, [field]: res.previewUrl || res.path }));
      toast.success('Image uploaded.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleSave = async (e) => {
    e.preventDefault();
    try {
      await saveTeam({
        ...editing,
        captain_player_id: editing.captain_player_id || null,
        vice_captain_player_id: editing.vice_captain_player_id || null,
      });
      toast.success('Team saved successfully.');
      setEditing(null);
      load();
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleDelete = async (id) => {
    if (!window.confirm('Delete this franchise?')) return;
    try {
      await deleteTeam(id);
      toast.success('Team deleted.');
      load();
    } catch (err) {
      toast.error(err.message);
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Franchise Control</div>
          <h1 className="section-title">Manage Teams ({teams.length}/10)</h1>
        </div>
        <button type="button" className="btn btn-gold btn-sm" onClick={() => setEditing({ ...EMPTY_TEAM })}>
          <Plus size={15} /> Add Franchise
        </button>
      </div>

      <div className="grid grid-2">
        {teams.map((t) => (
          <div key={t.id} className="tpl-card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '1rem' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
              <TeamEmblem shortCode={t.short_code} primaryColor={t.primary_color} secondaryColor={t.secondary_color} logoUrl={t.logo_url} size={54} name={t.name} />
              <div>
                <h3 style={{ margin: 0 }}>{t.name}</h3>
                <div style={{ fontSize: '0.8rem', color: 'var(--slate-400)' }}>
                  {t.short_code} • Coach: {t.head_coach || 'TBA'} • Squad: {t.squad_count || 0}
                </div>
              </div>
            </div>
            <div style={{ display: 'flex', gap: '0.4rem' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing({ ...t })}><Edit3 size={14} /></button>
              <button type="button" className="btn btn-danger btn-sm" onClick={() => handleDelete(t.id)}><Trash2 size={14} /></button>
            </div>
          </div>
        ))}
      </div>

      {editing && (
        <div className="modal-backdrop" onClick={() => setEditing(null)}>
          <form className="modal-panel" onClick={(e) => e.stopPropagation()} onSubmit={handleSave}>
            <h2>{editing.id ? 'Edit Franchise' : 'Create Franchise'}</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Team Name</label>
                <input required className="form-control" value={editing.name} onChange={(e) => setEditing({ ...editing, name: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Short Code (2-5 chars)</label>
                <input required maxLength={5} className="form-control" value={editing.short_code} onChange={(e) => setEditing({ ...editing, short_code: e.target.value.toUpperCase() })} />
              </div>
              <div className="form-group">
                <label className="form-label">Primary Color</label>
                <input type="color" className="form-control" value={editing.primary_color || '#12327a'} onChange={(e) => setEditing({ ...editing, primary_color: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Secondary Color</label>
                <input type="color" className="form-control" value={editing.secondary_color || '#f59e0b'} onChange={(e) => setEditing({ ...editing, secondary_color: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Owner / Management</label>
                <input className="form-control" value={editing.owner_name || ''} onChange={(e) => setEditing({ ...editing, owner_name: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Head Coach</label>
                <input className="form-control" value={editing.head_coach || ''} onChange={(e) => setEditing({ ...editing, head_coach: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Captain</label>
                <select className="form-control" value={editing.captain_player_id || ''} onChange={(e) => setEditing({ ...editing, captain_player_id: e.target.value })}>
                  <option value="">Not Assigned</option>
                  {players.map((p) => <option key={p.id} value={p.id}>{p.full_name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Vice-Captain</label>
                <select className="form-control" value={editing.vice_captain_player_id || ''} onChange={(e) => setEditing({ ...editing, vice_captain_player_id: e.target.value })}>
                  <option value="">Not Assigned</option>
                  {players.map((p) => <option key={p.id} value={p.id}>{p.full_name}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Upload Team Logo</label>
                <input type="file" accept="image/*" className="form-control" onChange={(e) => handleUpload('logo_url', e.target.files?.[0])} />
              </div>
              <div className="form-group">
                <label className="form-label">Home Ground</label>
                <input className="form-control" value={editing.home_ground || ''} onChange={(e) => setEditing({ ...editing, home_ground: e.target.value })} />
              </div>
              <div className="form-group full">
                <label className="form-label">Description</label>
                <textarea rows={3} className="form-control" value={editing.description || ''} onChange={(e) => setEditing({ ...editing, description: e.target.value })} />
              </div>
              <label className="form-group full" style={{ flexDirection: 'row', alignItems: 'center', gap: '0.5rem' }}>
                <input type="checkbox" checked={editing.is_published !== false} onChange={(e) => setEditing({ ...editing, is_published: e.target.checked })} />
                <span>Published publicly on Teams page</span>
              </label>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', justifyContent: 'flex-end', marginTop: '1rem' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setEditing(null)}>Cancel</button>
              <button type="submit" className="btn btn-gold btn-sm">Save Franchise</button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
