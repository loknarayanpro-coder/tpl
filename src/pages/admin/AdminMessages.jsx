import React, { useEffect, useState } from 'react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import { StatusBadge } from '../../components/common/StatusBadge';
import { getContactMessages, updateContactMessageStatus } from '../../services/contentService';
import { formatDate } from '../../utils/formatters';

export function AdminMessages() {
  usePageMeta('Contact Messages', 'Review and respond to public contact form inquiries.');
  const toast = useToast();
  const [messages, setMessages] = useState([]);

  const load = () => {
    getContactMessages().then(setMessages).catch(() => {});
  };
  useEffect(() => { load(); }, []);

  const changeStatus = async (id, status) => {
    try {
      await updateContactMessageStatus(id, status, '');
      toast.success('Message status updated.');
      load();
    } catch (err) {
      toast.error(err.message);
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">Inbox</div>
          <h1 className="section-title">Contact Form Submissions</h1>
        </div>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        {messages.length === 0 ? (
          <div className="tpl-card" style={{ color: 'var(--slate-400)' }}>No contact messages received yet.</div>
        ) : (
          messages.map((m) => (
            <div key={m.id} className="tpl-card">
              <div style={{ display: 'flex', justifyContent: 'space-between', flexWrap: 'wrap', gap: '0.5rem', marginBottom: '0.5rem' }}>
                <div>
                  <strong>{m.subject}</strong> — <span style={{ color: 'var(--gold-300)' }}>{m.name}</span> ({m.email}{m.phone ? `, ${m.phone}` : ''})
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                  <span style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{formatDate(m.created_at)}</span>
                  <StatusBadge status={m.status} />
                </div>
              </div>
              <p style={{ color: 'var(--slate-200)', margin: '0 0 0.75rem' }}>{m.message}</p>
              <div style={{ display: 'flex', gap: '0.5rem' }}>
                <button type="button" className="btn btn-outline btn-sm" onClick={() => changeStatus(m.id, 'in_review')}>Mark In Review</button>
                <button type="button" className="btn btn-gold btn-sm" onClick={() => changeStatus(m.id, 'resolved')}>Mark Resolved</button>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
}
