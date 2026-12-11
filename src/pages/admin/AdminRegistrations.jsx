import React, { useEffect, useState, useCallback } from 'react';
import { Download, Eye, Check, X as XIcon } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { StatusBadge } from '../../components/common/StatusBadge';
import { adminGetAllPlayers, adminUpdatePlayer, getPlayerDocumentSignedUrl } from '../../services/playerService';
import { getPublicStorageUrl } from '../../services/storageService';
import { buildCsvContent } from '../../utils/cricketMath';
import { sanitizeExternalUrl } from '../../utils/validators';
import { formatDate } from '../../utils/formatters';

export function AdminRegistrations() {
  usePageMeta('Registration Management', 'Review, verify, approve, reject, and export TPL player applications.');
  const toast = useToast();
  const [players, setPlayers] = useState([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [search, setSearch] = useState('');
  const [selected, setSelected] = useState(null);
  const [remarks, setRemarks] = useState('');
  const [docLinks, setDocLinks] = useState({});

  const load = useCallback(() => {
    adminGetAllPlayers({ status: statusFilter, search })
      .then(setPlayers)
      .catch((e) => toast.error(e.message));
  }, [statusFilter, search, toast]);

  useEffect(() => {
    load();
  }, [load]);

  const openDetail = async (player) => {
    setSelected(player);
    setRemarks(player.admin_remarks || '');
    const map = {};
    for (const d of player.player_documents || []) {
      try {
        map[d.id] = d.bucket_name === 'player-photos'
          ? getPublicStorageUrl(d.bucket_name, d.file_path)
          : await getPlayerDocumentSignedUrl(d);
      } catch {
        map[d.id] = '';
      }
    }
    setDocLinks(map);
  };

  const handleDecision = async (status) => {
    if (!selected) return;
    try {
      const updates = {
        application_status: status,
        admin_remarks: remarks,
        reviewed_at: new Date().toISOString(),
        is_published: status === 'approved',
        player_code: selected.player_code || (status === 'approved' ? `TPL-${new Date().getFullYear()}-${String(Math.floor(1000 + Math.random() * 9000))}` : null),
      };
      await adminUpdatePlayer(selected.id, updates);
      toast.success(`Application marked as ${status}.`);
      setSelected(null);
      load();
    } catch (err) {
      toast.error(err.message || 'Update failed.');
    }
  };

  const handleExportCsv = () => {
    const headers = ['Registration ID', 'Full Name', 'DOB', 'Gender', 'Mobile', 'Email', 'City', 'District', 'State', 'Role', 'Batting', 'Bowling', 'Experience', 'Status', 'Player Code'];
    const rows = players.map((p) => [
      p.registration_code, p.full_name, p.dob, p.gender, p.mobile, p.email, p.city, p.district, p.state,
      p.playing_role, p.batting_style, p.bowling_style, p.years_experience, p.application_status, p.player_code || '',
    ]);
    const csv = buildCsvContent(headers, rows);
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `tpl-registrations-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Recruitment Desk</div>
          <h1 className="section-title">Player Registrations</h1>
        </div>
        <button type="button" className="btn btn-outline btn-sm" onClick={handleExportCsv}>
          <Download size={15} /> Export CSV
        </button>
      </div>

      <div className="filter-bar">
        <input
          type="search"
          className="form-control"
          placeholder="Search name, registration ID, email..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          style={{ flex: '1 1 240px' }}
        />
        <select className="form-control" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
          <option value="">All Statuses</option>
          <option value="pending">Pending</option>
          <option value="shortlisted">Shortlisted</option>
          <option value="approved">Approved</option>
          <option value="rejected">Rejected</option>
        </select>
      </div>

      <div className="data-table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>Reg ID</th>
              <th>Applicant</th>
              <th>Role</th>
              <th>District</th>
              <th>Submitted</th>
              <th>Status</th>
              <th>Action</th>
            </tr>
          </thead>
          <tbody>
            {players.map((p) => (
              <tr key={p.id}>
                <td><code>{p.registration_code}</code></td>
                <td>
                  <strong>{p.full_name}</strong>
                  <div style={{ fontSize: '0.75rem', color: 'var(--slate-400)' }}>{p.email}</div>
                </td>
                <td>{p.playing_role}</td>
                <td>{p.district}</td>
                <td>{formatDate(p.created_at)}</td>
                <td><StatusBadge status={p.application_status} /></td>
                <td>
                  <button type="button" className="btn btn-outline btn-sm" onClick={() => openDetail(p)}>
                    <Eye size={14} /> Review
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {selected && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" onClick={() => setSelected(null)}>
          <div className="modal-panel" onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1rem' }}>
              <div>
                <div style={{ fontSize: '0.78rem', color: 'var(--gold-300)' }}>{selected.registration_code}</div>
                <h2 style={{ margin: 0 }}>{selected.full_name}</h2>
              </div>
              <StatusBadge status={selected.application_status} />
            </div>

            {selected.photo_path && (
              <img
                src={getPublicStorageUrl('player-photos', selected.photo_path)}
                alt={selected.full_name}
                style={{ width: 96, height: 96, objectFit: 'cover', borderRadius: 'var(--radius-md)', marginBottom: '1rem', border: '2px solid var(--gold-400)' }}
              />
            )}

            <div className="grid grid-2" style={{ fontSize: '0.88rem', marginBottom: '1rem' }}>
              <div>DOB: <strong>{selected.dob}</strong></div>
              <div>Gender: <strong>{selected.gender}</strong></div>
              <div>Mobile: <strong>{selected.mobile}</strong></div>
              <div>Email: <strong>{selected.email}</strong></div>
              <div>Location: <strong>{selected.city}, {selected.district}, {selected.state}</strong></div>
              <div>Role: <strong>{selected.playing_role} ({selected.batting_style} / {selected.bowling_style})</strong></div>
              <div>Experience: <strong>{selected.years_experience} yrs</strong></div>
              <div>Previous Club: <strong>{selected.previous_club || '—'}</strong></div>
            </div>

            {(selected.player_documents || []).length > 0 && (
              <div style={{ marginBottom: '1rem' }}>
                <strong style={{ fontSize: '0.84rem', color: 'var(--gold-300)' }}>Uploaded Certificates & Documents:</strong>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem', marginTop: '0.4rem' }}>
                  {selected.player_documents.map((doc) => {
                    const safeHref = sanitizeExternalUrl(docLinks[doc.id]) || '#';
                    return (
                      <a
                        key={doc.id}
                        href={safeHref}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="btn btn-outline btn-sm"
                      >
                        {doc.doc_type}: {doc.file_name}
                      </a>
                    );
                  })}
                </div>
              </div>
            )}

            <div className="form-group" style={{ marginBottom: '1rem' }}>
              <label className="form-label">Administrative Remarks (Visible to applicant on status tracking)</label>
              <textarea rows={3} className="form-control" value={remarks} onChange={(e) => setRemarks(e.target.value)} />
            </div>

            <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap', justifyContent: 'flex-end' }}>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setSelected(null)}>Close</button>
              <button type="button" className="btn btn-danger btn-sm" onClick={() => handleDecision('rejected')}>
                <XIcon size={14} /> Reject
              </button>
              <button type="button" className="btn btn-royal btn-sm" onClick={() => handleDecision('shortlisted')}>
                Shortlist
              </button>
              <button type="button" className="btn btn-gold btn-sm" onClick={() => handleDecision('approved')}>
                <Check size={14} /> Approve & Publish
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
