/**
 * Input & file upload validation, age computation, and URL sanitization.
 */

export const ALLOWED_IMAGE_MIME = ['image/jpeg', 'image/png', 'image/webp'];
export const ALLOWED_DOC_MIME = ['image/jpeg', 'image/png', 'application/pdf'];
export const MAX_IMAGE_BYTES = 5 * 1024 * 1024; // 5 MB
export const MAX_DOC_BYTES = 10 * 1024 * 1024; // 10 MB

export function calculateAge(dobString) {
  if (!dobString) return null;
  const dob = new Date(dobString);
  if (Number.isNaN(dob.getTime())) return null;
  const today = new Date();
  let age = today.getFullYear() - dob.getFullYear();
  const m = today.getMonth() - dob.getMonth();
  if (m < 0 || (m === 0 && today.getDate() < dob.getDate())) {
    age -= 1;
  }
  return age;
}

export function validateFile(file, { allowPdf = false, maxBytes } = {}) {
  if (!file) return { valid: true };
  const allowed = allowPdf ? ALLOWED_DOC_MIME : ALLOWED_IMAGE_MIME;
  if (!allowed.includes(file.type)) {
    return {
      valid: false,
      error: allowPdf
        ? 'Unsupported file type. Allowed: JPG, JPEG, PNG, PDF.'
        : 'Unsupported image type. Allowed: JPG, JPEG, PNG, WEBP.',
    };
  }
  const effectiveMaxBytes = maxBytes ?? (allowPdf ? MAX_DOC_BYTES : MAX_IMAGE_BYTES);
  if (file.size > effectiveMaxBytes) {
    return {
      valid: false,
      error: `File size exceeds ${(effectiveMaxBytes / (1024 * 1024)).toFixed(0)} MB limit.`,
    };
  }
  return { valid: true };
}

export function validateRegistrationForm(data) {
  const errors = {};
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  const mobileDigits = String(data.mobile || '').replace(/\D/g, '');

  if (!data.full_name || data.full_name.trim().length < 2) {
    errors.full_name = 'Full name is required (at least 2 characters).';
  }
  const age = calculateAge(data.dob);
  if (age === null || age < 10 || age > 65) {
    errors.dob = 'Enter a valid date of birth (age 10 to 65).';
  }
  if (!['Male', 'Female', 'Other'].includes(data.gender)) {
    errors.gender = 'Please select gender.';
  }
  if (mobileDigits.length < 10 || mobileDigits.length > 15) {
    errors.mobile = 'Enter a valid 10-digit mobile number.';
  }
  if (!emailRegex.test(String(data.email || '').trim())) {
    errors.email = 'Enter a valid email address.';
  }
  if (!data.city?.trim()) errors.city = 'City is required.';
  if (!data.district?.trim()) errors.district = 'District is required.';
  if (!data.state?.trim()) errors.state = 'State is required.';

  if (!['Batsman', 'Bowler', 'All-rounder', 'Wicketkeeper'].includes(data.playing_role)) {
    errors.playing_role = 'Select your playing role.';
  }
  if (!['Right hand', 'Left hand'].includes(data.batting_style)) {
    errors.batting_style = 'Select batting style.';
  }
  if (!data.bowling_style) {
    errors.bowling_style = 'Select bowling style.';
  }
  const exp = Number(data.years_experience);
  if (Number.isNaN(exp) || exp < 0 || exp > 50) {
    errors.years_experience = 'Years of experience must be between 0 and 50.';
  }

  if (!data.declaration_accepted) {
    errors.declaration_accepted = 'You must confirm accuracy and accept registration terms.';
  }
  if (age !== null && age < 18 && !data.guardian_consent) {
    errors.guardian_consent = 'Guardian consent is mandatory for applicants under 18.';
  }

  return {
    valid: Object.keys(errors).length === 0,
    errors,
    age,
  };
}

export function sanitizeTextInput(value, maxLength = 500, { multiline = false } = {}) {
  const raw = String(value ?? '');
  let cleaned = '';
  for (let i = 0; i < raw.length; i += 1) {
    const code = raw.charCodeAt(i);
    if (code === 127 || (code < 32 && !(multiline && (code === 10 || code === 13 || code === 9)))) {
      continue;
    }
    cleaned += raw[i];
  }
  return cleaned.trim().slice(0, maxLength);
}

export function sanitizeEmail(email) {
  const cleaned = sanitizeTextInput(email, 180).toLowerCase();
  if (!cleaned || /[?&#\s]/.test(cleaned)) return '';
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleaned) ? cleaned : '';
}

export function validateContactForm(data) {
  const errors = {};
  const name = sanitizeTextInput(data.name, 120);
  const email = sanitizeEmail(data.email);
  const subject = sanitizeTextInput(data.subject, 160);
  const message = sanitizeTextInput(data.message, 3000, { multiline: true });

  if (!name || name.length < 2) errors.name = 'Name is required (2-120 characters).';
  if (!email) errors.email = 'Valid email is required.';
  if (!subject || subject.length < 3) errors.subject = 'Subject is required (3-160 characters).';
  if (!message || message.length < 10) errors.message = 'Message must be between 10 and 3000 characters.';
  return { valid: Object.keys(errors).length === 0, errors };
}

export function sanitizeExternalUrl(url) {
  if (!url) return '';
  try {
    const parsed = new URL(String(url).trim());
    if (parsed.protocol === 'https:' || parsed.protocol === 'http:') {
      return parsed.toString();
    }
    return '';
  } catch {
    return '';
  }
}

export function sanitizeMediaUrl(url) {
  const raw = sanitizeTextInput(url, 2000);
  if (!raw) return '';
  if (raw.startsWith('/') && !raw.startsWith('//')) {
    return raw;
  }
  if (/^data:image\/(png|jpeg|jpg|webp|gif);base64,[a-zA-Z0-9+/=]+$/i.test(raw)) {
    return raw;
  }
  try {
    const parsed = new URL(raw);
    if (parsed.protocol === 'https:' || parsed.protocol === 'http:' || parsed.protocol === 'blob:') {
      return parsed.toString();
    }
    return '';
  } catch {
    return '';
  }
}

export function getSafeVideoEmbedUrl(url) {
  if (!url) return null;
  try {
    const parsed = new URL(url);
    if (parsed.hostname.includes('youtube.com')) {
      const id = parsed.searchParams.get('v');
      if (id && /^[a-zA-Z0-9_-]{6,15}$/.test(id)) {
        return `https://www.youtube-nocookie.com/embed/${id}`;
      }
      if (parsed.pathname.startsWith('/embed/')) {
        const seg = parsed.pathname.split('/embed/')[1]?.split('/')[0];
        if (seg && /^[a-zA-Z0-9_-]{6,15}$/.test(seg)) {
          return `https://www.youtube-nocookie.com/embed/${seg}`;
        }
      }
    }
    if (parsed.hostname === 'youtu.be') {
      const id = parsed.pathname.replace('/', '').split('/')[0];
      if (id && /^[a-zA-Z0-9_-]{6,15}$/.test(id)) {
        return `https://www.youtube-nocookie.com/embed/${id}`;
      }
    }
    if (parsed.hostname.includes('vimeo.com')) {
      const id = parsed.pathname.replace('/', '').split('/')[0];
      if (id && /^\d{5,12}$/.test(id)) {
        return `https://player.vimeo.com/video/${id}`;
      }
    }
    return null;
  } catch {
    return null;
  }
}
