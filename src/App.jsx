import React, { Suspense, lazy, useEffect, useState } from 'react';
import { BrowserRouter, Routes, Route, useLocation } from 'react-router-dom';
import { AuthProvider, useAuth } from './auth/AuthContext';
import { ProtectedRoute } from './auth/ProtectedRoute';
import { ToastProvider } from './components/common/ToastContext';
import { MainLayout } from './components/layout/MainLayout';
import { AppSplashLoader } from './components/common/LoadingAnimation';
import { PageSkeleton } from './components/common/LoadingSkeleton';
import { DEFAULT_SETTINGS, getTournamentSettings } from './services/settingsService';

const loadAdminConsole = () => import('./pages/admin/adminRoutes');
const AdminConsoleRoutes = lazy(loadAdminConsole);

import { HomePage } from './pages/HomePage';
import { AboutPage } from './pages/AboutPage';
import { TeamsPage } from './pages/TeamsPage';
import { TeamDetailPage } from './pages/TeamDetailPage';
import { RegisterPage } from './pages/RegisterPage';
import { RegistrationStatusPage } from './pages/RegistrationStatusPage';
import { PlayersPage } from './pages/PlayersPage';
import { PlayerDetailPage } from './pages/PlayerDetailPage';
import { AuctionPage } from './pages/AuctionPage';
import { MatchesPage } from './pages/MatchesPage';
import { FixturesPage } from './pages/FixturesPage';
import { PointsTablePage } from './pages/PointsTablePage';
import { ScorecardPage } from './pages/ScorecardPage';
import { NewsPage } from './pages/NewsPage';
import { NewsDetailPage } from './pages/NewsDetailPage';
import { GalleryPage } from './pages/GalleryPage';
import { SponsorsPage } from './pages/SponsorsPage';
import { ContactPage } from './pages/ContactPage';
import { LoginPage } from './pages/LoginPage';
import { PrivacyPage } from './pages/PrivacyPage';
import { TermsPage } from './pages/TermsPage';
import { NotFoundPage } from './pages/NotFoundPage';

// AdminConsoleRoutes is lazy-loaded for public visitors and prefetched for signed-in staff/admins

function AdminPrefetch() {
  const { isScorerOrAdmin } = useAuth();
  useEffect(() => {
    if (isScorerOrAdmin) {
      loadAdminConsole().catch(() => {});
    }
  }, [isScorerOrAdmin]);
  return null;
}

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => {
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
  }, [pathname]);
  return null;
}

const CRAWLER_USER_AGENT_REGEX = /Googlebot|Google-InspectionTool|Bingbot|Slurp|DuckDuckBot|Baiduspider|YandexBot|facebookexternalhit|Twitterbot|LinkedInBot|WhatsApp/i;

function shouldShowInitialSplash() {
  if (typeof navigator === 'undefined') return false;
  if (CRAWLER_USER_AGENT_REGEX.test(navigator.userAgent || '')) return false;
  try {
    return window.sessionStorage.getItem('tpl_splash_seen') !== '1';
  } catch {
    return true;
  }
}

export default function App() {
  const [settings, setSettings] = useState(DEFAULT_SETTINGS);
  const [showSplash, setShowSplash] = useState(shouldShowInitialSplash);

  const handleSplashFinish = () => {
    try {
      window.sessionStorage.setItem('tpl_splash_seen', '1');
    } catch {
      // ignore storage errors
    }
    setShowSplash(false);
  };

  useEffect(() => {
    getTournamentSettings()
      .then((s) => { if (s) setSettings(s); })
      .catch(() => {});
  }, []);

  return (
    <BrowserRouter>
      {showSplash && <AppSplashLoader onFinish={handleSplashFinish} />}
      <ScrollToTop />
      <ToastProvider>
        <AuthProvider>
          <AdminPrefetch />
          <Routes>
            <Route element={<MainLayout settings={settings} />}>
              <Route path="/" element={<HomePage settings={settings} />} />
              <Route path="/about" element={<AboutPage settings={settings} />} />
              <Route path="/teams" element={<TeamsPage />} />
              <Route path="/teams/:slug" element={<TeamDetailPage settings={settings} />} />
              <Route path="/register" element={<RegisterPage settings={settings} />} />
              <Route path="/register/status" element={<RegistrationStatusPage />} />
              <Route path="/track-application" element={<RegistrationStatusPage />} />
              <Route path="/players" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><PlayersPage /></ProtectedRoute>} />
              <Route path="/players/:id" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><PlayerDetailPage /></ProtectedRoute>} />
              <Route path="/auction" element={<AuctionPage />} />
              <Route path="/matches" element={<MatchesPage settings={settings} />} />
              <Route path="/matches/:id/scorecard" element={<ScorecardPage />} />
              <Route path="/fixtures" element={<FixturesPage settings={settings} />} />
              <Route path="/points-table" element={<PointsTablePage settings={settings} />} />
              <Route path="/news" element={<NewsPage />} />
              <Route path="/news/:slug" element={<NewsDetailPage />} />
              <Route path="/gallery" element={<GalleryPage />} />
              <Route path="/sponsors" element={<SponsorsPage />} />
              <Route path="/contact" element={<ContactPage settings={settings} />} />
              <Route path="/login" element={<LoginPage />} />
              <Route path="/privacy" element={<PrivacyPage />} />
              <Route path="/terms" element={<TermsPage />} />
              <Route path="*" element={<NotFoundPage />} />
            </Route>

            {/* Protected Admin & Scorer Console (prefetched for staff/admins, excluded from public initial bundle) */}
            <Route
              path="/admin/*"
              element={
                <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin', 'scorer']}>
                  <Suspense fallback={<div className="container page-section"><PageSkeleton /></div>}>
                    <AdminConsoleRoutes settings={settings} onSettingsUpdated={setSettings} />
                  </Suspense>
                </ProtectedRoute>
              }
            />
          </Routes>
        </AuthProvider>
      </ToastProvider>
    </BrowserRouter>
  );
}
