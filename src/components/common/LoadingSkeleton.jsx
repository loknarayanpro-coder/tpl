import React from 'react';

export function CardSkeleton({ count = 3 }) {
  return (
    <div className="grid grid-3">
      {Array.from({ length: count }).map((_, i) => (
        <div key={i} className="tpl-card">
          <div className="skeleton" style={{ height: 22, width: '45%', marginBottom: 12 }} />
          <div className="skeleton" style={{ height: 16, width: '85%', marginBottom: 8 }} />
          <div className="skeleton" style={{ height: 16, width: '65%' }} />
        </div>
      ))}
    </div>
  );
}

export function PageSkeleton() {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
      <div className="skeleton" style={{ height: 48, width: '50%' }} />
      <div className="skeleton" style={{ height: 180, width: '100%' }} />
      <CardSkeleton count={3} />
    </div>
  );
}
