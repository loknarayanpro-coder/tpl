import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Newspaper, Megaphone } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getNews, getAnnouncements } from '../services/contentService';
import { OfficialAnnouncementLetter } from '../components/common/OfficialAnnouncementLetter';
import { formatDate } from '../utils/formatters';
import { sanitizeMediaUrl } from '../utils/validators';

const CATEGORIES = ['All', 'Tournament', 'Registration', 'Auction', 'Team', 'Match Report', 'Player Achievement'];

export function NewsPage() {
  usePageMeta('News & Announcements', 'Official Tirupati Premier League news, announcements, match reports, and auction updates.');
  const [news, setNews] = useState([]);
  const [announcements, setAnnouncements] = useState([]);
  const [category, setCategory] = useState('All');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([getNews(), getAnnouncements()])
      .then(([n, a]) => {
        setNews(n);
        setAnnouncements(a);
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const filtered = news.filter((n) => category === 'All' || n.category === category);

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'News & Announcements' }]} />
          <h1>News & Announcements</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Official tournament bulletins, registration notices, auction news, and match reports.
          </p>
        </div>
      </section>

      <section className="container page-section" style={{ display: 'flex', flexDirection: 'column', gap: '2rem' }}>
        <div>
          <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '0.85rem' }}>
            <Megaphone size={20} color="var(--gold-400)" /> Season 2 Official Announcement Letter
          </h2>
          <OfficialAnnouncementLetter />
        </div>

        {announcements.length > 0 && (
          <div>
            <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginBottom: '0.85rem' }}>
              <Megaphone size={20} color="var(--gold-400)" /> Official Bulletins
            </h2>
            <div className="grid grid-2">
              {announcements.map((a) => (
                <div key={a.id} className="tpl-card tpl-card-gold">
                  <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.35rem' }}>
                    <span className="badge badge-gold">{a.category}</span>
                    <span style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{formatDate(a.published_at)}</span>
                  </div>
                  <h3 style={{ margin: '0.25rem 0' }}>{a.title}</h3>
                  <p style={{ margin: 0, color: 'var(--slate-300)', fontSize: '0.9rem' }}>{a.body}</p>
                </div>
              ))}
            </div>
          </div>
        )}

        <div>
          <div className="tabs-row">
            {CATEGORIES.map((c) => (
              <button key={c} type="button" className={`tab-btn ${category === c ? 'active' : ''}`} onClick={() => setCategory(c)}>
                {c}
              </button>
            ))}
          </div>

          {loading ? (
            <CardSkeleton count={6} />
          ) : filtered.length > 0 ? (
            <div className="grid grid-3">
              {filtered.map((item) => {
                const safeImg = sanitizeMediaUrl(item.image_url);
                return (
                <Link key={item.id} to={`/news/${item.slug}`} className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.6rem' }}>
                  {safeImg && (
                    <img src={safeImg} alt={item.title} style={{ width: '100%', height: 170, objectFit: 'cover', borderRadius: 'var(--radius-sm)' }} loading="lazy" />
                  )}
                  <span className="badge badge-blue" style={{ alignSelf: 'flex-start' }}>{item.category}</span>
                  <h3 style={{ margin: '0.15rem 0', fontSize: '1.25rem' }}>{item.title}</h3>
                  <p style={{ margin: 0, color: 'var(--slate-300)', fontSize: '0.86rem' }}>{item.excerpt || item.content?.slice(0, 120)}</p>
                  <div style={{ marginTop: 'auto', fontSize: '0.76rem', color: 'var(--slate-400)', paddingTop: '0.5rem' }}>
                    {formatDate(item.published_at)} • {item.author_name}
                  </div>
                </Link>
                );
              })}
            </div>
          ) : (
            <EmptyState icon={Newspaper} title="No Articles Published" description="Official news articles in this category will appear here." />
          )}
        </div>
      </section>
    </div>
  );
}
