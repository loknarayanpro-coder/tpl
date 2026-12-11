import React from 'react';
import { isSupabaseConfigured } from '../../db/supabaseClient';
import { isDemoModeActive, setDemoModeActive, resetDemoDb } from '../../db/demoStore';
import { useAuth } from '../../auth/AuthContext';

export function DemoBanner() {
  const demoActive = !isSupabaseConfigured && isDemoModeActive();
  const { demoRole, switchDemoRole } = useAuth();

  if (isSupabaseConfigured) return null;

  const toggleDemo = (next) => {
    setDemoModeActive(next);
    window.location.reload();
  };

  return (
    <div className="demo-banner no-print">
      <div className="container" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '0.5rem' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <span className="badge badge-gold" style={{ fontSize: '0.66rem', padding: '0.14rem 0.5rem' }}>
            {demoActive ? 'Demo Preview' : 'Setup Mode'}
          </span>
          <span style={{ color: 'var(--slate-300)', fontSize: '0.76rem' }}>
            {demoActive
              ? 'Sample preview data (not official TPL records).'
              : 'Connect Supabase .env or enable Demo Preview.'}
          </span>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', flexWrap: 'wrap' }}>
          {demoActive && (
            <>
              <select
                aria-label="Preview Role"
                value={demoRole}
                onChange={(e) => switchDemoRole(e.target.value)}
                style={{
                  background: '#081436',
                  color: '#e2e8f0',
                  border: '1px solid rgba(255,255,255,0.16)',
                  borderRadius: 6,
                  padding: '0.2rem 0.45rem',
                  fontSize: '0.74rem',
                }}
              >
                <option value="visitor">Role: Visitor</option>
                <option value="player">Role: Player</option>
                <option value="scorer">Role: Scorer</option>
                <option value="tournament_admin">Role: Admin</option>
                <option value="super_admin">Role: Super Admin</option>
              </select>
              <button
                type="button"
                onClick={() => { resetDemoDb(); window.location.reload(); }}
                style={{ background: 'none', border: '1px solid rgba(255,255,255,0.16)', color: 'var(--slate-200)', borderRadius: 6, padding: '0.2rem 0.5rem', fontSize: '0.74rem', cursor: 'pointer' }}
              >
                Reset Data
              </button>
            </>
          )}
          <button
            type="button"
            onClick={() => toggleDemo(!demoActive)}
            style={{ background: 'rgba(245,158,11,0.18)', border: '1px solid rgba(245,158,11,0.45)', color: 'var(--gold-300)', borderRadius: 6, padding: '0.2rem 0.55rem', fontSize: '0.74rem', fontWeight: 600, cursor: 'pointer' }}
          >
            {demoActive ? 'Exit Demo' : 'Enable Demo'}
          </button>
        </div>
      </div>
    </div>
  );
}
