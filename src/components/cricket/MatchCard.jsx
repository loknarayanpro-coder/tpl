import React from 'react';
import { Link } from 'react-router-dom';
import { Calendar, Clock, MapPin, Award, FileText } from 'lucide-react';
import { TeamEmblem } from '../../assets/teamLogos';
import { StatusBadge } from '../common/StatusBadge';
import { formatDate, formatTime12h } from '../../utils/formatters';

export function MatchCard({ match, liveScoringEnabled = false }) {
  const inn1 = (match.innings || []).find((i) => i.innings_number === 1);
  const inn2 = (match.innings || []).find((i) => i.innings_number === 2);
  const isLive = match.status === 'live' && match.is_live_enabled && liveScoringEnabled;

  const getTeamScore = (teamId) => {
    const inn = [inn1, inn2].find((i) => i && i.batting_team_id === teamId);
    if (!inn) return null;
    return `${inn.total_runs}/${inn.wickets_lost} (${inn.overs_bowled} ov)`;
  };

  const scoreA = getTeamScore(match.team_a_id);
  const scoreB = getTeamScore(match.team_b_id);

  return (
    <div className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem', height: '100%' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
        <span style={{ fontSize: '0.78rem', fontWeight: 700, color: 'var(--gold-300)', textTransform: 'uppercase', letterSpacing: '0.08em' }}>
          Match #{match.match_number} • {String(match.stage || 'league').replace('_', ' ')}
        </span>
        {isLive ? (
          <span className="badge badge-red">● LIVE</span>
        ) : (
          <StatusBadge status={match.status} />
        )}
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 38px 1fr', alignItems: 'center', gap: '0.4rem' }}>
        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', gap: '0.4rem' }}>
          <TeamEmblem
            shortCode={match.team_a?.short_code}
            primaryColor={match.team_a?.primary_color}
            secondaryColor={match.team_a?.secondary_color}
            logoUrl={match.team_a?.logo_url}
            size={48}
            name={match.team_a?.name}
          />
          <div style={{ fontWeight: 700, fontSize: '0.92rem' }}>{match.team_a?.name || 'Team A'}</div>
          {scoreA && <div className="font-display" style={{ fontSize: '1.15rem', color: 'var(--gold-300)', fontWeight: 700 }}>{scoreA}</div>}
        </div>

        <div className="font-display" style={{ fontSize: '1.1rem', color: 'var(--slate-400)', fontWeight: 800 }}>VS</div>

        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', gap: '0.4rem' }}>
          <TeamEmblem
            shortCode={match.team_b?.short_code}
            primaryColor={match.team_b?.primary_color}
            secondaryColor={match.team_b?.secondary_color}
            logoUrl={match.team_b?.logo_url}
            size={48}
            name={match.team_b?.name}
          />
          <div style={{ fontWeight: 700, fontSize: '0.92rem' }}>{match.team_b?.name || 'Team B'}</div>
          {scoreB && <div className="font-display" style={{ fontSize: '1.15rem', color: 'var(--gold-300)', fontWeight: 700 }}>{scoreB}</div>}
        </div>
      </div>

      {match.result_summary && (
        <div style={{ background: 'rgba(16, 185, 129, 0.12)', border: '1px solid rgba(16, 185, 129, 0.3)', borderRadius: 'var(--radius-sm)', padding: '0.45rem 0.7rem', fontSize: '0.84rem', color: '#a7f3d0', textAlign: 'center', fontWeight: 600 }}>
          {match.result_summary}
        </div>
      )}

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.75rem', fontSize: '0.78rem', color: 'var(--slate-400)', borderTop: '1px solid rgba(255,255,255,0.08)', paddingTop: '0.7rem' }}>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.3rem' }}>
          <Calendar size={13} color="var(--gold-400)" /> {formatDate(match.match_date)}
        </span>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.3rem' }}>
          <Clock size={13} color="var(--gold-400)" /> {formatTime12h(match.match_time)}
        </span>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.3rem' }}>
          <MapPin size={13} color="var(--gold-400)" /> {match.venue}
        </span>
      </div>

      {match.player_of_match?.full_name && (
        <div style={{ fontSize: '0.78rem', color: 'var(--gold-200)', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
          <Award size={14} color="var(--gold-400)" /> Player of the Match: <strong>{match.player_of_match.full_name}</strong>
        </div>
      )}

      {(match.status === 'completed' || isLive) && (
        <Link to={`/matches/${match.id}/scorecard`} className="btn btn-outline btn-sm" style={{ marginTop: 'auto' }}>
          <FileText size={14} /> View Full Scorecard
        </Link>
      )}
    </div>
  );
}
