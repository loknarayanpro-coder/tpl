import React, { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { Lock } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { useAuth } from '../auth/AuthContext';
import { useToast } from '../components/common/ToastContext';
import { isSupabaseConfigured } from '../db/supabaseClient';

export function LoginPage() {
  usePageMeta('Login', 'Sign in to the Tirupati Premier League portal.', { noIndex: true });
  const { signIn, signUp, sendPasswordReset, user } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();
  const from = location.state?.from || '/admin';

  const [mode, setMode] = useState('signin'); // signin | signup | reset
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);

  if (user && isSupabaseConfigured) {
    return (
      <div className="container page-section">
        <div className="tpl-card" style={{ maxWidth: 480, margin: '2rem auto', textAlign: 'center' }}>
          <h2>Already Signed In</h2>
          <p style={{ color: 'var(--slate-300)' }}>Signed in as <strong>{user.email}</strong>.</p>
          <button type="button" className="btn btn-gold" onClick={() => navigate(from, { replace: true })}>
            Continue
          </button>
        </div>
      </div>
    );
  }

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!isSupabaseConfigured) {
      toast.info('Supabase is not configured. Use the Demo Preview Role Switcher in the top banner to test Admin/Scorer dashboards.');
      return;
    }
    setBusy(true);
    try {
      if (mode === 'signin') {
        await signIn(email, password);
        toast.success('Signed in successfully.');
        navigate(from, { replace: true });
      } else if (mode === 'signup') {
        await signUp(email, password, fullName);
        toast.success('Account created! Check your email if verification is enabled.');
        setMode('signin');
      } else {
        await sendPasswordReset(email);
        toast.success('Password reset email sent.');
        setMode('signin');
      }
    } catch (err) {
      toast.error(err.message || 'Authentication failed.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="container page-section">
      <div className="tpl-card tpl-card-gold" style={{ maxWidth: 460, margin: '2rem auto', padding: '2rem' }}>
        <div style={{ textAlign: 'center', marginBottom: '1.25rem' }}>
          <Lock size={34} color="var(--gold-400)" style={{ margin: '0 auto 0.5rem' }} />
          <h1 style={{ margin: 0, fontSize: '1.9rem' }}>
            {mode === 'signin' ? 'TPL Portal Sign In' : mode === 'signup' ? 'Create Player Account' : 'Reset Password'}
          </h1>
          <p style={{ color: 'var(--slate-400)', fontSize: '0.86rem', margin: '0.35rem 0 0' }}>
            Authorized Administrators, Scorers, and Registered Players
          </p>
        </div>

        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
          {mode === 'signup' && (
            <div className="form-group">
              <label className="form-label">Full Name</label>
              <input type="text" className="form-control" required value={fullName} onChange={(e) => setFullName(e.target.value)} />
            </div>
          )}

          <div className="form-group">
            <label className="form-label">Email Address</label>
            <input type="email" className="form-control" required value={email} onChange={(e) => setEmail(e.target.value)} />
          </div>

          {mode !== 'reset' && (
            <div className="form-group">
              <label className="form-label">Password</label>
              <input type="password" className="form-control" required minLength={6} value={password} onChange={(e) => setPassword(e.target.value)} />
            </div>
          )}

          <button type="submit" className="btn btn-gold" disabled={busy}>
            {busy ? 'Please wait...' : mode === 'signin' ? 'Sign In' : mode === 'signup' ? 'Create Account' : 'Send Reset Link'}
          </button>
        </form>

        <div style={{ marginTop: '1.25rem', display: 'flex', justifyContent: 'space-between', fontSize: '0.82rem', color: 'var(--gold-300)' }}>
          <button type="button" onClick={() => setMode(mode === 'signin' ? 'signup' : 'signin')} style={{ background: 'none', border: 0, color: 'inherit', cursor: 'pointer', padding: 0 }}>
            {mode === 'signin' ? 'Need a player account? Sign Up' : 'Back to Sign In'}
          </button>
          {mode === 'signin' && (
            <button type="button" onClick={() => setMode('reset')} style={{ background: 'none', border: 0, color: 'var(--slate-300)', cursor: 'pointer', padding: 0 }}>
              Forgot password?
            </button>
          )}
        </div>
      </div>
    </div>
  );
}
