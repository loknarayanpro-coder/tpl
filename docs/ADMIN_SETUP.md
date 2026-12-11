# Admin & Role Setup Instructions

## 1. Create the First Super Admin User
1. Start the application and open `/login` (or create a user in **Supabase Dashboard → Authentication → Users → Add User**).
2. Sign up or create the primary administrator account (e.g., `admin@your-domain.com`).
3. In **Supabase SQL Editor**, find the user's UUID and grant `super_admin`:
   ```sql
   INSERT INTO public.user_roles (user_id, role)
   SELECT id, 'super_admin'::public.tpl_role
   FROM auth.users
   WHERE email = 'admin@your-domain.com'
   ON CONFLICT (user_id, role) DO NOTHING;
   ```
4. Sign in at `/login` and navigate to `/admin`.

## 2. Assign Tournament Admins & Scorers
Once signed in as **Super Admin**:
1. Open `/admin/settings`.
2. Scroll to **Role-Based Access Management (Super Admin)**.
3. Select a registered user and assign `tournament_admin` or `scorer`:
   - `super_admin`: Full platform control, settings, and role assignment.
   - `tournament_admin`: Registrations, teams, players, auction, matches, scorecards, content, messages, settings.
   - `scorer`: Match scorecards, match result verification, and points table recalculation.
   - `player`: Public view + own profile/registration status.

## 3. Initial Tournament Configuration
In `/admin/settings`:
1. Set the official **Tournament Start Date** (controls the homepage live countdown).
2. Set **Venue**, **Team Count (10)**, **Overs per Innings (20)**, and **Points Rules**.
3. Update **Official Contact Email, Phone, Address**, and **Social Links** (replacing placeholders).
4. Toggle **Player Registrations Open** when ready to accept public player applications.
