import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { SEASON1_SPONSORS, SEASON1_GALLERY } from '../db/season1Data';
import { slugify } from '../utils/formatters';
import { cachedFetch, invalidateCache } from '../utils/fastCache';
import { sanitizeTextInput, sanitizeEmail, sanitizeExternalUrl, sanitizeMediaUrl, getSafeVideoEmbedUrl } from '../utils/validators';

function normalizeSeason2RegCopy(text) {
  if (typeof text !== 'string') return text;
  return text
    .replace(/Registrations are temporarily closed for Season 2 and will unlock soon\./gi, 'Registration for Season 2 has not opened yet.')
    .replace(/Registrations are temporarily closed for Season 2/gi, 'Registration for Season 2 has not opened yet')
    .replace(/Season 2 Player Registrations — Unlocking Soon/gi, 'Season 2 Player Registrations — Opening Soon');
}

function normalizeNewsArticle(row) {
  if (!row) return row;
  return {
    ...row,
    title: normalizeSeason2RegCopy(row.title),
    excerpt: normalizeSeason2RegCopy(row.excerpt),
    content: normalizeSeason2RegCopy(row.content),
  };
}

export async function getNews({ includeUnpublished = false } = {}) {
  return cachedFetch(`content:news:${includeUnpublished}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const list = getDemoDb().news;
      return includeUnpublished ? list : list.filter((n) => n.is_published);
    }
    let q = supabase.from('news').select('*').order('published_at', { ascending: false });
    if (!includeUnpublished) q = q.eq('is_published', true);
    const { data, error } = await q;
    if (error) throw error;
    return (data || []).map(normalizeNewsArticle);
  });
}

export async function getNewsBySlug(slug) {
  return cachedFetch(`content:news-slug:${slug}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return null;
      return getDemoDb().news.find((n) => n.slug === slug) || null;
    }
    const { data, error } = await supabase.from('news').select('*').eq('slug', slug).maybeSingle();
    if (error) throw error;
    return normalizeNewsArticle(data);
  });
}

export async function saveNews(article) {
  const title = sanitizeTextInput(article.title, 200);
  const content = sanitizeTextInput(article.content, 10000, { multiline: true });
  if (!title || !content) throw new Error('Headline and article content are required.');
  const payload = {
    ...article,
    title,
    slug: article.slug ? slugify(article.slug) : slugify(title),
    excerpt: sanitizeTextInput(article.excerpt, 400),
    content,
    author_name: sanitizeTextInput(article.author_name || 'TPL Media Desk', 120) || 'TPL Media Desk',
    image_url: article.image_url ? (sanitizeMediaUrl(article.image_url) || null) : null,
  };
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (payload.id) {
      db.news = db.news.map((n) => (n.id === payload.id ? { ...n, ...payload } : n));
    } else {
      db.news.unshift({ ...payload, id: `n-${Date.now()}`, published_at: new Date().toISOString() });
    }
    saveDemoDb(db);
    invalidateCache('content:');
    return payload;
  }
  if (payload.id) {
    const { id, ...clean } = payload;
    const { data, error } = await supabase.from('news').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('content:');
    return data;
  }
  const { data, error } = await supabase.from('news').insert(payload).select().single();
  if (error) throw error;
  invalidateCache('content:');
  return data;
}

export async function deleteNews(id) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.news = db.news.filter((n) => n.id !== id);
    saveDemoDb(db);
    invalidateCache('content:');
    return;
  }
  const { error } = await supabase.from('news').delete().eq('id', id);
  if (error) throw error;
  invalidateCache('content:');
}

export async function getAnnouncements({ includeUnpublished = false } = {}) {
  return cachedFetch(`content:announcements:${includeUnpublished}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const list = getDemoDb().announcements;
      return includeUnpublished ? list : list.filter((a) => a.is_published);
    }
    let q = supabase.from('announcements').select('*').order('is_pinned', { ascending: false }).order('published_at', { ascending: false });
    if (!includeUnpublished) q = q.eq('is_published', true);
    const { data, error } = await q;
    if (error) throw error;
    return (data || []).map((a) => ({
      ...a,
      title: normalizeSeason2RegCopy(a.title),
      body: normalizeSeason2RegCopy(a.body),
    }));
  });
}

export async function saveAnnouncement(item) {
  const title = sanitizeTextInput(item.title, 200);
  const body = sanitizeTextInput(item.body, 4000, { multiline: true });
  if (!title || !body) throw new Error('Announcement title and body are required.');
  const cleanItem = { ...item, title, body };
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (cleanItem.id) {
      db.announcements = db.announcements.map((a) => (a.id === cleanItem.id ? { ...a, ...cleanItem } : a));
    } else {
      db.announcements.unshift({ ...cleanItem, id: `an-${Date.now()}`, published_at: new Date().toISOString() });
    }
    saveDemoDb(db);
    invalidateCache('content:');
    return cleanItem;
  }
  if (cleanItem.id) {
    const { id, ...clean } = cleanItem;
    const { data, error } = await supabase.from('announcements').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('content:');
    return data;
  }
  const { data, error } = await supabase.from('announcements').insert(cleanItem).select().single();
  if (error) throw error;
  invalidateCache('content:');
  return data;
}

export async function deleteAnnouncement(id) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.announcements = db.announcements.filter((a) => a.id !== id);
    saveDemoDb(db);
    invalidateCache('content:');
    return;
  }
  const { error } = await supabase.from('announcements').delete().eq('id', id);
  if (error) throw error;
  invalidateCache('content:');
}

export async function getGallery({ includeUnpublished = false } = {}) {
  return cachedFetch(`content:gallery:${includeUnpublished}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const list = getDemoDb().gallery;
      return includeUnpublished ? list : list.filter((g) => g.is_published);
    }
    let q = supabase.from('gallery').select('*').order('sort_order').order('created_at', { ascending: false });
    if (!includeUnpublished) q = q.eq('is_published', true);
    const { data, error } = await q;
    if (error) throw error;
    const rows = (data || []).filter((r) => r.media_url !== '/images/season2-teaser.jpg');
    if (!includeUnpublished) {
      const existingUrls = new Set(rows.map((r) => r.media_url));
      const missing = SEASON1_GALLERY.filter((g) => !existingUrls.has(g.media_url));
      return rows.length === 0 ? SEASON1_GALLERY : [...missing, ...rows];
    }
    return rows;
  });
}

export async function saveGalleryItem(item) {
  const title = sanitizeTextInput(item.title, 180);
  if (!title) throw new Error('Gallery title is required.');
  const mediaUrl = item.media_type === 'video'
    ? (getSafeVideoEmbedUrl(item.media_url) || sanitizeExternalUrl(item.media_url))
    : sanitizeMediaUrl(item.media_url);
  if (!mediaUrl) throw new Error('Please provide a valid photo or YouTube/Vimeo video URL.');
  const cleanItem = {
    ...item,
    title,
    media_url: mediaUrl,
    caption: sanitizeTextInput(item.caption, 400),
  };
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.gallery.unshift({ ...cleanItem, id: `g-${Date.now()}` });
    saveDemoDb(db);
    invalidateCache('content:');
    return cleanItem;
  }
  const { data, error } = await supabase.from('gallery').insert(cleanItem).select().single();
  if (error) throw error;
  invalidateCache('content:');
  return data;
}

export async function deleteGalleryItem(id) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.gallery = db.gallery.filter((g) => g.id !== id);
    saveDemoDb(db);
    invalidateCache('content:');
    return;
  }
  const { error } = await supabase.from('gallery').delete().eq('id', id);
  if (error) throw error;
  invalidateCache('content:');
}

export async function getSponsors({ includeInactive = false } = {}) {
  return cachedFetch(`content:sponsors:${includeInactive}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const list = getDemoDb().sponsors;
      return includeInactive ? list : list.filter((s) => s.is_active);
    }
    let q = supabase.from('sponsors').select('*').order('sort_order');
    if (!includeInactive) q = q.eq('is_active', true);
    const { data, error } = await q;
    if (error) throw error;
    if (!includeInactive && (!data || data.length === 0)) {
      return SEASON1_SPONSORS;
    }
    const byName = new Map(SEASON1_SPONSORS.map((s) => [s.name.toLowerCase(), s]));
    return (data || []).map((sp) => {
      const match = byName.get(String(sp.name || '').toLowerCase());
      return {
        ...sp,
        logo_url: sp.logo_url || match?.logo_url || '',
        bg_tone: sp.bg_tone || match?.bg_tone || 'light',
      };
    });
  });
}

export async function saveSponsor(item) {
  const name = sanitizeTextInput(item.name, 160);
  if (!name) throw new Error('Sponsor name is required.');
  const cleanItem = {
    ...item,
    name,
    description: sanitizeTextInput(item.description, 500),
    website_url: item.website_url ? (sanitizeExternalUrl(item.website_url) || null) : null,
    logo_url: item.logo_url ? (sanitizeMediaUrl(item.logo_url) || null) : null,
  };
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (cleanItem.id) {
      db.sponsors = db.sponsors.map((s) => (s.id === cleanItem.id ? { ...s, ...cleanItem } : s));
    } else {
      db.sponsors.push({ ...cleanItem, id: `sp-${Date.now()}` });
    }
    saveDemoDb(db);
    invalidateCache('content:');
    return cleanItem;
  }
  if (cleanItem.id) {
    const { id, ...clean } = cleanItem;
    const { data, error } = await supabase.from('sponsors').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('content:');
    return data;
  }
  const { data, error } = await supabase.from('sponsors').insert(cleanItem).select().single();
  if (error) throw error;
  invalidateCache('content:');
  return data;
}

export async function deleteSponsor(id) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.sponsors = db.sponsors.filter((s) => s.id !== id);
    saveDemoDb(db);
    invalidateCache('content:');
    return;
  }
  const { error } = await supabase.from('sponsors').delete().eq('id', id);
  if (error) throw error;
  invalidateCache('content:');
}

const CONTACT_COOLDOWN_KEY = 'tpl_last_contact_submit';

export async function submitContactMessage(msg) {
  try {
    const last = Number(localStorage.getItem(CONTACT_COOLDOWN_KEY) || 0);
    if (Date.now() - last < 30000) {
      throw new Error('Please wait 30 seconds before sending another message.');
    }
  } catch (err) {
    if (err.message.includes('Please wait')) throw err;
  }

  const cleanMsg = {
    name: sanitizeTextInput(msg.name, 120),
    email: sanitizeEmail(msg.email),
    phone: sanitizeTextInput(msg.phone, 30) || null,
    subject: sanitizeTextInput(msg.subject, 160),
    message: sanitizeTextInput(msg.message, 3000, { multiline: true }),
  };
  if (!cleanMsg.email) throw new Error('Please enter a valid email address.');

  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) {
      throw new Error('Supabase is not configured. Configure .env or enable Demo Preview Mode.');
    }
    const db = getDemoDb();
    db.contact_messages.unshift({ ...cleanMsg, id: `msg-${Date.now()}`, status: 'new', created_at: new Date().toISOString() });
    saveDemoDb(db);
    try { localStorage.setItem(CONTACT_COOLDOWN_KEY, String(Date.now())); } catch { /* ignore */ }
    return true;
  }
  const { error } = await supabase.from('contact_messages').insert(cleanMsg);
  if (error) throw error;
  try { localStorage.setItem(CONTACT_COOLDOWN_KEY, String(Date.now())); } catch { /* ignore */ }
  return true;
}

export async function getContactMessages() {
  if (!isSupabaseConfigured || !supabase) {
    return isDemoModeActive() ? getDemoDb().contact_messages : [];
  }
  const { data, error } = await supabase.from('contact_messages').select('*').order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function updateContactMessageStatus(id, status, adminNotes) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.contact_messages = db.contact_messages.map((m) => (m.id === id ? { ...m, status, admin_notes: adminNotes } : m));
    saveDemoDb(db);
    return;
  }
  const { error } = await supabase.from('contact_messages').update({ status, admin_notes: adminNotes }).eq('id', id);
  if (error) throw error;
}
