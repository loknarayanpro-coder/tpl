import React, { useEffect, useState } from 'react';
import { Save, UserCheck, Download } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { useAuth } from '../../auth/AuthContext';
import { updateTournamentSettings } from '../../services/settingsService';
import { getUserRolesList, assignUserRole, removeUserRole, exportFullTournamentBackup } from '../../services/adminService';

function toLocalDatetimeInput(isoString) {
  if (!isoString) return '';
  const d = new Date(isoString);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function AdminSettings({ settings, onSettingsUpdated }) {
  usePageMeta('Tournament Settings & Roles', 'Configure TPL countdown date, venue, rules, registration status, maintenance mode, and user roles.');
  const toast = useToast();
  const { user, isSuperAdmin } = useAuth();
  const [form, setForm] = useState(settings);
  const [users, setUsers] = useState([]);
  const [backingUp, setBackingUp] = useState(false);

  const handleDownloadBackup = async () => {
    setBackingUp(true);
    try {
      const snapshot = await exportFullTournamentBackup();
      const blob = new Blob([JSON.stringify(snapshot, null, 2)], { type: 'application/json;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `tpl-full-backup-${new Date().toISOString().slice(0, 10)}.json`;
      a.click();
      URL.revokeObjectURL(url);
      toast.success('Full database backup JSON downloaded.');
    } catch (err) {
      toast.error(err.message || 'Backup export failed.');
    } finally {
      setBackingUp(false);
    }
  };

  useEffect(() => { setForm(settings); }, [settings]);
  useEffect(() => {
    if (isSuperAdmin) {
      getUserRolesList().then(setUsers).catch((err) => toast.error(err.message || 'Could not load user roles.'));
    }
  }, [isSuperAdmin, toast]);

  const handleSave = async (e) => {
    e.preventDefault();
    try {
      const updated = await updateTournamentSettings({
        tournament_name: form.tournament_name,
        tagline: form.tagline,
        season_year: Number(form.season_year),
        start_datetime: form.start_datetime || null,
        venue_name: form.venue_name,
        venue_city: form.venue_city,
        team_count: Number(form.team_count),
        overs_per_innings: Number(form.overs_per_innings),
        points_win: Number(form.points_win),
        points_loss: Number(form.points_loss),
        points_no_result: Number(form.points_no_result),
        playoff_spots: Number(form.playoff_spots),
        registration_open: Boolean(form.registration_open),
        live_scoring_enabled: Boolean(form.live_scoring_enabled),
        maintenance_mode: Boolean(form.maintenance_mode),
        maintenance_message: form.maintenance_message,
        about_content: {
          ...(form.about_content || {}),
          registration_configured: true,
          season2_configured: true,
          caption_configured: true,
        },
        contact_info: form.contact_info,
      });
      onSettingsUpdated?.(updated);
      toast.success('Tournament settings updated.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  const contact = form?.contact_info || {};
  const social = contact.social || {};

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem' }}>
      <div className="section-header" style={{ marginBottom: 0 }}>
        <div>
          <div className="section-eyebrow">Global Configuration</div>
          <h1 className="section-title">Tournament Settings</h1>
        </div>
      </div>

      <form className="tpl-card tpl-card-gold" onSubmit={handleSave}>
        <div className="form-grid">
          <div className="form-group">
            <label className="form-label">Tournament Name</label>
            <input className="form-control" value={form.tournament_name || ''} onChange={(e) => setForm({ ...form, tournament_name: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Tagline</label>
            <input className="form-control" value={form.tagline || ''} onChange={(e) => setForm({ ...form, tagline: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Official Tournament Start Date (Countdown)</label>
            <input
              type="datetime-local"
              className="form-control"
              value={toLocalDatetimeInput(form.start_datetime)}
              onChange={(e) => setForm({ ...form, start_datetime: e.target.value ? new Date(e.target.value).toISOString() : null })}
            />
          </div>
          <div className="form-group">
            <label className="form-label">Season Year</label>
            <input type="number" className="form-control" value={form.season_year || 2026} onChange={(e) => setForm({ ...form, season_year: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Primary Venue</label>
            <input className="form-control" value={form.venue_name || ''} onChange={(e) => setForm({ ...form, venue_name: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Venue City</label>
            <input className="form-control" value={form.venue_city || ''} onChange={(e) => setForm({ ...form, venue_city: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Team Count</label>
            <input type="number" min="2" max="16" className="form-control" value={form.team_count || 10} onChange={(e) => setForm({ ...form, team_count: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Overs per Innings</label>
            <input type="number" min="5" max="50" className="form-control" value={form.overs_per_innings || 20} onChange={(e) => setForm({ ...form, overs_per_innings: e.target.value })} />
          </div>
          <div className="form-group">
            <label className="form-label">Points (Win / Loss / No Result)</label>
            <div className="admin-grid-3">
              <input type="number" className="form-control" value={form.points_win ?? 2} onChange={(e) => setForm({ ...form, points_win: e.target.value })} />
              <input type="number" className="form-control" value={form.points_loss ?? 0} onChange={(e) => setForm({ ...form, points_loss: e.target.value })} />
              <input type="number" className="form-control" value={form.points_no_result ?? 1} onChange={(e) => setForm({ ...form, points_no_result: e.target.value })} />
            </div>
          </div>
          <div className="form-group">
            <label className="form-label">Playoff Qualification Spots</label>
            <input type="number" min="2" max="8" className="form-control" value={form.playoff_spots ?? 4} onChange={(e) => setForm({ ...form, playoff_spots: e.target.value })} />
          </div>

          <div className="form-group">
            <label className="form-label">Official Contact Email</label>
            <input className="form-control" value={contact.email || ''} onChange={(e) => setForm({ ...form, contact_info: { ...contact, email: e.target.value } })} />
          </div>
          <div className="form-group">
            <label className="form-label">Official Contact Phone</label>
            <input className="form-control" value={contact.phone || ''} onChange={(e) => setForm({ ...form, contact_info: { ...contact, phone: e.target.value } })} />
          </div>
          <div className="form-group full">
            <label className="form-label">Secretariat Address</label>
            <input className="form-control" value={contact.address || ''} onChange={(e) => setForm({ ...form, contact_info: { ...contact, address: e.target.value } })} />
          </div>
          <div className="form-group">
            <label className="form-label">Instagram URL</label>
            <input className="form-control" value={social.instagram || ''} onChange={(e) => setForm({ ...form, contact_info: { ...contact, social: { ...social, instagram: e.target.value } } })} />
          </div>
          <div className="form-group">
            <label className="form-label">YouTube URL</label>
            <input className="form-control" value={social.youtube || ''} onChange={(e) => setForm({ ...form, contact_info: { ...contact, social: { ...social, youtube: e.target.value } } })} />
          </div>

          <div className="form-group full" style={{ display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '1.5rem', paddingTop: '0.5rem' }}>
            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
              <input type="checkbox" checked={Boolean(form.registration_open)} onChange={(e) => setForm({ ...form, registration_open: e.target.checked })} />
              <span>Player Registrations Open</span>
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
              <input type="checkbox" checked={Boolean(form.live_scoring_enabled)} onChange={(e) => setForm({ ...form, live_scoring_enabled: e.target.checked })} />
              <span>Enable Live Match Scoring Display</span>
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', color: '#fca5a5' }}>
              <input type="checkbox" checked={Boolean(form.maintenance_mode)} onChange={(e) => setForm({ ...form, maintenance_mode: e.target.checked })} />
              <span>Website Maintenance Mode</span>
            </label>
          </div>
        </div>

        <div style={{ display: 'flex', gap: '0.7rem', flexWrap: 'wrap', marginTop: '1.25rem' }}>
          <button type="submit" className="btn btn-gold">
            <Save size={15} /> Save Tournament Settings
          </button>
          <button type="button" className="btn btn-outline" onClick={handleDownloadBackup} disabled={backingUp}>
            <Download size={15} /> {backingUp ? 'Exporting Backup...' : 'Download Full Backup (JSON)'}
          </button>
        </div>
      </form>

      {isSuperAdmin && (
        <div className="tpl-card">
          <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <UserCheck size={18} color="var(--gold-400)" /> Role-Based Access Management (Super Admin)
          </h3>
          {users.length > 0 ? (
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>User</th>
                    <th>Current Roles</th>
                    <th>Assign / Remove Role</th>
                  </tr>
                </thead>
                <tbody>
                  {users.map((u) => (
                    <tr key={u.id}>
                      <td><strong>{u.full_name}</strong><div style={{ fontSize: '0.75rem', color: 'var(--slate-400)' }}>{u.email}</div></td>
                      <td>
                        <div style={{ display: 'flex', gap: '0.35rem', flexWrap: 'wrap' }}>
                          {u.roles.map((r) => {
                            const isSelfSuperAdmin = u.id === user?.id && r === 'super_admin';
                            return (
                              <button
                                key={r}
                                type="button"
                                className="badge badge-gold"
                                disabled={isSelfSuperAdmin}
                                title={isSelfSuperAdmin ? 'Cannot remove your own Super Admin role' : 'Click to remove role'}
                                onClick={async () => {
                                  if (isSelfSuperAdmin) return;
                                  try {
                                    await removeUserRole(u.id, r, user?.id);
                                    toast.info(`Removed ${r}`);
                                    getUserRolesList().then(setUsers);
                                  } catch (err) {
                                    toast.error(err.message || 'Could not remove role.');
                                  }
                                }}
                                style={{ cursor: isSelfSuperAdmin ? 'not-allowed' : 'pointer', border: 0, opacity: isSelfSuperAdmin ? 0.7 : 1 }}
                              >
                                {r}{isSelfSuperAdmin ? '' : ' ×'}
                              </button>
                            );
                          })}
                        </div>
                      </td>
                      <td>
                        <select
                          className="form-control"
                          defaultValue=""
                          onChange={async (e) => {
                            const roleVal = e.target.value;
                            if (!roleVal) return;
                            try {
                              await assignUserRole(u.id, roleVal);
                              toast.success('Role assigned.');
                              getUserRolesList().then(setUsers);
                            } catch (err) {
                              toast.error(err.message || 'Could not assign role.');
                            } finally {
                              e.target.value = '';
                            }
                          }}
                        >
                          <option value="">+ Assign role...</option>
                          <option value="super_admin">Super Admin</option>
                          <option value="tournament_admin">Tournament Admin</option>
                          <option value="scorer">Scorer</option>
                          <option value="player">Player</option>
                        </select>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.88rem' }}>
              User accounts appear here once connected to Supabase Authentication.
            </p>
          )}
        </div>
      )}
    </div>
  );
}
