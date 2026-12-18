import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { CheckCircle2, Upload, Plus, Trash2, ShieldAlert, Copy } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { useToast } from '../components/common/ToastContext';
import { validateRegistrationForm, validateFile, calculateAge } from '../utils/validators';
import { submitPlayerRegistration } from '../services/playerService';
import { OfficialAnnouncementLetter } from '../components/common/OfficialAnnouncementLetter';

const BOWLING_STYLES = [
  'Right-arm fast',
  'Right-arm medium',
  'Right-arm spin',
  'Left-arm fast',
  'Left-arm medium',
  'Left-arm spin',
  'Not applicable',
];

const emptyTournamentEntry = () => ({
  level: 'District',
  tournament_name: '',
  district_or_state: '',
  year: '',
  team_or_club: '',
  achievements: '',
});

export function RegisterPage({ settings }) {
  usePageMeta('Register as a Player', 'Official Tirupati Premier League (TPL) Player Registration Portal.');
  const toast = useToast();
  const registrationOpen = settings?.registration_open !== false;

  const [form, setForm] = useState({
    full_name: '',
    dob: '',
    gender: 'Male',
    mobile: '',
    email: '',
    city: '',
    district: 'Tirupati',
    state: 'Andhra Pradesh',
    playing_role: 'Batsman',
    batting_style: 'Right hand',
    bowling_style: 'Not applicable',
    years_experience: '2',
    previous_club: '',
    preferred_position: '',
    district_level: false,
    state_level: false,
    other_tournament: false,
    tournament_history: [],
    declaration_accepted: false,
    guardian_consent: false,
  });

  const [files, setFiles] = useState({
    profilePhoto: null,
    certificate: null,
    tournamentPhoto: null,
    supportingDoc: null,
  });
  const [photoPreview, setPhotoPreview] = useState('');
  const [errors, setErrors] = useState({});
  const [submitting, setSubmitting] = useState(false);
  const [receipt, setReceipt] = useState(null);

  const age = calculateAge(form.dob);
  const isMinor = age !== null && age < 18;
  const anyParticipationYes = form.district_level || form.state_level || form.other_tournament;

  const updateField = (key, value) => {
    setForm((prev) => {
      const next = { ...prev, [key]: value };
      if ((key === 'district_level' || key === 'state_level' || key === 'other_tournament') && value && next.tournament_history.length === 0) {
        next.tournament_history = [emptyTournamentEntry()];
      }
      return next;
    });
    if (errors[key]) setErrors((prev) => ({ ...prev, [key]: undefined }));
  };

  const handleFileChange = (key, file, { allowPdf = false } = {}) => {
    if (!file) {
      setFiles((prev) => ({ ...prev, [key]: null }));
      if (key === 'profilePhoto') setPhotoPreview('');
      return;
    }
    const check = validateFile(file, { allowPdf });
    if (!check.valid) {
      toast.error(check.error);
      return;
    }
    setFiles((prev) => ({ ...prev, [key]: file }));
    if (key === 'profilePhoto') {
      const reader = new FileReader();
      reader.onload = () => setPhotoPreview(String(reader.result || ''));
      reader.readAsDataURL(file);
    }
  };

  const updateHistoryRow = (idx, field, value) => {
    setForm((prev) => {
      const copy = [...prev.tournament_history];
      copy[idx] = { ...copy[idx], [field]: value };
      return { ...prev, tournament_history: copy };
    });
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const validation = validateRegistrationForm(form);
    if (!validation.valid) {
      setErrors(validation.errors);
      toast.error('Please fix the highlighted fields before submitting.');
      return;
    }

    setSubmitting(true);
    try {
      const payload = {
        ...form,
        tournament_history: anyParticipationYes ? form.tournament_history : [],
      };
      const result = await submitPlayerRegistration(payload, files);
      setReceipt(result);
      toast.success('Registration submitted successfully!');
      if (result.docWarnings?.length > 0) {
        toast.info(`Registration saved, but document upload warning: ${result.docWarnings.join('; ')}`);
      }
      window.scrollTo({ top: 0, behavior: 'auto' });
    } catch (err) {
      toast.error(err.message || 'Could not submit registration. Please verify your details.');
    } finally {
      setSubmitting(false);
    }
  };

  if (!registrationOpen) {
    const primaryOrg = (settings?.about_content?.committee || []).find((m) => m.phone || m.email) || {
      name: 'Karthik Mathaiah',
      phone: settings?.contact_info?.phone || '+91 9100198100',
      email: settings?.contact_info?.email || 'manatirupaticricketplayers@gmail.com',
    };
    const telHref = primaryOrg.phone ? `tel:${String(primaryOrg.phone).replace(/[^+\d]/g, '')}` : null;
    return (
      <div>
        <section className="page-banner">
          <div className="container">
            <Breadcrumbs items={[{ label: 'Player Registration' }]} />
            <h1>REGISTER FOR TIRUPATI PREMIER LEAGUE</h1>
          </div>
        </section>
        <section className="container page-section">
          <div
            className="tpl-card tpl-card-gold"
            style={{
              maxWidth: 620,
              margin: '0 auto',
              textAlign: 'center',
              padding: '2rem 1.35rem',
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              gap: '0.85rem',
            }}
          >
            <div
              style={{
                width: 64,
                height: 64,
                borderRadius: '50%',
                background: '#eff6ff',
                border: '1px solid #bfdbfe',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#1d4ed8',
              }}
            >
              <ShieldAlert size={32} />
            </div>

            <span className="badge badge-gold">Season 2 Update</span>

            <h2 style={{ margin: '0.15rem 0 0', fontSize: 'clamp(1.35rem, 4.2vw, 1.85rem)', lineHeight: 1.2 }}>
              Registration for Season 2 Has Not Opened Yet
            </h2>

            <p style={{ color: 'var(--slate-400)', fontSize: '0.94rem', maxWidth: '46ch', margin: 0, lineHeight: 1.55 }}>
              Player registrations for Season 2 have not opened yet and will open soon. For more information, please contact the tournament organiser.
            </p>

            <div
              style={{
                background: '#f8fbff',
                border: '1px solid #dbe6fb',
                borderRadius: '14px',
                padding: '1rem 1.15rem',
                margin: '0.25rem 0',
                width: '100%',
                maxWidth: 420,
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                gap: '0.4rem',
              }}
            >
              <div style={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: '0.09em', textTransform: 'uppercase', color: '#1d4ed8' }}>
                Organising Committee
              </div>
              <div style={{ fontWeight: 800, fontSize: '1.05rem', color: '#0b2463' }}>{primaryOrg.name || 'Tournament Organiser'}</div>
              {telHref && (
                <a href={telHref} style={{ color: '#1d4ed8', fontWeight: 700, fontSize: '0.95rem' }}>
                  {primaryOrg.phone}
                </a>
              )}
              {primaryOrg.email && (
                <a href={`mailto:${primaryOrg.email}`} style={{ color: '#334155', fontWeight: 600, fontSize: '0.84rem', wordBreak: 'break-word' }}>
                  {primaryOrg.email}
                </a>
              )}
            </div>

            <div style={{ display: 'flex', gap: '0.7rem', justifyContent: 'center', flexWrap: 'wrap', width: '100%', marginTop: '0.25rem' }}>
              <Link to="/contact" className="btn btn-gold" style={{ borderRadius: '999px', minWidth: 210 }}>
                Contact Organiser
              </Link>
              <Link to="/register/status" className="btn btn-outline" style={{ borderRadius: '999px', minWidth: 210 }}>
                Check Application Status
              </Link>
            </div>
          </div>

          <div style={{ marginTop: '2rem' }}>
            <OfficialAnnouncementLetter showActionLinks={false} />
          </div>
        </section>
      </div>
    );
  }

  if (receipt) {
    return (
      <div>
        <section className="page-banner">
          <div className="container">
            <Breadcrumbs items={[{ label: 'Player Registration' }]} />
            <h1>REGISTRATION CONFIRMED</h1>
          </div>
        </section>
        <section className="container page-section">
          <div className="tpl-card tpl-card-gold" style={{ maxWidth: 680, margin: '0 auto', textAlign: 'center', padding: '2.5rem 2rem' }}>
            <CheckCircle2 size={54} color="#10b981" style={{ display: 'block', margin: '0 auto 1rem' }} />
            <h2 style={{ fontSize: '2.1rem', color: 'var(--gold-300)', marginBottom: '0.5rem' }}>
              YOUR TPL JOURNEY STARTS HERE!
            </h2>
            <p style={{ color: 'var(--slate-200)', marginBottom: '1.5rem' }}>
              Your player application has been received and set to <strong>Pending</strong> verification.
              Save both credentials below — you will need both along with your Date of Birth to track your status securely.
            </p>

            <div className="grid grid-2" style={{ textAlign: 'left', marginBottom: '1.5rem' }}>
              <div style={{ background: '#eef4ff', padding: '1rem', borderRadius: 'var(--radius-md)', border: '1px solid #bfdbfe' }}>
                <div style={{ fontSize: '0.75rem', color: 'var(--slate-400)', textTransform: 'uppercase' }}>Registration ID</div>
                <div className="font-display" style={{ fontSize: '1.6rem', fontWeight: 800, color: '#0b2463' }}>
                  {receipt.registration_code}
                </div>
              </div>
              <div style={{ background: '#eef4ff', padding: '1rem', borderRadius: 'var(--radius-md)', border: '1px solid #bfdbfe' }}>
                <div style={{ fontSize: '0.75rem', color: 'var(--slate-400)', textTransform: 'uppercase' }}>Secret Verification Code</div>
                <div className="font-display" style={{ fontSize: '1.6rem', fontWeight: 800, color: '#1d4ed8' }}>
                  {receipt.verification_code}
                </div>
              </div>
            </div>

            <div style={{ display: 'flex', justifyContent: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-outline"
                onClick={() => {
                  navigator.clipboard?.writeText(`Registration ID: ${receipt.registration_code} | Verification Code: ${receipt.verification_code}`);
                  toast.success('Credentials copied to clipboard.');
                }}
              >
                <Copy size={15} /> Copy Credentials
              </button>
              <Link to="/register/status" className="btn btn-gold">
                Track Application Status
              </Link>
            </div>
          </div>
        </section>
      </div>
    );
  }

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Player Registration' }]} />
          <h1>REGISTER FOR TIRUPATI PREMIER LEAGUE</h1>
          <p style={{ color: 'var(--slate-300)', maxWidth: '68ch', margin: 0 }}>
            Official TPL Player Recruitment Portal. Complete all sections accurately and upload supporting certificates for selector verification.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <form onSubmit={handleSubmit} noValidate style={{ display: 'flex', flexDirection: 'column', gap: '1.75rem', maxWidth: 960, margin: '0 auto' }}>
          {/* 1. Personal Information */}
          <div className="tpl-card">
            <h2 style={{ color: 'var(--gold-300)', marginBottom: '1rem' }}>1. Personal Information</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Full Name <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.full_name} onChange={(e) => updateField('full_name', e.target.value)} placeholder="As per official ID" />
                {errors.full_name && <span className="form-error">{errors.full_name}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Date of Birth <span className="req">*</span></label>
                <input type="date" className="form-control" value={form.dob} onChange={(e) => updateField('dob', e.target.value)} />
                {age !== null && <span style={{ fontSize: '0.75rem', color: 'var(--slate-400)' }}>Calculated Age: {age} years {isMinor ? '(Minor — Guardian Consent Required)' : ''}</span>}
                {errors.dob && <span className="form-error">{errors.dob}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Gender <span className="req">*</span></label>
                <select className="form-control" value={form.gender} onChange={(e) => updateField('gender', e.target.value)}>
                  <option value="Male">Male</option>
                  <option value="Female">Female</option>
                  <option value="Other">Other</option>
                </select>
                {errors.gender && <span className="form-error">{errors.gender}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Mobile Number <span className="req">*</span></label>
                <input type="tel" className="form-control" value={form.mobile} onChange={(e) => updateField('mobile', e.target.value)} placeholder="10-digit mobile number" />
                {errors.mobile && <span className="form-error">{errors.mobile}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Email Address <span className="req">*</span></label>
                <input type="email" className="form-control" value={form.email} onChange={(e) => updateField('email', e.target.value)} placeholder="player@example.com" />
                {errors.email && <span className="form-error">{errors.email}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">City / Town <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.city} onChange={(e) => updateField('city', e.target.value)} placeholder="e.g., Tirupati" />
                {errors.city && <span className="form-error">{errors.city}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">District <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.district} onChange={(e) => updateField('district', e.target.value)} placeholder="e.g., Tirupati" />
                {errors.district && <span className="form-error">{errors.district}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">State <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.state} onChange={(e) => updateField('state', e.target.value)} />
                {errors.state && <span className="form-error">{errors.state}</span>}
              </div>
            </div>
          </div>

          {/* 2. Cricket Information */}
          <div className="tpl-card">
            <h2 style={{ color: 'var(--gold-300)', marginBottom: '1rem' }}>2. Cricket Information</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Playing Role <span className="req">*</span></label>
                <select className="form-control" value={form.playing_role} onChange={(e) => updateField('playing_role', e.target.value)}>
                  <option value="Batsman">Batsman</option>
                  <option value="Bowler">Bowler</option>
                  <option value="All-rounder">All-rounder</option>
                  <option value="Wicketkeeper">Wicketkeeper</option>
                </select>
              </div>

              <div className="form-group">
                <label className="form-label">Batting Style <span className="req">*</span></label>
                <select className="form-control" value={form.batting_style} onChange={(e) => updateField('batting_style', e.target.value)}>
                  <option value="Right hand">Right hand</option>
                  <option value="Left hand">Left hand</option>
                </select>
              </div>

              <div className="form-group">
                <label className="form-label">Bowling Style <span className="req">*</span></label>
                <select className="form-control" value={form.bowling_style} onChange={(e) => updateField('bowling_style', e.target.value)}>
                  {BOWLING_STYLES.map((s) => <option key={s} value={s}>{s}</option>)}
                </select>
              </div>

              <div className="form-group">
                <label className="form-label">Years of Competitive Experience <span className="req">*</span></label>
                <input type="number" step="0.5" min="0" max="50" className="form-control" value={form.years_experience} onChange={(e) => updateField('years_experience', e.target.value)} />
                {errors.years_experience && <span className="form-error">{errors.years_experience}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Previous Club or Team</label>
                <input type="text" className="form-control" value={form.previous_club} onChange={(e) => updateField('previous_club', e.target.value)} placeholder="Club / Academy / District team" />
              </div>

              <div className="form-group">
                <label className="form-label">Preferred Playing Position</label>
                <input type="text" className="form-control" value={form.preferred_position} onChange={(e) => updateField('preferred_position', e.target.value)} placeholder="e.g., Opener, No. 3, Finisher, Death Bowler" />
              </div>
            </div>
          </div>

          {/* 3. District & State Participation */}
          <div className="tpl-card">
            <h2 style={{ color: 'var(--gold-300)', marginBottom: '1rem' }}>3. District & State-Level Participation</h2>
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', marginBottom: '1rem' }}>
              <label style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', cursor: 'pointer' }}>
                <input type="checkbox" checked={form.district_level} onChange={(e) => updateField('district_level', e.target.checked)} />
                <span>Have you participated in district-level cricket?</span>
              </label>
              <label style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', cursor: 'pointer' }}>
                <input type="checkbox" checked={form.state_level} onChange={(e) => updateField('state_level', e.target.checked)} />
                <span>Have you participated in state-level cricket?</span>
              </label>
              <label style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', cursor: 'pointer' }}>
                <input type="checkbox" checked={form.other_tournament} onChange={(e) => updateField('other_tournament', e.target.checked)} />
                <span>Have you participated in any other recognized cricket tournament?</span>
              </label>
            </div>

            {anyParticipationYes && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem', borderTop: '1px solid var(--border-subtle)', paddingTop: '1rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <h4 style={{ margin: 0 }}>Recognized Tournament Records</h4>
                  <button
                    type="button"
                    className="btn btn-outline btn-sm"
                    onClick={() => updateField('tournament_history', [...form.tournament_history, emptyTournamentEntry()])}
                  >
                    <Plus size={14} /> Add Tournament
                  </button>
                </div>

                {form.tournament_history.map((row, idx) => (
                  <div key={idx} style={{ background: '#f8fafc', padding: '1rem', borderRadius: 'var(--radius-md)', border: '1px solid var(--border-subtle)' }}>
                    <div className="form-grid">
                      <div className="form-group">
                        <label className="form-label">Tournament Name</label>
                        <input type="text" className="form-control" value={row.tournament_name} onChange={(e) => updateHistoryRow(idx, 'tournament_name', e.target.value)} />
                      </div>
                      <div className="form-group">
                        <label className="form-label">District or State</label>
                        <input type="text" className="form-control" value={row.district_or_state} onChange={(e) => updateHistoryRow(idx, 'district_or_state', e.target.value)} />
                      </div>
                      <div className="form-group">
                        <label className="form-label">Year of Participation</label>
                        <input type="text" className="form-control" value={row.year} onChange={(e) => updateHistoryRow(idx, 'year', e.target.value)} placeholder="e.g., 2025" />
                      </div>
                      <div className="form-group">
                        <label className="form-label">Team or Club</label>
                        <input type="text" className="form-control" value={row.team_or_club} onChange={(e) => updateHistoryRow(idx, 'team_or_club', e.target.value)} />
                      </div>
                      <div className="form-group full">
                        <label className="form-label">Achievements / Highlights</label>
                        <input type="text" className="form-control" value={row.achievements} onChange={(e) => updateHistoryRow(idx, 'achievements', e.target.value)} />
                      </div>
                    </div>
                    {form.tournament_history.length > 1 && (
                      <button
                        type="button"
                        className="btn btn-danger btn-sm"
                        style={{ marginTop: '0.6rem' }}
                        onClick={() => updateField('tournament_history', form.tournament_history.filter((_, i) => i !== idx))}
                      >
                        <Trash2 size={14} /> Remove
                      </button>
                    )}
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* 4. Image & Document Uploads */}
          <div className="tpl-card">
            <h2 style={{ color: 'var(--gold-300)', marginBottom: '1rem' }}>4. Photographs & Supporting Documents</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Player Profile Photograph (JPG, PNG — Max 5 MB)</label>
                <input type="file" accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp" className="form-control" onChange={(e) => handleFileChange('profilePhoto', e.target.files?.[0], { allowPdf: false })} />
                {photoPreview && (
                  <img src={photoPreview} alt="Player preview" style={{ width: 96, height: 96, objectFit: 'cover', borderRadius: 'var(--radius-md)', marginTop: '0.5rem', border: '2px solid var(--gold-400)' }} />
                )}
              </div>

              <div className="form-group">
                <label className="form-label">Cricket Certificate (JPG, PNG, PDF — Max 10 MB)</label>
                <input type="file" accept=".jpg,.jpeg,.png,.pdf,image/jpeg,image/png,application/pdf" className="form-control" onChange={(e) => handleFileChange('certificate', e.target.files?.[0], { allowPdf: true })} />
                {files.certificate && <span style={{ fontSize: '0.78rem', color: '#6ee7b7' }}>Selected: {files.certificate.name}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Supporting Tournament Photographs (JPG, PNG)</label>
                <input type="file" accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp" className="form-control" onChange={(e) => handleFileChange('tournamentPhoto', e.target.files?.[0], { allowPdf: false })} />
                {files.tournamentPhoto && <span style={{ fontSize: '0.78rem', color: '#6ee7b7' }}>Selected: {files.tournamentPhoto.name}</span>}
              </div>

              <div className="form-group">
                <label className="form-label">Optional Supporting Document (JPG, PNG, PDF)</label>
                <input type="file" accept=".jpg,.jpeg,.png,.pdf,image/jpeg,image/png,application/pdf" className="form-control" onChange={(e) => handleFileChange('supportingDoc', e.target.files?.[0], { allowPdf: true })} />
                {files.supportingDoc && <span style={{ fontSize: '0.78rem', color: '#6ee7b7' }}>Selected: {files.supportingDoc.name}</span>}
              </div>
            </div>
          </div>

          {/* 5. Declaration */}
          <div className="tpl-card tpl-card-gold">
            <h2 style={{ color: 'var(--gold-300)', marginBottom: '0.85rem' }}>5. Declaration & Consent</h2>
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
              <label style={{ display: 'flex', alignItems: 'flex-start', gap: '0.6rem', cursor: 'pointer' }}>
                <input type="checkbox" checked={form.declaration_accepted} onChange={(e) => updateField('declaration_accepted', e.target.checked)} style={{ marginTop: 4 }} />
                <span>
                  I confirm that all personal, cricket, and tournament details submitted above are true and accurate, and I agree to the{' '}
                  <Link to="/terms" style={{ color: 'var(--gold-300)', textDecoration: 'underline' }}>TPL Registration Terms & Conditions</Link> and{' '}
                  <Link to="/privacy" style={{ color: 'var(--gold-300)', textDecoration: 'underline' }}>Privacy Policy</Link>.
                </span>
              </label>
              {errors.declaration_accepted && <span className="form-error">{errors.declaration_accepted}</span>}

              {isMinor && (
                <div>
                  <label style={{ display: 'flex', alignItems: 'flex-start', gap: '0.6rem', cursor: 'pointer', color: 'var(--gold-200)' }}>
                    <input type="checkbox" checked={form.guardian_consent} onChange={(e) => updateField('guardian_consent', e.target.checked)} style={{ marginTop: 4 }} />
                    <span>
                      <strong>Parent / Legal Guardian Consent (Mandatory under 18):</strong> I confirm that my parent or legal guardian has reviewed and consented to my participation in the Tirupati Premier League.
                    </span>
                  </label>
                  {errors.guardian_consent && <span className="form-error">{errors.guardian_consent}</span>}
                </div>
              )}
            </div>

            <div style={{ marginTop: '1.5rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
              <Link to="/register/status" style={{ fontSize: '0.86rem', color: 'var(--gold-300)' }}>
                Already registered? Check Application Status →
              </Link>
              <button type="submit" className="btn btn-gold" disabled={submitting}>
                <Upload size={16} /> {submitting ? 'Submitting Application...' : 'Submit TPL Player Registration'}
              </button>
            </div>
          </div>
        </form>
      </section>
    </div>
  );
}
