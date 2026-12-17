import React, { useState } from 'react';
import { Mail, Phone, MapPin, Send, HelpCircle } from 'lucide-react';
import { SocialBadgeIcon } from '../components/common/SocialIcons';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';
import { useToast } from '../components/common/ToastContext';
import { validateContactForm, sanitizeExternalUrl } from '../utils/validators';
import { submitContactMessage } from '../services/contentService';
import {
  OFFICIAL_CONTACT_EMAIL,
  OFFICIAL_CONTACT_PHONE,
  CRICHEROES_TOURNAMENT_URL,
  NDSPORT_AUCTION_URL,
  YOUTUBE_URL,
  INSTAGRAM_URL,
  formatSocialLabel,
} from '../db/season1Data';

export function ContactPage({ settings }) {
  usePageMeta('Contact Us', 'Contact the Tirupati Premier League Secretariat and read frequently asked questions.');
  const toast = useToast();
  const info = settings?.contact_info || {};
  const faqs = info.faqs || [];
  const email = info.email && !info.email.includes('.example') ? info.email : OFFICIAL_CONTACT_EMAIL;
  const phone = info.phone && !info.phone.includes('00000') ? info.phone : OFFICIAL_CONTACT_PHONE;
  const mergedSocial = {
    cricheroes: CRICHEROES_TOURNAMENT_URL,
    ndsport: NDSPORT_AUCTION_URL,
    youtube: YOUTUBE_URL,
    instagram: INSTAGRAM_URL,
    ...(info.social || {}),
    ...(info.social?.youtube ? {} : { youtube: YOUTUBE_URL }),
    ...(info.social?.instagram ? {} : { instagram: INSTAGRAM_URL }),
  };
  const social = Object.entries(mergedSocial).map(([k, v]) => [k, sanitizeExternalUrl(v)]).filter(([, v]) => Boolean(v));

  const [form, setForm] = useState({ name: '', email: '', phone: '', subject: '', message: '' });
  const [errors, setErrors] = useState({});
  const [sending, setSending] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    const check = validateContactForm(form);
    if (!check.valid) {
      setErrors(check.errors);
      toast.error('Please check your contact form fields.');
      return;
    }
    setSending(true);
    try {
      await submitContactMessage(form);
      toast.success('Your message has been sent to the TPL administration.');
      setForm({ name: '', email: '', phone: '', subject: '', message: '' });
      setErrors({});
    } catch (err) {
      toast.error(err.message || 'Unable to send message.');
    } finally {
      setSending(false);
    }
  };

  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Contact' }]} />
          <h1>Contact TPL Secretariat</h1>
          <p style={{ color: 'var(--slate-300)', margin: 0 }}>
            Reach out for player queries, franchise partnerships, media accreditation, or tournament support.
          </p>
        </div>
      </section>

      <section className="container page-section">
        <div className="grid grid-2" style={{ gap: '2rem', alignItems: 'start' }}>
          <form onSubmit={handleSubmit} className="tpl-card tpl-card-gold" noValidate>
            <h2 style={{ marginBottom: '1rem' }}>Send a Message</h2>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Your Name <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
                {errors.name && <span className="form-error">{errors.name}</span>}
              </div>
              <div className="form-group">
                <label className="form-label">Email Address <span className="req">*</span></label>
                <input type="email" className="form-control" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} />
                {errors.email && <span className="form-error">{errors.email}</span>}
              </div>
              <div className="form-group">
                <label className="form-label">Phone Number</label>
                <input type="tel" className="form-control" value={form.phone} onChange={(e) => setForm({ ...form, phone: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Subject <span className="req">*</span></label>
                <input type="text" className="form-control" value={form.subject} onChange={(e) => setForm({ ...form, subject: e.target.value })} />
                {errors.subject && <span className="form-error">{errors.subject}</span>}
              </div>
              <div className="form-group full">
                <label className="form-label">Message <span className="req">*</span></label>
                <textarea rows={5} className="form-control" value={form.message} onChange={(e) => setForm({ ...form, message: e.target.value })} />
                {errors.message && <span className="form-error">{errors.message}</span>}
              </div>
            </div>
            <button type="submit" className="btn btn-gold" style={{ marginTop: '1rem' }} disabled={sending}>
              <Send size={15} /> {sending ? 'Sending...' : 'Submit Inquiry'}
            </button>
          </form>

          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
            <div className="tpl-card">
              <h3>Official Contact Details</h3>
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.7rem', color: 'var(--slate-200)', fontSize: '0.92rem' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
                  <Mail size={17} color="var(--gold-400)" />
                  <a href={`mailto:${email}`} style={{ fontWeight: 600 }}>{email}</a>
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
                  <Phone size={17} color="var(--gold-400)" />
                  <a href={`tel:${phone.replace(/[^+\d]/g, '')}`} style={{ fontWeight: 600 }}>{phone}</a>
                </div>
                <div style={{ display: 'flex', alignItems: 'flex-start', gap: '0.6rem' }}>
                  <MapPin size={17} color="var(--gold-400)" style={{ flexShrink: 0, marginTop: 3 }} />
                  <span>{info.address || 'TPL Secretariat, Tirupati, Andhra Pradesh, India'}</span>
                </div>
              </div>
              {social.length > 0 && (
                <div style={{ display: 'flex', gap: '0.55rem', flexWrap: 'wrap', marginTop: '1rem' }}>
                  {social.map(([net, url]) => {
                    const isSocial = net === 'youtube' || net === 'instagram';
                    return (
                      <a
                        key={net}
                        href={url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="btn btn-outline btn-sm"
                        style={{
                          textTransform: 'none',
                          gap: '0.4rem',
                          background: isSocial ? '#fef9c3' : undefined,
                          borderColor: isSocial ? '#facc15' : undefined,
                          color: isSocial ? '#0b2463' : undefined,
                          fontWeight: 700,
                        }}
                      >
                        <SocialBadgeIcon network={net} size={15} /> {formatSocialLabel(net)}
                      </a>
                    );
                  })}
                </div>
              )}
            </div>

            <div className="tpl-card">
              <h3 style={{ display: 'flex', alignItems: 'center', gap: '0.45rem' }}>
                <HelpCircle size={18} color="var(--gold-400)" /> Frequently Asked Questions
              </h3>
              {faqs.length > 0 ? (
                <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
                  {faqs.map((f, idx) => (
                    <details key={idx} style={{ background: '#f8fafc', border: '1px solid var(--border-subtle)', padding: '0.75rem 0.9rem', borderRadius: 'var(--radius-sm)' }}>
                      <summary style={{ cursor: 'pointer', fontWeight: 600, color: 'var(--gold-200)' }}>{f.q}</summary>
                      <p style={{ margin: '0.5rem 0 0', fontSize: '0.88rem', color: 'var(--slate-300)' }}>{f.a}</p>
                    </details>
                  ))}
                </div>
              ) : (
                <p style={{ color: 'var(--slate-400)', margin: 0, fontSize: '0.88rem' }}>FAQs can be configured from Admin Tournament Settings.</p>
              )}
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
