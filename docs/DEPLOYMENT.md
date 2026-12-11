# Deployment Instructions

## 1. Build Verification
Run tests and production build locally:
```bash
npm test
npm run build
```
The production bundle is emitted to `dist/`.

## 2. Deploy to Vercel / Netlify / Cloudflare Pages
- **Build Command:** `npm run build`
- **Output Directory:** `dist`
- **SPA Fallback Rewrite:** Configure all routes to rewrite to `/index.html` so deep links like `/teams/tirupati-titans`, `/register/status`, and `/admin` work on refresh.
  - On Vercel (`vercel.json`): `{ "rewrites": [{ "source": "/(.*)", "destination": "/index.html" }] }`
  - On Netlify (`public/_redirects`): `/* /index.html 200`

## 3. Production Environment Variables
In your hosting provider's dashboard, set:
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`

## 4. Supabase Auth Redirect URLs
In **Supabase Dashboard → Authentication → URL Configuration**:
- Set **Site URL** to your production domain (`https://your-tpl-domain.com`).
- Add `https://your-tpl-domain.com/**` to **Redirect URLs**.
