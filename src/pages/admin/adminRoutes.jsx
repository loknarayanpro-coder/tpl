import React from 'react';
import { Routes, Route } from 'react-router-dom';
import { ProtectedRoute } from '../../auth/ProtectedRoute';
import { AdminLayout } from './AdminLayout';
import { AdminOverview } from './AdminOverview';
import { AdminRegistrations } from './AdminRegistrations';
import { AdminTeams } from './AdminTeams';
import { AdminPlayers } from './AdminPlayers';
import { AdminAuction } from './AdminAuction';
import { AdminMatches } from './AdminMatches';
import { AdminScorecard } from './AdminScorecard';
import { AdminPointsTable } from './AdminPointsTable';
import { AdminContent } from './AdminContent';
import { AdminMessages } from './AdminMessages';
import { AdminSettings } from './AdminSettings';

/**
 * All Admin sub-pages bundled into one chunk so switching tabs inside /admin
 * renders immediately with zero per-tab network chunk fetches or Suspense flashes.
 */
export function AdminConsoleRoutes({ settings, onSettingsUpdated }) {
  return (
    <Routes>
      <Route element={<AdminLayout />}>
        <Route index element={<AdminOverview />} />
        <Route
          path="registrations"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminRegistrations />
            </ProtectedRoute>
          }
        />
        <Route
          path="teams"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminTeams />
            </ProtectedRoute>
          }
        />
        <Route
          path="players"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminPlayers />
            </ProtectedRoute>
          }
        />
        <Route
          path="auction"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminAuction />
            </ProtectedRoute>
          }
        />
        <Route
          path="matches"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminMatches />
            </ProtectedRoute>
          }
        />
        <Route path="scorecards" element={<AdminScorecard />} />
        <Route path="points-table" element={<AdminPointsTable settings={settings} />} />
        <Route
          path="content"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminContent settings={settings} onSettingsUpdated={onSettingsUpdated} />
            </ProtectedRoute>
          }
        />
        <Route
          path="messages"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminMessages />
            </ProtectedRoute>
          }
        />
        <Route
          path="settings"
          element={
            <ProtectedRoute allowedRoles={['super_admin', 'tournament_admin']}>
              <AdminSettings settings={settings} onSettingsUpdated={onSettingsUpdated} />
            </ProtectedRoute>
          }
        />
      </Route>
    </Routes>
  );
}

export default AdminConsoleRoutes;
