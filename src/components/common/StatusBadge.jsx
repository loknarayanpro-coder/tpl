import React from 'react';

const STATUS_MAP = {
  pending: { label: 'Pending Review', cls: 'badge-gold' },
  shortlisted: { label: 'Shortlisted', cls: 'badge-blue' },
  approved: { label: 'Approved', cls: 'badge-green' },
  rejected: { label: 'Rejected', cls: 'badge-red' },
  upcoming: { label: 'Upcoming', cls: 'badge-blue' },
  live: { label: 'Live', cls: 'badge-red' },
  completed: { label: 'Completed', cls: 'badge-green' },
  postponed: { label: 'Postponed', cls: 'badge-gold' },
  cancelled: { label: 'Cancelled', cls: 'badge-slate' },
  no_result: { label: 'No Result', cls: 'badge-slate' },
  sold: { label: 'Sold', cls: 'badge-green' },
  unsold: { label: 'Unsold', cls: 'badge-slate' },
  new: { label: 'New', cls: 'badge-gold' },
  in_review: { label: 'In Review', cls: 'badge-blue' },
  resolved: { label: 'Resolved', cls: 'badge-green' },
};

export function StatusBadge({ status }) {
  const key = String(status || '').toLowerCase();
  const cfg = STATUS_MAP[key] || { label: status || 'Unknown', cls: 'badge-slate' };
  return <span className={`badge ${cfg.cls}`}>{cfg.label}</span>;
}
