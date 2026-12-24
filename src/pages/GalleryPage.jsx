import React, { useEffect, useState } from 'react';
import { Image as ImageIcon, X, Play } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { CardSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getGallery } from '../services/contentService';
import { getSafeVideoEmbedUrl, sanitizeMediaUrl } from '../utils/validators';
import { YOUTUBE_URL, INSTAGRAM_URL } from '../db/season1Data';
import { SocialBadgeIcon } from '../components/common/SocialIcons';

const GALLERY_CATS = ['All', 'Tournament', 'Teams', 'Players', 'Auction', 'Matches', 'Awards'];

export function GalleryPage() {
  usePageMeta('Photo & Video Gallery', 'Official Tirupati Premier League photos and match highlight videos.');
  const [items, setItems] = useState([]);
  const [category, setCategory] = useState('All');
  const [loading, setLoading] = useState(true);
  const [lightbox, setLightbox] = useState(null);

  useEffect(() => {
    getGallery()
      .then(setItems)
      .catch(() => setItems([]))
      .finally(() => setLoading(false));
  }, []);

  const filtered = items.filter((g) => category === 'All' || g.category === category);

  return (
    <div>
      <section className="page-banner">
        <div className="container" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <Breadcrumbs items={[{ label: 'Photo & Video Gallery' }]} />
            <h1>Photo & Video Gallery</h1>
            <p style={{ color: 'var(--slate-300)', margin: 0 }}>
              Explore official tournament, franchise, auction, and match-day moments.
            </p>
          </div>
          <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap' }}>
            <a
              href={YOUTUBE_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-sm"
              style={{ background: '#ffffff', color: '#0b2463', borderRadius: '999px', fontWeight: 700, border: '1px solid #bfdbfe', gap: '0.4rem' }}
            >
              <SocialBadgeIcon network="youtube" size={15} /> Follow on YouTube
            </a>
            <a
              href={INSTAGRAM_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-sm"
              style={{ background: '#ffffff', color: '#0b2463', borderRadius: '999px', fontWeight: 700, border: '1px solid #bfdbfe', gap: '0.4rem' }}
            >
              <SocialBadgeIcon network="instagram" size={15} /> Follow on Instagram
            </a>
          </div>
        </div>
      </section>

      <section className="container page-section">
        <div className="tabs-row">
          {GALLERY_CATS.map((c) => (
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
              const embedUrl = item.media_type === 'video' ? getSafeVideoEmbedUrl(item.media_url) : null;
              const safeImageUrl = item.media_type === 'image' ? sanitizeMediaUrl(item.media_url) : '';
              return (
                <div key={item.id} className="tpl-card tpl-card-hover" style={{ display: 'flex', flexDirection: 'column', gap: '0.6rem' }}>
                  {item.media_type === 'video' && embedUrl ? (
                    <div style={{ position: 'relative', paddingTop: '56.25%', borderRadius: 'var(--radius-sm)', overflow: 'hidden', background: '#000' }}>
                      <iframe
                        src={embedUrl}
                        title={item.title}
                        allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
                        allowFullScreen
                        style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', border: 0 }}
                      />
                    </div>
                  ) : safeImageUrl ? (
                    <button
                      type="button"
                      onClick={() => setLightbox({ ...item, media_url: safeImageUrl })}
                      style={{ border: 0, padding: 0, background: 'none', cursor: 'pointer', borderRadius: 'var(--radius-sm)', overflow: 'hidden' }}
                    >
                      <img
                        src={safeImageUrl}
                        alt={item.title}
                        style={{
                          width: '100%',
                          height: 210,
                          objectFit: item.category === 'Teams' ? 'contain' : 'cover',
                          background: item.category === 'Teams' ? '#0b2463' : 'transparent',
                        }}
                        loading="lazy"
                      />
                    </button>
                  ) : (
                    <div style={{ height: 180, borderRadius: 'var(--radius-sm)', background: 'linear-gradient(135deg, #1d4ed8, #0b2463)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#ffffff' }}>
                      {item.media_type === 'video' ? <Play size={36} /> : <ImageIcon size={36} />}
                    </div>
                  )}
                  <span className="badge badge-gold" style={{ alignSelf: 'flex-start' }}>{item.category}</span>
                  <h3 style={{ margin: 0, fontSize: '1.15rem' }}>{item.title}</h3>
                  {item.caption && <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--slate-400)' }}>{item.caption}</p>}
                </div>
              );
            })}
          </div>
        ) : (
          <EmptyState icon={ImageIcon} title="Gallery Empty" description="Published tournament photos and videos will appear in this category." />
        )}
      </section>

      {lightbox && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" onClick={() => setLightbox(null)}>
          <div className="modal-panel" style={{ maxWidth: 920 }} onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem' }}>
              <h3 style={{ margin: 0 }}>{lightbox.title}</h3>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setLightbox(null)} aria-label="Close lightbox">
                <X size={16} />
              </button>
            </div>
            <img src={lightbox.media_url} alt={lightbox.title} style={{ width: '100%', maxHeight: '72vh', objectFit: 'contain', borderRadius: 'var(--radius-sm)' }} />
            {lightbox.caption && <p style={{ color: 'var(--slate-300)', marginTop: '0.75rem', marginBottom: 0 }}>{lightbox.caption}</p>}
          </div>
        </div>
      )}
    </div>
  );
}
