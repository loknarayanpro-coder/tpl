import React from 'react';
import { Inbox } from 'lucide-react';

export function EmptyState({ icon: Icon = Inbox, title = 'No Records Available', description = '', action = null }) {
  return (
    <div
      className="tpl-card"
      style={{
        textAlign: 'center',
        padding: '2.75rem 1.5rem',
        borderStyle: 'dashed',
        borderColor: 'rgba(255,255,255,0.16)',
      }}
    >
      <div
        style={{
          width: 52,
          height: 52,
          borderRadius: '50%',
          background: 'rgba(245, 158, 11, 0.12)',
          color: 'var(--gold-400)',
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          marginBottom: '0.85rem',
        }}
      >
        <Icon size={24} />
      </div>
      <h3 style={{ margin: '0 0 0.35rem', fontSize: '1.35rem' }}>{title}</h3>
      {description && <p style={{ color: 'var(--slate-400)', maxWidth: '48ch', margin: '0 auto 1rem', fontSize: '0.9rem' }}>{description}</p>}
      {action}
    </div>
  );
}
