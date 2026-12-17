import React, { Suspense, lazy, useEffect, useState } from 'react';
import { BrowserRouter, Routes, Route, useLocation } from 'react-router-dom';
import { AuthProvider } from './auth/AuthContext';
import { ProtectedRoute } from './auth/ProtectedRoute';
import { ToastProvider } from './components/common/ToastContext';
import { MainLayout } from './components/layout/MainLayout';
import { PageSkeleton } from './components/common/LoadingSkeleton';
import { AppSplashLoader } from './components/common/LoadingAnimation';
import { DEFAULT_SETTINGS, getTournamentSettings } from './services/settingsService';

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

// Lazy-load Admin Console so public visitors get a lightweight initial bundle
const AdminLayout = lazy(() => import('./pages/admin/AdminLayout').then((m) => ({ default: m.AdminLayout })));
const AdminOverview = lazy(() => import('./pages/admin/AdminOverview').then((m) => ({ default: m.AdminOverview })));
const AdminRegistrations = lazy(() => import('./pages/admin/AdminRegistrations').then((m) => ({ default: m.AdminRegistrations })));
const AdminTeams = lazy(() => import('./pages/admin/AdminTeams').then((m) => ({ default: m.AdminTeams })));
const AdminPlayers = lazy(() => import('./pages/admin/AdminPlayers').then((m) => ({ default: m.AdminPlayers })));
const AdminAuction = lazy(() => import('./pages/admin/AdminAuction').then((m) => ({ default: m.AdminAuction })));
const AdminMatches = lazy(() => import('./pages/admin/AdminMatches').then((m) => ({ default: m.AdminMatches })));
const AdminScorecard = lazy(() => import('./pages/admin/AdminScorecard').then((m) => ({ default: m.AdminScorecard })));
const AdminPointsTable = lazy(() => import('./pages/admin/AdminPointsTable').then((m) => ({ default: m.AdminPointsTable })));
const AdminContent = lazy(() => import('./pages/admin/AdminContent').then((m) => ({ default: m.AdminContent })));
const AdminMessages = lazy(() => import('./pages/admin/AdminMessages').then((m) => ({ default: m.AdminMessages })));
const AdminSettings = lazy(() => import('./pages/admin/AdminSettings').then((m) => ({ default: m.AdminSettings })));

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [pathname]);
  return null;
}

const CRAWLER_USER_AGENT_REGEX = /Googlebot|Google-InspectionTool|Bingbot|Slurp|DuckDuckBot|Baiduspider|YandexBot|facebookexternalhit|Twitterbot|LinkedInBot|WhatsApp/i;

function shouldShowInitialSplash() {
  if (typeof navigator === 'undefined') return false;
  return !CRAWLER_USER_AGENT_REGEX.test(navigator.userAgent || '');
}

export default function App() {
  const [settings, setSettings] = useState(DEFAULT_SETTINGS);
  const [showSplash, setShowSplash] = useState(shouldShowInitialSplash);

  useEffect(() => {
    getTournamentSettings()
      .then((s) => { if (s) setSettings(s); })
      .catch(() => {});
  }, []);

  return (
    <BrowserRouter>
      {showSplash && <AppSplashLoader onFinish={() => setShowSplash(false)} />}
      <ScrollToTop />
      <ToastProvider>
        <AuthProvider>
          <Suspense fallback={<div className="container page-section"><PageSkeleton /></div>}>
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

              {/* Protected Admin & Scorer Console */}
              <Route
                path="/admin"
                element={
                  <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin', 'scorer']}>
                    <AdminLayout />
                  </ProtectedRoute>
                }
              >
                <Route index element={<AdminOverview />} />
                <Route path="registrations" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminRegistrations /></ProtectedRoute>} />
                <Route path="teams" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminTeams /></ProtectedRoute>} />
                <Route path="players" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminPlayers /></ProtectedRoute>} />
                <Route path="auction" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminAuction /></ProtectedRoute>} />
                <Route path="matches" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminMatches /></ProtectedRoute>} />
                <Route path="scorecards" element={<AdminScorecard />} />
                <Route path="points-table" element={<AdminPointsTable settings={settings} />} />
                <Route path="content" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminContent settings={settings} onSettingsUpdated={setSettings} /></ProtectedRoute>} />
                <Route path="messages" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminMessages /></ProtectedRoute>} />
                <Route path="settings" element={<ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}><AdminSettings settings={settings} onSettingsUpdated={setSettings} /></ProtectedRoute>} />
              </Route>
            </Routes>
          </Suspense>
        </AuthProvider>
      </ToastProvider>
    </BrowserRouter>
  );
}
