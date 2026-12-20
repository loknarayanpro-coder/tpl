import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { validateFile, MAX_IMAGE_BYTES, MAX_DOC_BYTES } from '../utils/validators';

const FIVE_MB_BUCKETS = new Set(['player-photos', 'team-assets', 'news-media', 'sponsor-logos']);

export function getPublicStorageUrl(bucket, path) {
  if (!path) return '';
  if (path.startsWith('http://') || path.startsWith('https://') || path.startsWith('data:')) {
    return path;
  }
  if (!isSupabaseConfigured || !supabase) return '';
  const { data } = supabase.storage.from(bucket).getPublicUrl(path);
  return data?.publicUrl || '';
}

export async function getSignedStorageUrl(bucket, path, expiresIn = 300) {
  if (!path || !isSupabaseConfigured || !supabase) return '';
  const { data, error } = await supabase.storage.from(bucket).createSignedUrl(path, expiresIn);
  if (error) throw error;
  return data?.signedUrl || '';
}

export async function uploadFileToBucket(bucket, file, prefix = 'uploads', { allowPdf = false } = {}) {
  const maxBytes = FIVE_MB_BUCKETS.has(bucket) ? MAX_IMAGE_BYTES : MAX_DOC_BYTES;
  const check = validateFile(file, { allowPdf, maxBytes });
  if (!check.valid) throw new Error(check.error);

  if (!isSupabaseConfigured || !supabase) {
    // In demo preview mode, convert small preview image to data URL or return mock path
    return new Promise((resolve) => {
      const reader = new FileReader();
      reader.onload = () => resolve({ path: `demo/${prefix}/${file.name}`, previewUrl: String(reader.result || '') });
      reader.onerror = () => resolve({ path: `demo/${prefix}/${file.name}`, previewUrl: '' });
      reader.readAsDataURL(file);
    });
  }

  const ext = (file.name.split('.').pop() || 'bin').toLowerCase().replace(/[^a-z0-9]/g, '');
  const randomId = crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
  const path = `${prefix}/${randomId}.${ext}`;

  const { error } = await supabase.storage.from(bucket).upload(path, file, {
    cacheControl: '3600',
    upsert: false,
    contentType: file.type,
  });
  if (error) throw error;

  return {
    path,
    previewUrl: bucket === 'player-certificates' ? '' : getPublicStorageUrl(bucket, path),
  };
}
