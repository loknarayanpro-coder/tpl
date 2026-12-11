# Tirupati Premier League (TPL) — Official T20 Cricket Platform

Full-stack cricket league management platform for the **Tirupati Premier League (TPL)** built with React 19, Vite, CSS3, and Supabase (PostgreSQL, Auth, Storage, RLS).

## Key Modules Implemented
1. **Homepage (`/`)**: Stadium hero, dynamic tournament countdown, announcements, 10 featured franchises, upcoming matches, recent results, points table preview, auction updates, featured players, news, and sponsors.
2. **About TPL (`/about`)**: Editable vision, mission, objectives, history, format, playing conditions, rules, eligibility, organizing committee, ground info, downloadable documents, and sponsor/gallery links.
3. **10 Franchises (`/teams`, `/teams/:slug`)**: Original TPL franchise SVG emblems & jersey previews, captains/vice-captains, coaches, management, categorized squads, team fixtures, and printable squads.
4. **Player Registration Portal (`/register`)**: Multi-section recruitment form, district/state tournament history, image/PDF uploads with preview & validation, under-18 guardian consent check, duplicate protection, and unpredictable Registration ID + Verification Code generation.
5. **Application Status Tracking (`/register/status`)**: Secure multi-factor lookup (`Registration ID` + `Verification Code` + `Date of Birth`).
6. **Player Directory (`/players`, `/players/:id`)**: Search, role tabs, team & district filters, sorting, pagination, and individual profiles with aggregated batting/bowling/fielding stats.
7. **Published Auction Results (`/auction`)**: Summary counters, Sold/Unsold/Team/Category filters, player cards, team-wise spend table, and final squads.
8. **Match Centre & Fixtures (`/matches`, `/fixtures`, `/matches/:id/scorecard`)**: Upcoming matches, verified results, full printable cricket scorecards (batting, bowling, extras, fall of wickets, partnerships), and gated live match support.
9. **Points Table & Statistics (`/points-table`, `/stats`)**: Automated Points & Net Run Rate calculation (`recalculate_points_table`) + 7 leaderboards and full Batting/Bowling/Fielding tables.
10. **News, Gallery, Sponsors, Contact, Legal (`/news`, `/gallery`, `/sponsors`, `/contact`, `/privacy`, `/terms`)**.
11. **Role-Protected Admin & Scorer Console (`/admin`)**: Full CRUD for registrations (with private certificate signed URLs & CSV export), teams, players, auction, matches, scorecards, content, contact messages, settings, user roles, and audit logs.

## Quick Start
1. Copy `.env.example` to `.env` and fill in your `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
2. Run the SQL scripts in `supabase/` in order (see `docs/SUPABASE_SETUP.md`).
3. Install & run locally:
   ```bash
   npm install
   npm run dev
   ```
4. To preview UI layouts before connecting Supabase, click **Enable Demo Preview** in the top banner (clearly labelled sample data only).

## Documentation
- [Supabase Setup](docs/SUPABASE_SETUP.md)
- [Admin Setup](docs/ADMIN_SETUP.md)
- [Deployment Guide](docs/DEPLOYMENT.md)
- [Testing Checklist](docs/TESTING_CHECKLIST.md)
