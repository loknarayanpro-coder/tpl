import { useEffect } from 'react';

export const SITE_ORIGIN = 'https://tirupatipremierleague.com';
const SITE_NAME = 'Tirupati Premier League (TPL)';
const DEFAULT_OG_IMAGE = `${SITE_ORIGIN}/tpl-logo.jpg`;

function upsertMeta(attrName, attrValue, content) {
  let tag = document.head.querySelector(`meta[${attrName}="${attrValue}"]`);
  if (!tag) {
    tag = document.createElement('meta');
    tag.setAttribute(attrName, attrValue);
    document.head.appendChild(tag);
  }
  tag.setAttribute('content', content);
}

function upsertCanonical(href) {
  let link = document.head.querySelector('link[rel="canonical"]');
  if (!link) {
    link = document.createElement('link');
    link.setAttribute('rel', 'canonical');
    document.head.appendChild(link);
  }
  link.setAttribute('href', href);
}

function normalizePathname(rawPath = '/') {
  if (!rawPath || rawPath === '/') return '/';
  const clean = rawPath.replace(/\/+$/, '');
  return clean || '/';
}

export function usePageMeta(title, description, options = {}) {
  const { noIndex = false, canonicalPath, ogType = 'website' } = options;

  useEffect(() => {
    const fullTitle = title
      ? `${title} | ${SITE_NAME}`
      : `${SITE_NAME} — Mana District • Mana Team • Mana Match`;
    document.title = fullTitle;

    const pathname = normalizePathname(
      canonicalPath || (typeof window !== 'undefined' ? window.location.pathname : '/')
    );
    const canonicalUrl = `${SITE_ORIGIN}${pathname}`;
    const isRestrictedRoute =
      noIndex ||
      pathname === '/admin' ||
      pathname.startsWith('/admin/') ||
      pathname === '/login' ||
      pathname === '/register/status' ||
      pathname === '/track-application';

    upsertCanonical(canonicalUrl);
    upsertMeta('name', 'robots', isRestrictedRoute ? 'noindex, nofollow' : 'index, follow');

    if (description) {
      upsertMeta('name', 'description', description);
      upsertMeta('property', 'og:description', description);
      upsertMeta('name', 'twitter:description', description);
    }

    upsertMeta('property', 'og:title', fullTitle);
    upsertMeta('property', 'og:url', canonicalUrl);
    upsertMeta('property', 'og:type', ogType);
    upsertMeta('property', 'og:site_name', SITE_NAME);
    upsertMeta('property', 'og:image', DEFAULT_OG_IMAGE);
    upsertMeta('name', 'twitter:card', 'summary_large_image');
    upsertMeta('name', 'twitter:title', fullTitle);
    upsertMeta('name', 'twitter:image', DEFAULT_OG_IMAGE);
  }, [title, description, noIndex, canonicalPath, ogType]);
}
