import React from 'react';
import { usePageMeta } from '../utils/seo';
import { Breadcrumbs } from '../components/layout/Breadcrumbs';

export function TermsPage() {
  usePageMeta('Terms and Conditions', 'Tirupati Premier League official registration and platform terms and conditions.');
  return (
    <div>
      <section className="page-banner">
        <div className="container">
          <Breadcrumbs items={[{ label: 'Terms & Conditions' }]} />
          <h1>Terms & Conditions</h1>
        </div>
      </section>
      <section className="container page-section">
        <div className="tpl-card" style={{ maxWidth: 880, margin: '0 auto', color: 'var(--slate-200)' }}>
          <h3>1. Eligibility & Accuracy</h3>
          <p>All applicants must submit truthful personal, age, and cricketing history records. Misrepresentation or forged documentation leads to immediate disqualification.</p>
          <h3>2. Selection & Auction Results</h3>
          <p>Submission of a registration does not guarantee shortlisting or franchise selection. All official auction results and franchise assignments are published exclusively by authorized TPL administrators.</p>
          <h3>3. Code of Conduct</h3>
          <p>Players, team officials, and match scorers must abide by the TPL Code of Conduct and Fair Play Charter.</p>
          <h3>4. Media Rights</h3>
          <p>Approved participants grant TPL permission to display official match photographs, squad listings, and match statistics on the official TPL platform.</p>
        </div>
      </section>
    </div>
  );
}
