import React from 'react';

export class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  render() {
    if (this.state.hasError) {
      return (
        <div className="container page-section" style={{ minHeight: '70dvh', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div className="tpl-card tpl-card-gold" style={{ maxWidth: 460, textAlign: 'center', padding: '1.75rem' }}>
            <h2 style={{ margin: '0 0 0.5rem', color: 'var(--navy-900)' }}>Something Went Wrong</h2>
            <p style={{ color: 'var(--slate-400)', fontSize: '0.92rem', margin: '0 0 1rem' }}>
              A display error occurred. Reloading the page restores normal view.
            </p>
            <button type="button" className="btn btn-gold" onClick={() => window.location.reload()}>
              Reload Page
            </button>
          </div>
        </div>
      );
    }
    return this.props.children;
  }
}
