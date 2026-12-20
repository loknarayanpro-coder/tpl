import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { SEASON1_SPONSORS, SEASON1_GALLERY } from '../db/season1Data';
import { slugify } from '../utils/formatters';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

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
  const payload = { ...article, slug: article.slug || slugify(article.title) };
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
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (item.id) {
      db.announcements = db.announcements.map((a) => (a.id === item.id ? { ...a, ...item } : a));
    } else {
      db.announcements.unshift({ ...item, id: `an-${Date.now()}`, published_at: new Date().toISOString() });
    }
    saveDemoDb(db);
    invalidateCache('content:');
    return item;
  }
  if (item.id) {
    const { id, ...clean } = item;
    const { data, error } = await supabase.from('announcements').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('content:');
    return data;
  }
  const { data, error } = await supabase.from('announcements').insert(item).select().single();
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
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.gallery.unshift({ ...item, id: `g-${Date.now()}` });
    saveDemoDb(db);
    invalidateCache('content:');
    return item;
  }
  const { data, error } = await supabase.from('gallery').insert(item).select().single();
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
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    if (item.id) {
      db.sponsors = db.sponsors.map((s) => (s.id === item.id ? { ...s, ...item } : s));
    } else {
      db.sponsors.push({ ...item, id: `sp-${Date.now()}` });
    }
    saveDemoDb(db);
    invalidateCache('content:');
    return item;
  }
  if (item.id) {
    const { id, ...clean } = item;
    const { data, error } = await supabase.from('sponsors').update(clean).eq('id', id).select().single();
    if (error) throw error;
    invalidateCache('content:');
    return data;
  }
  const { data, error } = await supabase.from('sponsors').insert(item).select().single();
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

export async function submitContactMessage(msg) {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) {
      throw new Error('Supabase is not configured. Configure .env or enable Demo Preview Mode.');
    }
    const db = getDemoDb();
    db.contact_messages.unshift({ ...msg, id: `msg-${Date.now()}`, status: 'new', created_at: new Date().toISOString() });
    saveDemoDb(db);
    return true;
  }
  const { error } = await supabase.from('contact_messages').insert({
    name: msg.name.trim(),
    email: msg.email.trim(),
    phone: msg.phone?.trim() || null,
    subject: msg.subject.trim(),
    message: msg.message.trim(),
  });
  if (error) throw error;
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
