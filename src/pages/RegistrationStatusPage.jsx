import React, { useState } from 'react';
import { Search, ShieldCheck } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { StatusBadge } from '../components/common/StatusBadge';
import { useToast } from '../components/common/ToastContext';
import { trackApplication } from '../services/playerService';
import { formatDate } from '../utils/formatters';

export function RegistrationStatusPage() {
  usePageMeta('Track Application Status', 'Securely track your Tirupati Premier League player registration status.', { noIndex: true });
  const toast = useToast();
  const [registrationCode, setRegistrationCode] = useState('');
  const [verificationCode, setVerificationCode] = useState('');
  const [dob, setDob] = useState('');
  const [loading, setLoading] = useState(false);
  const [result, setResult] = useState(null);
  const [searched, setSearched] = useState(false);

  const handleTrack = async (e) => {
    e.preventDefault();
    if (!registrationCode.trim() || !verificationCode.trim() || !dob) {
      toast.error('Please enter Registration ID, Secret Verification Code, and Date of Birth.');
      return;
    }
    setLoading(true);
    setSearched(true);
    try {
      const res = await trackApplication({ registrationCode, verificationCode, dob });
      setResult(res);
      if (!res?.found) {
        toast.error('No matching application found. Verify all three credentials.');
      }
    } catch (err) {
      toast.error(err.message || 'Could not verify application.');
      setResult(null);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Register', to: '/register' }, { label: 'Application Status' }]} />
          <h1>Player Application Tracking</h1>
          <p style={{ color: 'var(--slate-300)', maxWidth: '64ch', margin: 0 }}>
            Verify your TPL registration status using your Registration ID, Secret Verification Code, and Date of Birth.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <div style={{ maxWidth: 640, margin: '0 auto', display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form onSubmit={handleTrack} className="tpl-card tpl-card-gold">
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', color: 'var(--gold-300)', marginBottom: '1rem', fontWeight: 700 }}>
              <ShieldCheck size={18} /> Secure Applicant Verification
            </div>

            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Registration ID</label>
                <input
                  type="text"
                  className="form-control"
                  value={registrationCode}
                  onChange={(e) => setRegistrationCode(e.target.value)}
                  placeholder="e.g., TPL-2026-1001-ABC"
                />
              </div>

              <div className="form-group">
                <label className="form-label">Verification Code</label>
                <input
                  type="text"
                  className="form-control"
                  value={verificationCode}
                  onChange={(e) => setVerificationCode(e.target.value)}
                  placeholder="16-character verification code"
                />
              </div>

              <div className="form-group full">
                <label className="form-label">Date of Birth</label>
                <input
                  type="date"
                  className="form-control"
                  value={dob}
                  onChange={(e) => setDob(e.target.value)}
                />
              </div>
            </div>

            <button type="submit" className="btn btn-gold" style={{ marginTop: '1.1rem', width: '100%' }} disabled={loading}>
              <Search size={16} /> {loading ? 'Verifying...' : 'Check Application Status'}
            </button>
          </form>

          {searched && result?.found && (
            <div className="tpl-card animate-in">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem', marginBottom: '1rem' }}>
                <div>
                  <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>Registration ID: {result.registration_code}</div>
                  <h2 style={{ margin: '0.2rem 0 0' }}>{result.full_name}</h2>
                </div>
                <StatusBadge status={result.application_status} />
              </div>

              <div className="grid grid-2" style={{ fontSize: '0.9rem' }}>
                <div>
                  <span style={{ color: 'var(--slate-400)' }}>Playing Role:</span> <strong>{result.playing_role}</strong>
                </div>
                <div>
                  <span style={{ color: 'var(--slate-400)' }}>District:</span> <strong>{result.district}</strong>
                </div>
                <div>
                  <span style={{ color: 'var(--slate-400)' }}>Submission Date:</span> <strong>{formatDate(result.submitted_at)}</strong>
                </div>
                <div>
                  <span style={{ color: 'var(--slate-400)' }}>Player ID:</span> <strong>{result.player_code || 'Assigned on approval'}</strong>
                </div>
              </div>

              {result.admin_remarks && (
                <div style={{ marginTop: '1rem', padding: '0.85rem', background: '#eef4ff', borderRadius: 'var(--radius-sm)', borderLeft: '3px solid var(--gold-400)' }}>
                  <div style={{ fontSize: '0.76rem', color: 'var(--gold-300)', fontWeight: 700, textTransform: 'uppercase' }}>Administrative Remarks</div>
                  <p style={{ margin: '0.25rem 0 0', color: 'var(--slate-200)', fontSize: '0.9rem' }}>{result.admin_remarks}</p>
                </div>
              )}
            </div>
          )}

          {searched && !loading && !result?.found && (
            <div className="tpl-card" style={{ textAlign: 'center', color: 'var(--slate-300)' }}>
              No matching application record found. Please double-check your Registration ID, Verification Code, and Date of Birth.
            </div>
          )}
        </div>
      </section>
    </div>
  );
}
