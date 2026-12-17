import React from 'react';
import { Link } from 'react-router-dom';
import { MapPin } from 'lucide-react';
import { useAuth } from '../../auth/AuthContext';
import { getPublicStorageUrl } from '../../services/storageService';
import { formatCurrencyINR } from '../../utils/formatters';

function getInitials(name = '') {
  return name
    .replace(/\(demo.*?\)/gi, '')
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((w) => w[0]?.toUpperCase() || '')
    .join('') || 'PL';
}

export function PlayerCard({ player }) {
  const { hasAnyRole } = useAuth();
  const canOpenProfile = hasAnyRole(['super_admin', 'tournament_admin']);
  const photoUrl = player.photo_path ? getPublicStorageUrl('player-photos', player.photo_path) : '';
  const bg = player.team_primary_color || '#12327a';

  const cardInner = (
    <>
      <div style={{ display: 'flex', alignItems: 'center', gap: '0.9rem' }}>
        <div
          style={{
            width: 68,
            height: 68,
            borderRadius: '14px',
            overflow: 'hidden',
            background: `linear-gradient(145deg, ${bg}, #0b2463)`,
            border: '2px solid #93c5fd',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            flexShrink: 0,
            position: 'relative',
          }}
        >
          {photoUrl ? (
            <img src={photoUrl} alt={player.full_name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} loading="lazy" />
          ) : (
            <>
              <span className="font-display" style={{ fontSize: '1.45rem', fontWeight: 800, color: '#ffffff', lineHeight: 1 }}>
                {getInitials(player.full_name)}
              </span>
              {player.jersey_number !== null && player.jersey_number !== undefined && (
                <span style={{ fontSize: '0.66rem', color: '#dbeafe', fontWeight: 700, marginTop: 2 }}>
                  #{player.jersey_number}
                </span>
              )}
            </>
          )}
        </div>

        <div style={{ minWidth: 0 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', flexWrap: 'wrap' }}>
            <span className="badge badge-gold">{player.playing_role}</span>
            {player.jersey_number !== null && player.jersey_number !== undefined && (
              <span className="badge badge-blue">#{player.jersey_number}</span>
            )}
            {Number(player.sold_price) > 0 && (
              <span className="badge badge-green">Sold {formatCurrencyINR(player.sold_price)}</span>
            )}
          </div>
          <h3 style={{ margin: '0.35rem 0 0.1rem', fontSize: '1.2rem', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
            {player.full_name}
          </h3>
          <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>
            {player.team_name || 'Free Agent / Pool'}
          </div>
        </div>
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.4rem', fontSize: '0.78rem', color: 'var(--slate-300)', borderTop: '1px solid var(--border-subtle)', paddingTop: '0.65rem' }}>
        <div>Bat: <strong>{player.batting_style}</strong></div>
        <div>Bowl: <strong>{player.bowling_style === 'Not applicable' ? 'N/A' : player.bowling_style}</strong></div>
        <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.25rem', color: 'var(--slate-400)' }}>
          <MapPin size={12} color="var(--gold-400)" /> {player.district && /tirupati/i.test(player.district) ? player.district : 'Tirupati'}
        </div>
        <div style={{ textAlign: 'right', color: 'var(--gold-300)', fontWeight: 600 }}>
          {player.player_code || 'Verified'}
        </div>
      </div>
    </>
  );

  if (!canOpenProfile) {
    return (
      <div className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.8rem' }}>
        {cardInner}
      </div>
    );
  }

  return (
    <Link to={`/players/${player.id}`} className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.8rem' }}>
      {cardInner}
    </Link>
  );
}
