import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight, Trophy, Users, Calendar, Newspaper, Gavel, Megaphone,
  ShieldCheck, ChevronLeft, ChevronRight, ExternalLink, X,
} from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { TeamEmblem } from '../assets/teamLogos';
import { SponsorLogoBox } from '../components/common/SponsorLogoBox';
import { OrganiserCard } from '../components/common/OrganiserCard';
import { SocialBadgeIcon } from '../components/common/SocialIcons';
import {
  TPL_TROPHY_IMAGE,
  SEASON2_ANNOUNCEMENT_POSTER,
  TPL_SCHEDULE_POSTER_IMAGE,
  SEASON1_WINNERS_POSTER,
  SEASON1_WINNERS_PHOTO_1,
  SEASON1_WINNERS_PHOTO_2,
  SEASON1_WINNERS_PHOTO_3,
  SEASON1_RUNNERS_PHOTO,
  NDSPORT_AUCTION_URL,
  YOUTUBE_URL,
  INSTAGRAM_URL,
  formatSocialLabel,
} from '../db/season1Data';
import { HeroRayBursts, BroadcastCardArtwork } from '../assets/broadcastArt';
import { MatchCard } from '../components/cricket/MatchCard';
import { PlayerCard } from '../components/cricket/PlayerCard';
import { PointsTableWidget } from '../components/cricket/PointsTableWidget';
import { getTeams } from '../services/teamService';
import { getMatches } from '../services/matchService';
import { getPublicPlayers } from '../services/playerService';
import { getPointsTable } from '../services/statsService';
import { getAuctionResults } from '../services/auctionService';
import { getNews, getAnnouncements, getSponsors } from '../services/contentService';
import { formatDate, formatCurrencyINR } from '../utils/formatters';
import { sanitizeExternalUrl } from '../utils/validators';

export function HomePage({ settings }) {
  usePageMeta(
    'Official T20 Cricket League',
    'Official website of Tirupati Premier League (TPL) — Mana District, Mana Team, Mana Match. Explore 10 franchises, players, auction results, matches, and fixtures.',
    { canonicalPath: '/' }
  );
  const [loading, setLoading] = useState(true);
  const [newsOffset, setNewsOffset] = useState(0);
  const [winnerIdx, setWinnerIdx] = useState(0);
  const [winnerPaused, setWinnerPaused] = useState(false);
  const [lightboxPhoto, setLightboxPhoto] = useState(null);

  const winnerSlides = [
    {
      src: SEASON1_WINNERS_PHOTO_1,
      label: 'Trophy & Cheque',
      title: 'SKS BCA Tiruchanoor — Trophy & ₹1,50,000 Cheque',
    },
    {
      src: SEASON1_WINNERS_PHOTO_2,
      label: 'Trophy Lift',
      title: 'SKS BCA Tiruchanoor — Trophy Presentation on Stage',
    },
    {
      src: SEASON1_WINNERS_PHOTO_3,
      label: 'Stage Victory',
      title: 'SKS BCA Tiruchanoor — Champions Stage Celebration',
    },
  ];

  useEffect(() => {
    if (winnerPaused || lightboxPhoto) return undefined;
    const timer = window.setInterval(() => {
      setWinnerIdx((prev) => (prev + 1) % winnerSlides.length);
    }, 3600);
    return () => window.clearInterval(timer);
  }, [winnerPaused, lightboxPhoto, winnerSlides.length]);
  const [data, setData] = useState({
    teams: [],
    matches: [],
    players: [],
    points: [],
    auction: { results: [], summary: {} },
    news: [],
    announcements: [],
    sponsors: [],
  });

  useEffect(() => {
    let active = true;
    Promise.allSettled([
      getTeams(),
      getMatches(),
      getPublicPlayers(),
      getPointsTable(settings?.season_year || 2026),
      getAuctionResults(),
      getNews(),
      getAnnouncements(),
      getSponsors(),
    ]).then(([teams, matches, players, points, auction, news, announcements, sponsors]) => {
      if (!active) return;
      setData({
        teams: teams.status === 'fulfilled' ? teams.value : [],
        matches: matches.status === 'fulfilled' ? matches.value : [],
        players: players.status === 'fulfilled' ? players.value : [],
        points: points.status === 'fulfilled' ? points.value : [],
        auction: auction.status === 'fulfilled' ? auction.value : { results: [], summary: {} },
        news: news.status === 'fulfilled' ? news.value : [],
        announcements: announcements.status === 'fulfilled' ? announcements.value : [],
        sponsors: sponsors.status === 'fulfilled' ? sponsors.value : [],
      });
      setLoading(false);
    });
    return () => { active = false; };
  }, [settings?.season_year]);

  const upcomingMatches = data.matches.filter((m) => m.status === 'upcoming').slice(0, 3);
  const recentResults = data.matches.filter((m) => m.status === 'completed').slice(-3).reverse();
  const featuredPlayers = (data.players.filter((p) => p.is_featured).length > 0
    ? data.players.filter((p) => p.is_featured)
    : data.players
  ).slice(0, 4);
  const topAuction = data.auction.results.filter((a) => a.status === 'sold').slice(0, 5);
  const mergedSocial = {
    youtube: YOUTUBE_URL,
    instagram: INSTAGRAM_URL,
    ...(settings?.contact_info?.social || {}),
    ...(!settings?.contact_info?.social?.youtube ? { youtube: YOUTUBE_URL } : {}),
    ...(!settings?.contact_info?.social?.instagram ? { instagram: INSTAGRAM_URL } : {}),
  };
  const socialLinks = Object.entries(mergedSocial)
    .map(([k, v]) => [k, sanitizeExternalUrl(v)])
    .filter(([, v]) => Boolean(v));

  const registrationOpen = settings?.registration_open === true;
  const sidebarStories = [
    {
      to: '/register',
      title: registrationOpen
        ? `TPL Season 2 Player Registration Portal Open`
        : 'Registration for Season 2 Has Not Opened Yet',
      variant: 'registration',
      artLabel: 'SEASON 2 ENTRY',
      artBadge: registrationOpen ? 'APPLY NOW' : 'COMING SOON',
    },
    {
      to: '/auction',
      title: `Published Auction Results: ${data.auction.summary?.sold || 0} Franchise Signings`,
      variant: 'auction',
      artLabel: 'AUCTION LIST',
      artBadge: 'PUBLISHED',
    },
    {
      to: '/teams',
      title: `Meet All ${data.teams.length || settings?.team_count || 10} TPL Franchises & Squads`,
      variant: 'teams',
      artLabel: '10 FRANCHISES',
      artBadge: 'SQUADS',
    },
    {
      to: '/matches',
      title: recentResults[0]?.result_summary || `${upcomingMatches.length} Upcoming Fixtures & Verified Scorecards`,
      variant: 'match',
      artLabel: 'MATCH CENTRE',
      artBadge: 'SCORECARDS',
    },
  ];

  const newsCards = data.news.length > 0 ? data.news.slice(newsOffset, newsOffset + 4) : [];
  const canNextNews = data.news.length > newsOffset + 4;
  const canPrevNews = newsOffset > 0;

  return (
    <div>
      {/* 1. IPL-Inspired Broadcast Hero Showcase */}
      <section className="hero-broadcast">
        <HeroRayBursts />
        <div className="container hero-showcase-grid">
          {/* Left Featured Season 2 Official Announcement Poster (Edge-to-Edge, Zero Overlaid Text) */}
          <div className="hero-featured-card animate-in">
            <button
              type="button"
              className="hero-poster-stage"
              onClick={() =>
                setLightboxPhoto({
                  src: SEASON2_ANNOUNCEMENT_POSTER,
                  title: 'TPL Season 2 Official Announcement Letter (17-12-2026)',
                })
              }
              aria-label="View full-screen Season 2 Official Announcement Letter"
            >
              <img
                src={SEASON2_ANNOUNCEMENT_POSTER}
                alt="Tirupati Premier League Season 2 Official Announcement Letter — Franchise Registration, Players Registration, and Franchise Agreement"
                className="hero-poster-img"
              />
            </button>
          </div>

          {/* Right Season 2 Spotlight & Quick Broadcast Cards */}
          <div className="hero-right-stack animate-in">
            <div className="hero-spotlight-box">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem' }}>
                <span className="badge badge-gold">Season 2 • 17-12-2026</span>
                <span style={{ fontSize: '0.76rem', fontWeight: 700, color: '#93c5fd', letterSpacing: '0.06em' }}>
                  TIRUPATI DISTRICT
                </span>
              </div>
              <h1 className="hero-spotlight-title">TIRUPATI PREMIER LEAGUE</h1>
              <div className="hero-caption-bevel" style={{ marginBottom: '0.2rem', alignSelf: 'flex-start' }}>
                <div className="hero-caption-ribbon">
                  {settings?.tagline || 'Mana District • Mana Team • Mana Match'}
                </div>
              </div>
              <p style={{ margin: 0, color: '#dbeafe', fontSize: '0.88rem', lineHeight: 1.5 }}>
                Official Season 2 Registrations Notice — Franchise Registration, Players Registration, and Franchise Agreements commencing soon.
              </p>
            </div>

            <div className="hero-sidebar-panel">
              {sidebarStories.map((story) => (
                <Link key={story.to} to={story.to} className="hero-story-card">
                  <div className="hero-story-thumb-wide">
                    <BroadcastCardArtwork variant={story.variant} label={story.artLabel} badge={story.artBadge} />
                  </div>
                  <div style={{ fontWeight: 600, fontSize: '0.84rem', lineHeight: 1.35, color: '#f8fafc' }}>
                    {story.title}
                  </div>
                </Link>
              ))}
            </div>
          </div>

          {/* Separate Bottom Action Tab Bar */}
          <nav className="hero-poster-bottom-bar" aria-label="Quick registration and tournament navigation">
            <Link to="/register" className="hero-poster-tab hero-poster-tab-primary">
              {registrationOpen ? 'Register as a Player' : 'Season 2 Register'} <ArrowRight size={15} />
            </Link>
            <Link to="/teams" className="hero-poster-tab hero-poster-tab-secondary">
              Teams
            </Link>
            <Link to="/auction" className="hero-poster-tab hero-poster-tab-secondary">
              Auction
            </Link>
            <Link to="/matches" className="hero-poster-tab hero-poster-tab-secondary">
              Matches
            </Link>
            <Link to="/news" className="hero-poster-tab hero-poster-tab-secondary">
              News
            </Link>
            <Link to="/contact" className="hero-poster-tab hero-poster-tab-secondary">
              Contact
            </Link>
          </nav>
        </div>
      </section>

      {/* Highlighted Official Tournament Websites Strip */}
      {socialLinks.length > 0 && (
        <section className="container" style={{ paddingTop: '1.25rem' }}>
          <div
            className="tpl-card"
            style={{
              background: 'linear-gradient(135deg, #0b2463 0%, #1644b0 100%)',
              color: '#ffffff',
              border: '1px solid #3b82f6',
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              flexWrap: 'wrap',
              gap: '0.85rem',
              padding: '0.95rem 1.25rem',
              boxShadow: '0 10px 28px rgba(11, 36, 99, 0.22)',
            }}
          >
            <div>
              <div style={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: '0.12em', textTransform: 'uppercase', color: '#93c5fd' }}>
                Official TPL Websites
              </div>
              <div style={{ fontWeight: 700, fontSize: '0.98rem', color: '#ffffff' }}>
                For more details, live match updates & auction data, view these official websites:
              </div>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap' }}>
              {socialLinks.map(([net, url]) => (
                <a
                  key={net}
                  href={url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="btn btn-sm"
                  style={{
                    background: '#ffffff',
                    color: '#0b2463',
                    borderRadius: '999px',
                    fontWeight: 700,
                    border: '1px solid #bfdbfe',
                    textTransform: 'none',
                    gap: '0.4rem',
                  }}
                >
                  <SocialBadgeIcon network={net} size={15} />
                  {formatSocialLabel(net)}
                </a>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* Season 2 Registration Status Notice */}
      {!registrationOpen && (
        <section className="container" style={{ paddingTop: '1.25rem' }}>
          <div
            className="tpl-card tpl-card-gold"
            style={{
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              flexWrap: 'wrap',
              gap: '0.85rem',
              padding: '0.95rem 1.2rem',
              borderLeft: '4px solid #1d4ed8',
            }}
          >
            <div style={{ fontSize: '0.92rem', color: 'var(--navy-900)', fontWeight: 600 }}>
              <span className="badge badge-gold" style={{ marginRight: '0.6rem' }}>Season 2</span>
              Registration for Season 2 has not opened yet. For more information, contact the organiser (
              <a href="tel:+919100198100" style={{ color: '#1d4ed8', fontWeight: 700 }}>+91 9100198100</a>).
            </div>
            <Link to="/contact" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
              Contact Organiser
            </Link>
          </div>
        </section>
      )}

      {/* Highlighted Season 1 Winners & Runners-Up Separate Catalogues */}
      <section className="container page-section-sm" style={{ paddingTop: '1.35rem' }}>
        <div className="section-header" style={{ marginBottom: '0.9rem' }}>
          <div>
            <div className="section-eyebrow">Official TPL Season 1 Roll of Honour</div>
            <h2 className="section-title">Season 1 Winners & Runners-Up</h2>
          </div>
          <Link to="/gallery" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
            All Photos <ArrowRight size={15} />
          </Link>
        </div>

        {/* Standalone Official Champions Poster Card */}
        <div className="poster-spotlight-grid">
          <button
            type="button"
            className="catalogue-card"
            onClick={() => setLightboxPhoto({ src: SEASON1_WINNERS_POSTER, title: 'SKS BCA Tiruchanoor — Official TPL Season 1 Champions Poster' })}
            style={{ padding: 0, cursor: 'pointer', aspectRatio: '3 / 2', borderTop: '4px solid #1d4ed8' }}
            aria-label="View SKS BCA Tiruchanoor Official Champions Poster"
          >
            <img
              src={SEASON1_WINNERS_POSTER}
              alt="Congratulations SKS BCA Tiruchanoor — TPL Season 1 Champions Poster"
              style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }}
            />
          </button>

          <div className="tpl-card tpl-card-gold" style={{ display: 'flex', flexDirection: 'column', justifyContent: 'space-between', gap: '0.9rem', borderTop: '4px solid #1d4ed8' }}>
            <div>
              <span className="badge badge-gold" style={{ marginBottom: '0.6rem' }}>
                <Trophy size={12} style={{ marginRight: 4 }} /> TPL Season 1 Champions
              </span>
              <h3 style={{ margin: '0 0 0.45rem', fontSize: '1.45rem', color: 'var(--navy-900)' }}>
                SKS BCA Tiruchanoor
              </h3>
              <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--slate-400)', lineHeight: 1.55 }}>
                Official champions of the inaugural Tirupati Premier League Season 1, taking home the Championship Trophy and ₹1,50,000 grand cash prize.
              </p>
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.55rem', padding: '0.75rem 0.9rem', borderRadius: '10px', background: '#f8fbff', border: '1px solid #dbe6fb' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.84rem' }}>
                <span style={{ color: 'var(--slate-400)', fontWeight: 600 }}>Winners Prize</span>
                <strong style={{ color: '#047857' }}>₹1,50,000 + Trophy</strong>
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.84rem' }}>
                <span style={{ color: 'var(--slate-400)', fontWeight: 600 }}>Runners-Up</span>
                <strong style={{ color: 'var(--navy-900)' }}>Pai Viceroy Tirupati (₹75,000)</strong>
              </div>
            </div>

            <div style={{ display: 'flex', gap: '0.55rem', flexWrap: 'wrap' }}>
              <Link to="/teams/sks-tiruchanoor" className="btn btn-gold btn-sm" style={{ borderRadius: '999px' }}>
                Winners Squad <ArrowRight size={14} />
              </Link>
              <Link to="/teams/pai-viceroy-tirupati" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
                Runners Squad
              </Link>
            </div>
          </div>
        </div>

        <div className="grid grid-2" style={{ gap: '1.25rem', alignItems: 'stretch' }}>
          {/* Separate Card 1: WINNERS (Auto-Swapping Stage Photos) — SKS BCA Tiruchanoor */}
          <div
            className="catalogue-card"
            style={{ borderTop: '4px solid #1d4ed8' }}
            onMouseEnter={() => setWinnerPaused(true)}
            onMouseLeave={() => setWinnerPaused(false)}
          >
            <div className="catalogue-stage">
              {winnerSlides.map((slide, idx) => (
                <button
                  key={slide.src}
                  type="button"
                  className={`catalogue-slide ${idx === winnerIdx ? 'active' : ''}`}
                  onClick={() => setLightboxPhoto({ src: slide.src, title: slide.title })}
                  aria-label={`View ${slide.title}`}
                >
                  <img src={slide.src} alt={slide.title} />
                </button>
              ))}

              {/* Clean floating top badge & bottom slide controls */}
              <div style={{ position: 'absolute', top: '0.75rem', left: '0.85rem', right: '0.85rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', zIndex: 2, pointerEvents: 'none' }}>
                <span className="badge badge-gold" style={{ boxShadow: '0 4px 12px rgba(0,0,0,0.28)' }}>
                  <Trophy size={12} style={{ marginRight: 4 }} /> Winners • ₹1,50,000
                </span>
                <span className="badge badge-blue" style={{ background: 'rgba(11, 36, 99, 0.85)', color: '#ffffff', border: '1px solid rgba(255,255,255,0.28)' }}>
                  {winnerSlides[winnerIdx].label} ({winnerIdx + 1}/{winnerSlides.length})
                </span>
              </div>

              <div
                style={{
                  position: 'absolute',
                  bottom: 0,
                  left: 0,
                  right: 0,
                  padding: '1.4rem 0.85rem 0.65rem',
                  background: 'linear-gradient(180deg, rgba(6, 20, 58, 0) 0%, rgba(6, 20, 58, 0.78) 100%)',
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  zIndex: 2,
                }}
              >
                <div style={{ display: 'flex', gap: '0.35rem', alignItems: 'center' }}>
                  {winnerSlides.map((slide, idx) => (
                    <button
                      key={slide.src}
                      type="button"
                      className={`catalogue-dot ${idx === winnerIdx ? 'active' : ''}`}
                      onClick={() => setWinnerIdx(idx)}
                      aria-label={`Show ${slide.label}`}
                    />
                  ))}
                </div>
                <div style={{ display: 'flex', gap: '0.35rem' }}>
                  <button
                    type="button"
                    className="carousel-circle-btn"
                    style={{ width: 28, height: 28, background: 'rgba(255,255,255,0.92)' }}
                    onClick={() => setWinnerIdx((prev) => (prev - 1 + winnerSlides.length) % winnerSlides.length)}
                    aria-label="Previous winner photo"
                  >
                    <ChevronLeft size={15} />
                  </button>
                  <button
                    type="button"
                    className="carousel-circle-btn"
                    style={{ width: 28, height: 28, background: 'rgba(255,255,255,0.92)' }}
                    onClick={() => setWinnerIdx((prev) => (prev + 1) % winnerSlides.length)}
                    aria-label="Next winner photo"
                  >
                    <ChevronRight size={15} />
                  </button>
                </div>
              </div>
            </div>

            <div className="catalogue-body">
              <div style={{ display: 'flex', alignItems: 'center', gap: '0.7rem' }}>
                <TeamEmblem shortCode="SKS" size={44} name="SKS BCA Tiruchanoor" />
                <div>
                  <div style={{ fontSize: '0.72rem', fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.08em', color: '#1d4ed8' }}>
                    Season 1 Champions • ₹1,50,000 Winners
                  </div>
                  <div style={{ fontWeight: 800, fontSize: '1.08rem', color: 'var(--navy-900)' }}>SKS BCA Tiruchanoor</div>
                </div>
              </div>
              <Link to="/teams/sks-tiruchanoor" className="btn btn-gold btn-sm" style={{ borderRadius: '999px' }}>
                View Squad <ArrowRight size={14} />
              </Link>
            </div>
          </div>

          {/* Separate Card 2: RUNNERS-UP — Pai Viceroy Tirupati */}
          <div className="catalogue-card" style={{ borderTop: '4px solid #0b2463' }}>
            <div className="catalogue-stage">
              <button
                type="button"
                className="catalogue-slide active"
                onClick={() => setLightboxPhoto({ src: SEASON1_RUNNERS_PHOTO, title: 'Pai Viceroy Tirupati — TPL Season 1 Runners-Up (₹75,000 Cheque)' })}
                aria-label="View Pai Viceroy Tirupati Runners-Up photo"
              >
                <img src={SEASON1_RUNNERS_PHOTO} alt="Pai Viceroy Tirupati — TPL Season 1 Runners-Up" />
              </button>

              <div style={{ position: 'absolute', top: '0.75rem', left: '0.85rem', right: '0.85rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', zIndex: 2, pointerEvents: 'none' }}>
                <span className="badge badge-blue" style={{ background: '#0b2463', color: '#ffffff', border: '1px solid rgba(255,255,255,0.28)', boxShadow: '0 4px 12px rgba(0,0,0,0.28)' }}>
                  Runners-Up • ₹75,000
                </span>
                <span className="badge badge-blue" style={{ background: 'rgba(11, 36, 99, 0.85)', color: '#ffffff', border: '1px solid rgba(255,255,255,0.28)' }}>
                  Final Stage
                </span>
              </div>
            </div>

            <div className="catalogue-body">
              <div style={{ display: 'flex', alignItems: 'center', gap: '0.7rem' }}>
                <TeamEmblem shortCode="PVT" size={44} name="Pai Viceroy Tirupati" />
                <div>
                  <div style={{ fontSize: '0.72rem', fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.08em', color: '#1d4ed8' }}>
                    Season 1 Runners-Up • ₹75,000 Prize
                  </div>
                  <div style={{ fontWeight: 800, fontSize: '1.08rem', color: 'var(--navy-900)' }}>Pai Viceroy Tirupati</div>
                </div>
              </div>
              <Link to="/teams/pai-viceroy-tirupati" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
                View Squad <ArrowRight size={14} />
              </Link>
            </div>
          </div>
        </div>
      </section>

      {/* 2. Latest News Horizontal Broadcast Carousel */}
      <section className="container page-section-sm" style={{ paddingTop: '2rem' }}>
        <div className="section-header" style={{ marginBottom: '1rem' }}>
          <h2 className="section-title" style={{ textTransform: 'none', letterSpacing: '0.01em', fontSize: '1.85rem' }}>
            Latest News
          </h2>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <button
              type="button"
              className="carousel-circle-btn"
              disabled={!canPrevNews}
              onClick={() => setNewsOffset((o) => Math.max(0, o - 1))}
              aria-label="Previous news"
            >
              <ChevronLeft size={18} />
            </button>
            <button
              type="button"
              className="carousel-circle-btn"
              disabled={!canNextNews}
              onClick={() => setNewsOffset((o) => o + 1)}
              aria-label="Next news"
            >
              <ChevronRight size={18} />
            </button>
            <Link to="/news" className="btn btn-outline btn-sm" style={{ borderRadius: '999px', minHeight: 36 }}>
              More
            </Link>
          </div>
        </div>

        {newsCards.length > 0 ? (
          <div className="news-carousel-track">
            {newsCards.map((article, idx) => {
              const variants = ['auction', 'registration', 'trophy', 'match'];
              return (
                <Link key={article.id} to={`/news/${article.slug}`} className="news-carousel-card">
                  <div className="news-carousel-thumb">
                    {article.image_url ? (
                      <img src={article.image_url} alt={article.title} style={{ width: '100%', height: '100%', objectFit: 'cover' }} loading="lazy" />
                    ) : (
                      <BroadcastCardArtwork
                        variant={variants[idx % variants.length]}
                        label={article.category || 'TPL UPDATE'}
                        badge={`TPL ${settings?.season_year || 2026}`}
                      />
                    )}
                  </div>
                  <div style={{ padding: '0.85rem 0.95rem', display: 'flex', flexDirection: 'column', gap: '0.35rem', flex: 1 }}>
                    <div style={{ fontWeight: 700, fontSize: '0.9rem', lineHeight: 1.35, color: 'var(--navy-900)' }}>
                      {article.title}
                    </div>
                    <div style={{ marginTop: 'auto', paddingTop: '0.3rem', fontSize: '0.73rem', color: 'var(--slate-400)' }}>
                      {formatDate(article.published_at)} • {article.category}
                    </div>
                  </div>
                </Link>
              );
            })}
          </div>
        ) : (
          <EmptyState icon={Newspaper} title="No News Articles Published" description="Tournament updates and match reports will appear here." />
        )}
      </section>

      {/* 3. TPL Season 2 Registration & Official Announcement Notice */}
      <section className="container page-section-sm">
        <div
          className="tpl-card tpl-card-gold"
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            flexWrap: 'wrap',
            gap: '1rem',
          }}
        >
          <div style={{ maxWidth: '64ch' }}>
            <div className="section-eyebrow">Official Release • 17-12-2026</div>
            <h3 style={{ margin: '0.2rem 0 0.35rem', fontSize: '1.25rem', color: 'var(--navy-900)' }}>
              Official Announcement Regarding TPL Season 2 Registrations
            </h3>
            <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--slate-400)', lineHeight: 1.55 }}>
              Franchise Registration, Players Registration, and Franchise Agreements for Tirupati Premier League Season 2 will commence soon. Official Contact: +91 9100198100.
            </p>
          </div>
          <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap', flexShrink: 0 }}>
            <button
              type="button"
              className="btn btn-gold btn-sm"
              style={{ borderRadius: '999px' }}
              onClick={() =>
                setLightboxPhoto({
                  src: SEASON2_ANNOUNCEMENT_POSTER,
                  title: 'TPL Season 2 Official Announcement Letter (17-12-2026)',
                })
              }
            >
              View Official Letter
            </button>
            <Link to="/register" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
              Season 2 Info <ArrowRight size={14} />
            </Link>
            <Link to="/contact" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
              Contact Organiser
            </Link>
          </div>
        </div>
      </section>

      {/* 4. Featured Teams (10 Franchises with Team-Color Accent Glow) */}
      <section className="container page-section">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">10 TPL Franchises</div>
            <h2 className="section-title">Teams</h2>
          </div>
          <Link to="/teams" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
            View All <ArrowRight size={15} />
          </Link>
        </div>
        {loading ? (
          <CardSkeleton count={4} />
        ) : data.teams.length > 0 ? (
          <div className="grid grid-5">
            {data.teams.slice(0, 10).map((team) => (
              <Link
                key={team.id}
                to={`/teams/${team.slug}`}
                className="tpl-card tpl-card-hover"
                style={{
                  textAlign: 'center',
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  height: '100%',
                  gap: '0.45rem',
                  padding: '0.9rem 0.65rem',
                  background: `linear-gradient(180deg, #eef4ff 0%, #ffffff 100%)`,
                  borderTop: `3px solid ${team.primary_color || '#1d4ed8'}`,
                }}
              >
                <TeamEmblem
                  shortCode={team.short_code}
                  primaryColor={team.primary_color}
                  secondaryColor={team.secondary_color}
                  logoUrl={team.logo_url}
                  size={56}
                  name={team.name}
                />
                <div style={{ fontWeight: 700, fontSize: '0.9rem', lineHeight: 1.25 }}>{team.name}</div>
                <span className="badge badge-blue">{team.squad_count || 0} Squad</span>
              </Link>
            ))}
          </div>
        ) : (
          <EmptyState icon={Users} title="Teams Pending Publication" description="Official TPL franchises will appear here once published." />
        )}
      </section>

      {/* 4B. Championship Cup & Official Tournament Schedule */}
      <section className="container page-section-sm">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Official TPL Showcase</div>
            <h2 className="section-title">Champions Trophy & Match Schedule</h2>
          </div>
          <Link to="/gallery" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
            Full Gallery <ArrowRight size={15} />
          </Link>
        </div>
        <div className="grid grid-2">
          <Link to="/gallery" className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', padding: '1rem' }}>
            <div style={{ borderRadius: '12px', overflow: 'hidden', border: '1px solid #dbe6fb', background: '#0b2463', aspectRatio: '16 / 10' }}>
              <img
                src={TPL_TROPHY_IMAGE}
                alt="Tirupati Premier League Championship Trophy"
                loading="lazy"
                style={{ width: '100%', height: '100%', objectFit: 'cover', objectPosition: 'center 22%', display: 'block' }}
              />
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
              <div>
                <div style={{ fontWeight: 800, fontSize: '1.05rem', color: 'var(--navy-900)' }}>TPL Champions Cup</div>
                <div style={{ fontSize: '0.84rem', color: 'var(--slate-400)' }}>10 franchises competing for the Tirupati Premier League trophy.</div>
              </div>
              <span className="badge badge-gold">Trophy</span>
            </div>
          </Link>

          <Link to="/fixtures" className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', padding: '1rem' }}>
            <div style={{ borderRadius: '12px', overflow: 'hidden', border: '1px solid #dbe6fb', background: '#081b4b', aspectRatio: '16 / 10' }}>
              <img
                src={TPL_SCHEDULE_POSTER_IMAGE}
                alt="Tirupati Premier League Season 1 Match Schedule & Groups"
                loading="lazy"
                style={{ width: '100%', height: '100%', objectFit: 'contain', objectPosition: 'center center', display: 'block' }}
              />
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', flexWrap: 'wrap' }}>
              <div>
                <div style={{ fontWeight: 800, fontSize: '1.05rem', color: 'var(--navy-900)' }}>Group A & Group B Official Schedule</div>
                <div style={{ fontSize: '0.84rem', color: 'var(--slate-400)' }}>League stage Sept 1-10 • Semifinals Sept 11 • Final Sept 12.</div>
              </div>
              <span className="badge badge-blue">Fixtures</span>
            </div>
          </Link>
        </div>
      </section>

      {/* 4C. Tournament Organisers Executive Showcase */}
      {(settings?.about_content?.committee || []).length > 0 && (
        <section className="container page-section-sm">
          <div className="section-header">
            <div>
              <div className="section-eyebrow">Official Leadership</div>
              <h2 className="section-title">Organising Committee</h2>
            </div>
            <Link to="/about" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>About TPL</Link>
          </div>
          <div className={settings.about_content.committee.length <= 2 ? 'grid grid-2' : 'grid grid-3'}>
            {settings.about_content.committee.map((member, idx) => (
              <OrganiserCard key={`${member.name}-${idx}`} member={member} />
            ))}
          </div>
        </section>
      )}

      {/* 5. Upcoming Matches (Full-Width Balanced Row) */}
      <section className="container page-section-sm">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Schedule</div>
            <h2 className="section-title">Upcoming Matches</h2>
          </div>
          <Link to="/fixtures" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>All Fixtures</Link>
        </div>
        {upcomingMatches.length > 0 ? (
          <div className="grid grid-3">
            {upcomingMatches.map((m) => (
              <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />
            ))}
          </div>
        ) : (
          <EmptyState icon={Calendar} title="No Upcoming Matches" description="Upcoming fixtures will be listed here once scheduled." />
        )}
      </section>

      {/* 6. Recent Results (Full-Width Balanced Row) */}
      <section className="container page-section-sm">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Verified Scorecards</div>
            <h2 className="section-title">Recent Results</h2>
          </div>
          <Link to="/matches" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>Match Centre</Link>
        </div>
        {recentResults.length > 0 ? (
          <div className="grid grid-3">
            {recentResults.map((m) => (
              <MatchCard key={m.id} match={m} liveScoringEnabled={settings?.live_scoring_enabled} />
            ))}
          </div>
        ) : (
          <EmptyState icon={Trophy} title="No Completed Matches Yet" description="Verified match results appear here after matches conclude." />
        )}
      </section>

      {/* 6A. Full-Width Points Table (Ranked by Points, Wins & Team Score) */}
      <section className="container page-section">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Team Score, Wins & Losses</div>
            <h2 className="section-title">Points Table</h2>
          </div>
          <Link to="/points-table" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>Full Table</Link>
        </div>
        {data.points.length > 0 ? (
          <PointsTableWidget rows={data.points} />
        ) : (
          <EmptyState icon={Trophy} title="Standings Awaiting Results" description="Points, Won/Lost counts, Team Score, and NRR update automatically from verified matches." />
        )}
      </section>

      {/* 6B. Auction Updates & Direct External Tab */}
      <section className="container page-section-sm">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Published Results</div>
            <h2 className="section-title">Auction Updates</h2>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem', alignItems: 'center' }}>
            <Link to="/auction" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>
              All Sold Players
            </Link>
            <a
              href={NDSPORT_AUCTION_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-gold btn-sm"
              style={{ borderRadius: '999px' }}
            >
              For More Auction Data — Click Here <ExternalLink size={14} />
            </a>
          </div>
        </div>
        {topAuction.length > 0 ? (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
            <div className="grid grid-2" style={{ gap: '0.75rem' }}>
              {topAuction.map((item) => (
                <Link
                  key={item.id}
                  to={`/players/${item.player_id}`}
                  className="tpl-card tpl-card-hover"
                  style={{ padding: '0.85rem 1rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem' }}
                >
                  <div>
                    <div style={{ fontWeight: 700 }}>
                      {item.player?.full_name}
                    </div>
                    <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>
                      {item.playing_category} • {item.team?.name || 'Franchise'}
                    </div>
                  </div>
                  <div style={{ textAlign: 'right' }}>
                    <div className="font-display" style={{ fontSize: '1.2rem', fontWeight: 800, color: 'var(--gold-300)' }}>
                      {formatCurrencyINR(item.sold_price)}
                    </div>
                    <span className="badge badge-green">Sold</span>
                  </div>
                </Link>
              ))}
            </div>
            <a
              href={NDSPORT_AUCTION_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="tpl-card tpl-card-hover"
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: '0.55rem',
                padding: '0.85rem 1rem',
                background: 'linear-gradient(135deg, #1d4ed8, #0b2463)',
                color: '#ffffff',
                fontWeight: 700,
                textAlign: 'center',
              }}
            >
              For More Auction Data — Click Here to View Full Auction Page <ExternalLink size={16} />
            </a>
          </div>
        ) : (
          <EmptyState icon={Gavel} title="Auction Results Pending" description="Published auction signings appear here." />
        )}
      </section>

      {/* 7. Featured Players */}
      <section className="container page-section-sm">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Verified Talent</div>
            <h2 className="section-title">Featured Players</h2>
          </div>
          <Link to="/players" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>Directory</Link>
        </div>
        {featuredPlayers.length > 0 ? (
          <div className="grid grid-4">
            {featuredPlayers.map((p) => <PlayerCard key={p.id} player={p} />)}
          </div>
        ) : (
          <EmptyState icon={ShieldCheck} title="Players Pending Approval" description="Approved and published TPL players will appear here." />
        )}
      </section>

      {/* 8. Official Announcements */}
      {data.announcements.length > 0 && (
        <section className="container page-section-sm">
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '0.85rem', color: 'var(--gold-300)', fontWeight: 700, fontSize: '0.84rem', textTransform: 'uppercase', letterSpacing: '0.1em' }}>
            <Megaphone size={16} /> Official Announcements
          </div>
          <div className="grid grid-3">
            {data.announcements.slice(0, 3).map((ann) => (
              <div key={ann.id} className="tpl-card" style={{ padding: '0.95rem 1.1rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem', marginBottom: '0.3rem' }}>
                  <span className="badge badge-gold">{ann.category}</span>
                  <span style={{ fontSize: '0.74rem', color: 'var(--slate-400)' }}>{formatDate(ann.published_at)}</span>
                </div>
                <h3 style={{ margin: '0.2rem 0', fontSize: '1.06rem' }}>{ann.title}</h3>
                <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--slate-300)' }}>{ann.body}</p>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 9. Sponsors & Partners */}
      <section className="container page-section">
        <div className="section-header">
          <div>
            <div className="section-eyebrow">Official Backing</div>
            <h2 className="section-title">Sponsors & Partners</h2>
          </div>
          <Link to="/sponsors" className="btn btn-outline btn-sm" style={{ borderRadius: '999px' }}>All Sponsors</Link>
        </div>
        {data.sponsors.length > 0 ? (
          <div className="grid grid-5">
            {data.sponsors.map((sp) => (
              <Link
                key={sp.id}
                to="/sponsors"
                className="tpl-card tpl-card-hover"
                style={{ textAlign: 'center', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'space-between', gap: '0.55rem', padding: '0.95rem' }}
              >
                <SponsorLogoBox sponsor={sp} height={74} />
                <div style={{ fontWeight: 700, fontSize: '0.88rem', lineHeight: 1.25 }}>{sp.name}</div>
                <span className="badge badge-gold" style={{ textTransform: 'capitalize' }}>{String(sp.tier).replace('_', ' ')}</span>
              </Link>
            ))}
          </div>
        ) : (
          <div className="tpl-card" style={{ textAlign: 'center', color: 'var(--slate-400)' }}>
            Official TPL sponsor announcements coming soon. <Link to="/contact" style={{ color: 'var(--gold-300)', textDecoration: 'underline' }}>Partner with TPL</Link>.
          </div>
        )}
      </section>

      {lightboxPhoto && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" onClick={() => setLightboxPhoto(null)}>
          <div className="modal-panel" style={{ maxWidth: 920 }} onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem', gap: '0.75rem' }}>
              <h3 style={{ margin: 0 }}>{lightboxPhoto.title}</h3>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setLightboxPhoto(null)} aria-label="Close photo">
                <X size={16} />
              </button>
            </div>
            <img src={lightboxPhoto.src} alt={lightboxPhoto.title} style={{ width: '100%', maxHeight: '75vh', objectFit: 'contain', borderRadius: 'var(--radius-sm)', background: '#0b2463' }} />
          </div>
        </div>
      )}
    </div>
  );
}
