# Supabase Setup Instructions

## 1. Create a Supabase Project
1. Sign in to [Supabase](https://supabase.com) and create a new project (region: Mumbai `ap-south-1` recommended for Tirupati).
2. In **Project Settings → API**, copy:
   - **Project URL** → `VITE_SUPABASE_URL`
   - **anon public key** → `VITE_SUPABASE_ANON_KEY`
   - Never copy the `service_role` key into frontend `.env` files.

## 2. Run Database SQL Scripts in Order
Open the **SQL Editor** in your Supabase Dashboard and execute each file in exact order:
1. `supabase/01_schema.sql` — Creates all 20 normalized tables, enums, indexes, and triggers.
2. `supabase/02_views_and_functions.sql` — Creates safe public views (`v_public_players`, stats views), `submit_player_registration`, `track_player_application`, `recalculate_points_table`, and `log_audit_event`.
3. `supabase/03_rls_policies.sql` — Enables Row Level Security across all 20 tables and defines role-based access policies.
4. `supabase/04_storage.sql` — Creates the 7 storage buckets (`player-photos`, `player-certificates`, `team-assets`, `news-media`, `gallery-media`, `sponsor-logos`, `official-docs`) and security policies.
5. `supabase/06_seed_amigos_tpl_season1.sql` — Imports all **10 official Amigos TPL Season 1 franchises** and **200 sold players** (with `UID`s, sold prices, roles, and ND Sport auction links).
6. *(Optional for testing matches/scorecards only)* `supabase/05_seed_demo_clearly_labelled.sql` — Inserts clearly-labelled `[Demo]` sample data. Do **not** keep demo rows in production.

## 3. Configure Environment Variables
Create `.env` in the project root:
```env
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your-supabase-anon-key
```
