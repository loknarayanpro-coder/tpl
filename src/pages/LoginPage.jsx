import React, { useState } from 'react';
import { useNavigate, useLocation, Link } from 'react-router-dom';
import { Lock, Eye, EyeOff, ShieldCheck } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { useAuth } from '../auth/AuthContext';
import { useToast } from '../components/common/ToastContext';
import { isSupabaseConfigured } from '../db/supabaseClient';

export function LoginPage() {
  usePageMeta('Admin & Staff Login', 'Authorized sign in for Tirupati Premier League administrators and match scorers.', { noIndex: true });
  const { signIn, sendPasswordReset, updatePassword, passwordRecoveryPending, clearPasswordRecovery, user } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();
  const from = location.state?.from || '/admin';

  const [mode, setMode] = useState('signin'); // signin | reset
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [failedAttempts, setFailedAttempts] = useState(0);
  const [cooldownUntil, setCooldownUntil] = useState(0);

  if (passwordRecoveryPending && isSupabaseConfigured) {
    const handleUpdatePassword = async (e) => {
      e.preventDefault();
      if (password.length < 8) {
        toast.error('New password must be at least 8 characters long.');
        return;
      }
      if (password !== confirmPassword) {
        toast.error('Passwords do not match.');
        return;
      }
      setBusy(true);
      try {
        await updatePassword(password);
        setPassword('');
        setConfirmPassword('');
        toast.success('Password updated successfully.');
        navigate(from, { replace: true });
      } catch (err) {
        toast.error(err.message || 'Could not update password.');
      } finally {
        setBusy(false);
      }
    };

    return (
      <div className="container page-section">
        <div className="tpl-card tpl-card-gold" style={{ maxWidth: 460, margin: '1.25rem auto', padding: 'clamp(1.25rem, 4vw, 2rem)' }}>
          <div style={{ textAlign: 'center', marginBottom: '1.25rem' }}>
            <Lock size={34} color="var(--gold-400)" style={{ margin: '0 auto 0.5rem' }} />
            <h1 style={{ margin: 0, fontSize: 'clamp(1.55rem, 5vw, 1.9rem)' }}>Set New Password</h1>
            <p style={{ color: 'var(--slate-400)', fontSize: '0.86rem', margin: '0.35rem 0 0' }}>
              Enter a strong new password (at least 8 characters) for your TPL account.
            </p>
          </div>
          <form onSubmit={handleUpdatePassword} style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
            <div className="form-group">
              <label className="form-label" htmlFor="recovery-password">New Password</label>
              <div style={{ position: 'relative' }}>
                <input
                  id="recovery-password"
                  type={showPassword ? 'text' : 'password'}
                  autoComplete="new-password"
                  className="form-control"
                  style={{ width: '100%', paddingRight: '2.75rem', fontSize: '16px' }}
                  required
                  minLength={8}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((v) => !v)}
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                  style={{
                    position: 'absolute',
                    right: 6,
                    top: '50%',
                    transform: 'translateY(-50%)',
                    background: 'none',
                    border: 0,
                    padding: '0.45rem',
                    cursor: 'pointer',
                    color: 'var(--slate-400)',
                    display: 'inline-flex',
                    alignItems: 'center',
                  }}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>
            <div className="form-group">
              <label className="form-label" htmlFor="recovery-confirm">Confirm New Password</label>
              <input
                id="recovery-confirm"
                type={showPassword ? 'text' : 'password'}
                autoComplete="new-password"
                className="form-control"
                style={{ fontSize: '16px' }}
                required
                minLength={8}
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
              />
            </div>
            <button type="submit" className="btn btn-gold" disabled={busy} style={{ width: '100%' }}>
              {busy ? 'Updating...' : 'Update Password'}
            </button>
            <button
              type="button"
              onClick={clearPasswordRecovery}
              style={{ background: 'none', border: 0, color: 'var(--slate-300)', cursor: 'pointer', fontWeight: 600, fontSize: '0.84rem' }}
            >
              Cancel & Continue Signed In
            </button>
          </form>
        </div>
      </div>
    );
  }

  if (user && isSupabaseConfigured) {
    return (
      <div className="container page-section">
        <div className="tpl-card" style={{ maxWidth: 460, margin: '1.5rem auto', textAlign: 'center', padding: 'clamp(1.25rem, 4vw, 2rem)' }}>
          <ShieldCheck size={34} color="var(--gold-400)" style={{ margin: '0 auto 0.5rem' }} />
          <h2>Already Signed In</h2>
          <p style={{ color: 'var(--slate-300)', wordBreak: 'break-word' }}>Signed in as <strong>{user.email}</strong>.</p>
          <div style={{ display: 'flex', gap: '0.6rem', justifyContent: 'center', flexWrap: 'wrap' }}>
            <button type="button" className="btn btn-gold" onClick={() => navigate(from, { replace: true })}>
              Open Control Panel
            </button>
            <Link to="/" className="btn btn-outline">Public Home</Link>
          </div>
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
    const now = Date.now();
    if (now < cooldownUntil) {
      const waitSec = Math.ceil((cooldownUntil - now) / 1000);
      toast.error(`Too many attempts. Please wait ${waitSec}s before trying again.`);
      return;
    }
    setBusy(true);
    try {
      if (mode === 'signin') {
        await signIn(email.trim(), password);
        setFailedAttempts(0);
        setCooldownUntil(0);
        toast.success('Signed in successfully.');
        navigate(from, { replace: true });
      } else {
        await sendPasswordReset(email.trim());
        setCooldownUntil(Date.now() + 30000);
        toast.success('If an account exists for that email, a password reset link has been sent.');
        setMode('signin');
      }
    } catch (err) {
      if (mode === 'signin') {
        const nextAttempts = failedAttempts + 1;
        setFailedAttempts(nextAttempts);
        if (nextAttempts >= 5) {
          setCooldownUntil(Date.now() + 30000);
          setFailedAttempts(0);
        }
      }
      toast.error(err.message || 'Authentication failed.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="container page-section">
      <div className="tpl-card tpl-card-gold" style={{ maxWidth: 460, margin: '1.25rem auto', padding: 'clamp(1.25rem, 4vw, 2rem)' }}>
        <div style={{ textAlign: 'center', marginBottom: '1.25rem' }}>
          <Lock size={34} color="var(--gold-400)" style={{ margin: '0 auto 0.5rem' }} />
          <h1 style={{ margin: 0, fontSize: 'clamp(1.55rem, 5vw, 1.9rem)' }}>
            {mode === 'signin' ? 'TPL Admin & Staff Sign In' : 'Reset Admin Password'}
          </h1>
          <p style={{ color: 'var(--slate-400)', fontSize: '0.86rem', margin: '0.35rem 0 0' }}>
            Authorized Administrators & Match Scorers Only
          </p>
        </div>

        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
          <div className="form-group">
            <label className="form-label" htmlFor="login-email">Email Address</label>
            <input
              id="login-email"
              type="email"
              autoComplete="email"
              inputMode="email"
              className="form-control"
              style={{ fontSize: '16px' }}
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </div>

          {mode !== 'reset' && (
            <div className="form-group">
              <label className="form-label" htmlFor="login-password">Password</label>
              <div style={{ position: 'relative' }}>
                <input
                  id="login-password"
                  type={showPassword ? 'text' : 'password'}
                  autoComplete="current-password"
                  className="form-control"
                  style={{ width: '100%', paddingRight: '2.75rem', fontSize: '16px' }}
                  required
                  minLength={6}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((v) => !v)}
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                  style={{
                    position: 'absolute',
                    right: 6,
                    top: '50%',
                    transform: 'translateY(-50%)',
                    background: 'none',
                    border: 0,
                    padding: '0.45rem',
                    cursor: 'pointer',
                    color: 'var(--slate-400)',
                    display: 'inline-flex',
                    alignItems: 'center',
                  }}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>
          )}

          <button type="submit" className="btn btn-gold" disabled={busy} style={{ width: '100%' }}>
            {busy ? 'Please wait...' : mode === 'signin' ? 'Sign In to Control Panel' : 'Send Reset Link'}
          </button>
        </form>

        <div style={{ marginTop: '1.1rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem', fontSize: '0.84rem' }}>
          <Link to="/register" style={{ color: 'var(--gold-300)', fontWeight: 600 }}>
            Player? Go to Season 2 Reg
          </Link>
          <button
            type="button"
            onClick={() => setMode(mode === 'signin' ? 'reset' : 'signin')}
            style={{ background: 'none', border: 0, color: 'var(--slate-300)', cursor: 'pointer', padding: '0.25rem 0', fontWeight: 600 }}
          >
            {mode === 'signin' ? 'Forgot password?' : 'Back to Sign In'}
          </button>
        </div>
      </div>
    </div>
  );
}
