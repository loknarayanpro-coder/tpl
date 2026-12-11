import React from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from './AuthContext';
import { PageSkeleton } from '../components/common/LoadingSkeleton';

export function ProtectedRoute({ allowedRoles = [], children }) {
  const { user, loading, hasAnyRole } = useAuth();
  const location = useLocation();

  if (loading) {
    return (
      <div className="container page-section">
        <PageSkeleton />
      </div>
    );
  }

  if (!user) {
    return <Navigate to="/login" state={{ from: location.pathname }} replace />;
  }

  if (allowedRoles.length > 0 && !hasAnyRole(allowedRoles)) {
    return (
      <div className="container page-section">
        <div className="tpl-card" style={{ maxWidth: 560, margin: '2rem auto', textAlign: 'center' }}>
          <span className="badge badge-red">Access Restricted</span>
          <h2 style={{ marginTop: '0.75rem' }}>Insufficient Permissions</h2>
          <p style={{ color: 'var(--slate-300)' }}>
            Your account does not have the required TPL administrative or scorer role to view this area.
          </p>
        </div>
      </div>
    );
  }

  return children;
}
