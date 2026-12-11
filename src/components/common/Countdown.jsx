import React, { useEffect, useState } from 'react';
import { getCountdownParts } from '../../utils/formatters';
import { Trophy } from 'lucide-react';

export function Countdown({ targetDatetime, seasonYear = 2026 }) {
  const [parts, setParts] = useState(() => getCountdownParts(targetDatetime));

  useEffect(() => {
    setParts(getCountdownParts(targetDatetime));
    const timer = setInterval(() => {
      setParts(getCountdownParts(targetDatetime));
    }, 1000);
    return () => clearInterval(timer);
  }, [targetDatetime]);

  if (!targetDatetime) {
    return (
      <div className="tpl-card tpl-card-gold">
        <div className="section-eyebrow">Official Tournament Countdown</div>
        <p style={{ margin: 0, color: 'var(--slate-200)', fontSize: '0.92rem' }}>
          Official TPL {seasonYear} start date will be announced by tournament administrators.
        </p>
      </div>
    );
  }

  if (parts.finished) {
    return (
      <div className="tpl-card tpl-card-gold" style={{ textAlign: 'center' }}>
        <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.5rem', color: 'var(--gold-300)', fontWeight: 700 }}>
          <Trophy size={22} />
          <span className="font-display" style={{ fontSize: '1.45rem', letterSpacing: '0.08em' }}>
            TPL {seasonYear} IS UNDERWAY — THE BATTLE HAS BEGUN!
          </span>
        </div>
      </div>
    );
  }

  const cells = [
    { label: 'Days', value: parts.days },
    { label: 'Hours', value: parts.hours },
    { label: 'Minutes', value: parts.minutes },
    { label: 'Seconds', value: parts.seconds },
  ];

  return (
    <div className="tpl-card tpl-card-gold">
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.85rem', gap: '0.5rem', flexWrap: 'wrap' }}>
        <span className="section-eyebrow" style={{ margin: 0 }}>TPL {seasonYear} Kickoff Countdown</span>
        <span className="badge badge-gold">T20 Season</span>
      </div>
      <div className="countdown-grid">
        {cells.map((c) => (
          <div key={c.label} className="countdown-box">
            <div className="countdown-num">{String(c.value).padStart(2, '0')}</div>
            <div className="countdown-label">{c.label}</div>
          </div>
        ))}
      </div>
    </div>
  );
}
