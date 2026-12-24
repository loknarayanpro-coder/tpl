import React, { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { PageSkeleton } from '../components/common/LoadingSkeleton';
import { EmptyState } from '../components/common/EmptyState';
import { getNewsBySlug } from '../services/contentService';
import { formatDate } from '../utils/formatters';
import { sanitizeMediaUrl } from '../utils/validators';

export function NewsDetailPage() {
  const { slug } = useParams();
  const [article, setArticle] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    setLoading(true);
    getNewsBySlug(slug)
      .then(setArticle)
      .catch(() => setArticle(null))
      .finally(() => setLoading(false));
  }, [slug]);

  usePageMeta(article?.title || 'News Article', article?.excerpt || 'TPL News Report');

  if (loading) return <div className="container page-section"><PageSkeleton /></div>;

  if (!article) {
    return (
      <div className="container page-section">
        <EmptyState title="Article Not Found" action={<Link to="/news" className="btn btn-gold btn-sm">Back to News</Link>} />
      </div>
    );
  }

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'News', to: '/news' }, { label: article.title }]} />
          <span className="badge badge-gold">{article.category}</span>
          <h1>{article.title}</h1>
          <div style={{ color: 'var(--slate-300)', fontSize: '0.88rem' }}>
            Published {formatDate(article.published_at)} • By {article.author_name}
          </div>
        </div>
      </section>

      <section className="container page-section">
        <article className="tpl-card" style={{ maxWidth: 860, margin: '0 auto' }}>
          {sanitizeMediaUrl(article.image_url) && (
            <img src={sanitizeMediaUrl(article.image_url)} alt={article.title} style={{ width: '100%', maxHeight: 420, objectFit: 'cover', borderRadius: 'var(--radius-md)', marginBottom: '1.5rem' }} />
          )}
          <div style={{ whiteSpace: 'pre-line', color: 'var(--slate-200)', fontSize: '1.02rem', lineHeight: 1.8 }}>
            {article.content}
          </div>
          <div style={{ marginTop: '2rem', borderTop: '1px solid rgba(255,255,255,0.08)', paddingTop: '1rem' }}>
            <Link to="/news" className="btn btn-outline btn-sm"><ArrowLeft size={15} /> Back to News</Link>
          </div>
        </article>
      </section>
    </div>
  );
}
