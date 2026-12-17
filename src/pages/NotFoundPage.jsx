import React from 'react';
import { Link } from 'react-router-dom';
import { usePageMeta } from '../utils/seo';

export function NotFoundPage() {
  usePageMeta('Page Not Found (404)', 'The requested Tirupati Premier League page was not found.', { noIndex: true });
  return (
    <div className="container page-section">
      <div className="tpl-card tpl-card-gold" style={{ maxWidth: 580, margin: '3rem auto', textAlign: 'center', padding: '3rem 2rem' }}>
        <div className="font-display" style={{ fontSize: '4.5rem', fontWeight: 800, color: 'var(--gold-400)', lineHeight: 1 }}>404</div>
        <h1 style={{ margin: '0.5rem 0' }}>Page Not Found</h1>
        <p style={{ color: 'var(--slate-300)', marginBottom: '1.5rem' }}>
          The pitch you are looking for does not exist or has been moved.
        </p>
        <div style={{ display: 'flex', justifyContent: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
          <Link to="/" className="btn btn-gold">Return Home</Link>
          <Link to="/matches" className="btn btn-outline">Match Centre</Link>
        </div>
      </div>
    </div>
  );
}
