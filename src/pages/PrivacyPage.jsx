import React from 'react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';

export function PrivacyPage() {
  usePageMeta('Privacy Policy', 'Tirupati Premier League Privacy Policy and player data protection standards.');
  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Privacy Policy' }]} />
          <h1>Privacy Policy</h1>
        </div>
      </section>
      <section className="container page-section">
        <div className="tpl-card" style={{ maxWidth: 880, margin: '0 auto', color: 'var(--slate-200)' }}>
          <h3>1. Data Collection & Purpose</h3>
          <p>The Tirupati Premier League (TPL) collects player registration details, photographs, and supporting certificates solely for tournament eligibility verification, squad selection, and official match administration.</p>
          <h3>2. Confidentiality of Personal Records</h3>
          <p>Private contact details (mobile numbers, email addresses, dates of birth), uploaded identity/cricket certificates, and unapproved applications are restricted via database Row Level Security and private storage buckets. They are never published publicly.</p>
          <h3>3. Published Player Profiles</h3>
          <p>Only approved and published player sporting profiles (name, role, batting/bowling styles, district, franchise, jersey number, and match statistics) appear in the public TPL Player Directory.</p>
          <h3>4. Minors & Guardian Consent</h3>
          <p>Applicants under 18 years of age must obtain parent or legal guardian consent prior to submitting an application.</p>
        </div>
      </section>
    </div>
  );
}
