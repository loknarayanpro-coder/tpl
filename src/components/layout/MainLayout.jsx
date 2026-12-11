import React from 'react';
import { Outlet, Link } from 'react-router-dom';
import { Wrench } from 'lucide-react';
import { Navbar } from './Navbar';
import { Footer } from './Footer';
import { MobileBottomNav } from './MobileBottomNav';
import { DemoBanner } from '../common/DemoBanner';
import { useAuth } from '../../auth/AuthContext';

export function MainLayout({ settings }) {
  const { isAdmin } = useAuth();
  const inMaintenance = Boolean(settings?.maintenance_mode) && !isAdmin;

  return (
    <div className="app-shell" style={{ display: 'flex', flexDirection: 'column', minHeight: '100vh' }}>
      <a href="#main-content" className="skip-link">Skip to main content</a>
      <DemoBanner />
      <Navbar settings={settings} />

      <main id="main-content" style={{ flex: 1 }}>
        {inMaintenance ? (
          <div className="container page-section">
            <div className="tpl-card tpl-card-gold" style={{ maxWidth: 620, margin: '3rem auto', textAlign: 'center', padding: '3rem 2rem' }}>
              <Wrench size={42} color="var(--gold-400)" style={{ margin: '0 auto 1rem' }} />
              <h1>Scheduled Maintenance</h1>
              <p style={{ color: 'var(--slate-300)' }}>
                {settings?.maintenance_message || 'The Tirupati Premier League portal is undergoing scheduled maintenance. Please check back shortly.'}
              </p>
              <Link to="/login" className="btn btn-outline btn-sm" style={{ marginTop: '1rem' }}>
                Administrator Login
              </Link>
            </div>
          </div>
        ) : (
          <Outlet />
        )}
      </main>

      <Footer settings={settings} />
      <MobileBottomNav />
    </div>
  );
}
