import React, { useEffect, useRef, useState } from 'react';

export function LoadingAnimation({ compact = false, label = 'Loading Tirupati Premier League...' }) {
  return (
    <div
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: compact ? '0.5rem' : '0.85rem',
        padding: compact ? '1rem' : '1.75rem 1rem',
      }}
    >
      <div
        style={{
          width: compact ? 'min(260px, 82vw)' : 'min(420px, 88vw)',
          aspectRatio: '16 / 9',
          borderRadius: '16px',
          overflow: 'hidden',
          background: '#06143a',
          border: '1px solid #bfdbfe',
          boxShadow: '0 14px 36px rgba(11, 36, 99, 0.22)',
        }}
      >
        <video
          src="/tpl-loading.mp4"
          autoPlay
          loop
          muted
          playsInline
          disablePictureInPicture
          preload="auto"
          poster="/tpl-logo.jpg"
          style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block', pointerEvents: 'none' }}
        />
      </div>
      {label && (
        <div
          style={{
            fontSize: '0.8rem',
            fontWeight: 700,
            letterSpacing: '0.08em',
            textTransform: 'uppercase',
            color: '#1d4ed8',
          }}
        >
          {label}
        </div>
      )}
    </div>
  );
}

export function AppSplashLoader({ onFinish }) {
  const [fading, setFading] = useState(false);
  const doneRef = useRef(false);

  const dismiss = () => {
    if (doneRef.current) return;
    doneRef.current = true;
    setFading(true);
    window.setTimeout(() => onFinish?.(), 360);
  };

  useEffect(() => {
    const failsafe = window.setTimeout(dismiss, 4200);
    return () => window.clearTimeout(failsafe);
  }, []);

  return (
    <div
      className={`tpl-splash-overlay ${fading ? 'fading' : ''}`}
      role="status"
      aria-label="Loading Tirupati Premier League"
    >
      <div className="tpl-splash-frame">
        <video
          src="/tpl-loading.mp4"
          autoPlay
          muted
          playsInline
          disablePictureInPicture
          preload="auto"
          poster="/tpl-logo.jpg"
          onEnded={dismiss}
          onError={dismiss}
          style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block', pointerEvents: 'none' }}
        />
      </div>
      <button type="button" className="tpl-splash-skip" onClick={dismiss}>
        Skip →
      </button>
    </div>
  );
}
