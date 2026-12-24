import test from 'node:test';
import assert from 'node:assert/strict';

import {
  oversDecimalToBalls,
  ballsToOversString,
  calcStrikeRate,
  calcEconomy,
  calcNetRunRate,
  escapeCsvCell,
  buildCsvContent,
} from '../src/utils/cricketMath.js';

import {
  validateRegistrationForm,
  validateContactForm,
  validateFile,
  sanitizeTextInput,
  sanitizeEmail,
  sanitizeExternalUrl,
  sanitizeMediaUrl,
  getSafeVideoEmbedUrl,
  MAX_IMAGE_BYTES,
  MAX_DOC_BYTES,
} from '../src/utils/validators.js';

import { formatCurrencyINR, formatTime12h, slugify } from '../src/utils/formatters.js';

import { cachedFetch, invalidateCache } from '../src/utils/fastCache.js';
import { isDemoModeActive } from '../src/db/demoStore.js';

test('oversDecimalToBalls and ballsToOversString convert accurately', () => {
  assert.equal(oversDecimalToBalls(20.0), 120);
  assert.equal(oversDecimalToBalls(18.4), 112);
  assert.equal(oversDecimalToBalls(0.5), 5);
  assert.equal(ballsToOversString(112), '18.4');
  assert.equal(ballsToOversString(120), '20.0');
});

test('calcStrikeRate and calcEconomy calculate cricket rates accurately', () => {
  assert.equal(calcStrikeRate(74, 44), '168.18');
  assert.equal(calcStrikeRate(0, 0), '0.00');
  assert.equal(calcEconomy(24, 24), '6.00');
  assert.equal(calcEconomy(32, 24), '8.00');
});

test('calcNetRunRate calculates official T20 NRR', () => {
  const nrr = calcNetRunRate({
    runsFor: 178,
    ballsFaced: 120,
    runsAgainst: 160,
    ballsBowled: 120,
  });
  assert.equal(nrr, 0.9);
});

test('CSV export neutralizes formula injection', () => {
  assert.equal(escapeCsvCell('=CMD()'), `"'=CMD()"`);
  assert.equal(escapeCsvCell('+1+1'), `"'+1+1"`);
  assert.equal(escapeCsvCell('Normal "Text"'), `"Normal ""Text"""`);
  const csv = buildCsvContent(['Name', 'Note'], [['Rohan', '=SUM(A1)']]);
  assert.ok(csv.includes(`"'=SUM(A1)"`));
});

test('validateRegistrationForm enforces required fields and guardian consent under 18', () => {
  const minorNoConsent = validateRegistrationForm({
    full_name: 'Young Player',
    dob: new Date(new Date().getFullYear() - 16, 0, 1).toISOString().slice(0, 10),
    gender: 'Male',
    mobile: '9876543210',
    email: 'young@example.com',
    city: 'Tirupati',
    district: 'Tirupati',
    state: 'Andhra Pradesh',
    playing_role: 'Batsman',
    batting_style: 'Right hand',
    bowling_style: 'Not applicable',
    years_experience: 2,
    declaration_accepted: true,
    guardian_consent: false,
  });
  assert.equal(minorNoConsent.valid, false);
  assert.ok(minorNoConsent.errors.guardian_consent);

  const validAdult = validateRegistrationForm({
    full_name: 'Senior Player',
    dob: '1999-05-10',
    gender: 'Male',
    mobile: '9876543210',
    email: 'senior@example.com',
    city: 'Tirupati',
    district: 'Tirupati',
    state: 'Andhra Pradesh',
    playing_role: 'All-rounder',
    batting_style: 'Left hand',
    bowling_style: 'Left-arm spin',
    years_experience: 5,
    declaration_accepted: true,
    guardian_consent: false,
  });
  assert.equal(validAdult.valid, true);
});

test('validateContactForm and URL sanitizers reject unsafe inputs', () => {
  assert.equal(validateContactForm({ name: 'A', email: 'bad', subject: 'Hi', message: 'short' }).valid, false);
  assert.equal(sanitizeExternalUrl('javascript:alert(1)'), '');
  assert.equal(sanitizeExternalUrl('https://tirupatipremierleague.example/'), 'https://tirupatipremierleague.example/');
  assert.equal(getSafeVideoEmbedUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), 'https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ');
  assert.equal(getSafeVideoEmbedUrl('https://evil.example/embed'), null);
});

test('fastCache caches, deduplicates in-flight fetches, and invalidates by prefix', async () => {
  invalidateCache();
  let calls = 0;
  const fetcher = async () => {
    calls += 1;
    return { count: calls };
  };

  const [a, b] = await Promise.all([cachedFetch('audit:key', fetcher), cachedFetch('audit:key', fetcher)]);
  assert.equal(calls, 1);
  assert.deepEqual(a, b);

  const c = await cachedFetch('audit:key', fetcher);
  assert.equal(calls, 1);
  assert.equal(c.count, 1);

  invalidateCache('audit:');
  const d = await cachedFetch('audit:key', fetcher);
  assert.equal(calls, 2);
  assert.equal(d.count, 2);
});

test('demo mode defaults to disabled when explicitly unset', () => {
  assert.equal(isDemoModeActive(), false);
});

test('validateFile enforces 5MB image cap, 10MB doc cap, and safe MIME types', () => {
  const okImg = { type: 'image/png', size: MAX_IMAGE_BYTES };
  const tooBigImg = { type: 'image/jpeg', size: MAX_IMAGE_BYTES + 1 };
  const badExe = { type: 'application/x-msdownload', size: 1024 };
  const okPdf = { type: 'application/pdf', size: MAX_DOC_BYTES };
  const tooBigPdf = { type: 'application/pdf', size: MAX_DOC_BYTES + 1 };

  assert.equal(validateFile(okImg, { allowPdf: false }).valid, true);
  assert.equal(validateFile(tooBigImg, { allowPdf: false }).valid, false);
  assert.equal(validateFile(badExe, { allowPdf: true }).valid, false);
  assert.equal(validateFile({ type: 'image/webp', size: 1024 }, { allowPdf: true }).valid, false);
  assert.equal(validateFile(okPdf, { allowPdf: true }).valid, true);
  assert.equal(validateFile(tooBigPdf, { allowPdf: true }).valid, false);
});

test('URL sanitizer rejects dangerous protocols and formatters behave safely', () => {
  assert.equal(sanitizeExternalUrl('data:text/html,<script>alert(1)</script>'), '');
  assert.equal(sanitizeExternalUrl('vbscript:msgbox(1)'), '');
  assert.equal(slugify('  TPL Season 2 — Auction!  '), 'tpl-season-2-auction');
  assert.equal(formatTime12h('19:30:00'), '7:30 PM IST');
  assert.equal(formatCurrencyINR('bad'), '—');
});

test('XSS, email, text, and media URL sanitizers block unsafe payloads', () => {
  assert.equal(sanitizeTextInput("  Hello\u0000World\u0007  ", 20), 'HelloWorld');
  assert.equal(sanitizeEmail('User@Example.COM '), 'user@example.com');
  assert.equal(sanitizeEmail('attacker@evil.com?bcc=victim@tpl.com'), '');
  assert.equal(sanitizeMediaUrl('/images/tpl-logo.jpg'), '/images/tpl-logo.jpg');
  assert.equal(sanitizeMediaUrl('//evil.example/hijack.png'), '');
  assert.equal(sanitizeMediaUrl('javascript:alert(1)'), '');
  assert.equal(sanitizeMediaUrl('data:image/svg+xml;base64,PHN2Zz4='), '');
  assert.equal(sanitizeMediaUrl('data:image/png;base64,iVBORw0KGgo='), 'data:image/png;base64,iVBORw0KGgo=');
});
