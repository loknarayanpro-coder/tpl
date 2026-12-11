# TPL Testing Checklist

## Automated Tests
- [ ] Run `npm test` (validates overs math, strike rate, economy, Net Run Rate, CSV formula injection escaping, registration & minor consent validation, contact validation, and URL/video embed sanitization).
- [ ] Run `npm run build` (verifies Vite production bundle compiles cleanly).

## End-to-End Functional Verification
1. **Registration Portal (`/register`)**:
   - [ ] Submit invalid/incomplete form -> field-level validation errors appear.
   - [ ] Enter DOB under 18 -> Guardian Consent checkbox becomes mandatory.
   - [ ] Upload valid JPG/PNG photo (preview renders) + PDF certificate.
   - [ ] Upload oversized (>10 MB) or invalid file type -> rejected cleanly.
   - [ ] Submit valid form -> displays `"YOUR TPL JOURNEY STARTS HERE!"` with Registration ID & Secret Verification Code.
   - [ ] Resubmit same email or mobile -> blocked by duplicate registration check.
2. **Application Tracking (`/register/status`)**:
   - [ ] Lookup with Registration ID + wrong Verification Code or wrong DOB -> returns not found.
   - [ ] Lookup with exact Registration ID + Verification Code + DOB -> shows status, submission date, and admin remarks.
3. **Admin & RBAC (`/admin`)**:
   - [ ] Unauthenticated visitor accessing `/admin` -> redirected to `/login`.
   - [ ] `scorer` account -> can access `/admin/scorecards` & `/admin/points-table`, blocked from `/admin/settings` & `/admin/registrations`.
   - [ ] `tournament_admin` approves player -> player appears in `/players` directory.
   - [ ] Private certificates open via time-limited signed URL for admins only.
   - [ ] CSV export escapes formulas properly.
4. **Teams, Auction, Matches, Scorecards, Points Table & Stats**:
   - [ ] Create/edit 10 teams in `/admin/teams` -> visible on `/teams` and `/teams/:slug` with printable squad.
   - [ ] Publish auction results in `/admin/auction` -> summary, filters, and team spend table update on `/auction`.
   - [ ] Enter innings batting/bowling/fielding stats in `/admin/scorecards` and mark match verified -> `/matches/:id/scorecard`, `/points-table` (with NRR), and `/stats` leaderboards update accurately.
5. **Countdown, Maintenance & Responsiveness**:
   - [ ] Update tournament start date in `/admin/settings` -> homepage countdown updates immediately.
   - [ ] Enable Maintenance Mode -> public visitors see maintenance screen; admins retain access.
   - [ ] Verify desktop, tablet, and mobile drawer navigation across all pages.
