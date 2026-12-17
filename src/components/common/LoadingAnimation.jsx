import React, { useEffect, useRef, useState } from 'react';

export function LoadingAnimation({ compact = false, label = '' }) {
  return (
    <div
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: '0.45rem',
        padding: compact ? '0.75rem' : '1.5rem 1rem',
      }}
    >
      <div className={`tpl-loader-stage ${compact ? 'compact' : ''}`}>
        <video
          src="/tpl-loading.mp4"
          autoPlay
          loop
          muted
          playsInline
          disablePictureInPicture
          preload="auto"
        />
      </div>
      {label && (
        <div
          style={{
            fontSize: '0.76rem',
            fontWeight: 700,
            letterSpacing: '0.1em',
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
    window.setTimeout(() => onFinish?.(), 320);
  };

  useEffect(() => {
    const failsafe = window.setTimeout(dismiss, 4150);
    return () => window.clearTimeout(failsafe);
  }, []);

  return (
    <div
      className={`tpl-splash-overlay ${fading ? 'fading' : ''}`}
      role="status"
      aria-label="Loading Tirupati Premier League"
    >
      <div className="tpl-loader-stage splash">
        <video
          src="/tpl-loading.mp4"
          autoPlay
          muted
          playsInline
          disablePictureInPicture
          preload="auto"
          onEnded={dismiss}
          onError={dismiss}
        />
      </div>
    </div>
  );
}
