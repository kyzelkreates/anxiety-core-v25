# AnxietyCore — Deployment Guide

**Version:** 10.0.0  
**Architecture:** Pure static SPA (HTML + vanilla JS + Supabase BaaS)  
**Compatibility:** Vercel · Netlify · GitHub Pages · Any static host

---

## Pre-Deployment Checklist

### 1. Supabase — Run Schema SQL

Go to: **Supabase Dashboard → SQL Editor → New query**

Paste the contents of `supabase_schema.sql` and click **Run**.

This creates all 53 tables with Row-Level Security policies.  
Safe to re-run — all statements use `CREATE TABLE IF NOT EXISTS`.

### 2. Configure `config.js`

```js
var SUPABASE_URL      = 'https://YOUR-PROJECT.supabase.co';
var SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
```

**Where to find these:**  
Supabase Dashboard → Settings → API → Project URL + `anon` public key

### 3. Enable Email Auth in Supabase

Supabase Dashboard → Authentication → Providers → **Email** → Enable

### 4. Create Your Admin User

1. Register an account through the live app normally  
2. In Supabase Dashboard → Table Editor → `profiles`  
3. Find your user row → set `role` to `admin`  
4. **Change the default admin password** (critical before launch):  
   - Open app → Admin panel (top-right lock icon)  
   - Default credentials: `admin` / `change-this-now`  
   - Go to Controls tab → Update credentials immediately

---

## Deployment Options

### Option A: Vercel (Recommended)

1. Push the `anxietycore/` folder contents to a GitHub repo  
   (`.gitignore` already excludes backup files and dev artifacts)
2. Import at [vercel.com/new](https://vercel.com/new)
3. Framework preset: **Other** (Static)
4. Root directory: the folder containing `index.html`
5. Build command: *(leave blank)*
6. Output directory: `.`
7. Click **Deploy**

The included `vercel.json` automatically handles:
- SPA fallback routing (`/*` → `index.html`)
- `sw.js` served with `no-cache` headers (required for SW updates)
- Security headers (X-Frame-Options, X-Content-Type-Options, etc.)
- JS long-term caching with stale-while-revalidate

### Option B: Netlify

Drag the project folder to [app.netlify.com](https://app.netlify.com/drop), or connect a GitHub repo.

Add a `netlify.toml` to the project root:

```toml
[build]
  publish = "."

[[redirects]]
  from   = "/*"
  to     = "/index.html"
  status = 200

[[headers]]
  for = "/sw.js"
  [headers.values]
    Cache-Control           = "no-cache, no-store, must-revalidate"
    Service-Worker-Allowed  = "/"
```

### Option C: GitHub Pages

1. Push to a GitHub repo → Settings → Pages → Source: `main` / root  
2. The app works because all navigation is JS-based (`showScreen()`), not URL-based  
3. For a custom domain: add a `CNAME` file containing your domain

### Option D: Any Other Static Host

Upload all files, then configure:
- Serve `index.html` for all routes (SPA fallback)
- Set `Cache-Control: no-cache` on `sw.js`
- Serve `.js` files with `Content-Type: application/javascript`

---

## Files to Deploy

**Include:**
```
index.html
manifest.json
config.js
storage.js
data.js
access-control.js
auth.js
app.js
sw.js
vercel.json
phase2.js  →  phase10.js
```

**Exclude** (already in `.gitignore`):
```
index_backup_pre_fixes.html
index_new.html
supabase_schema.sql   (run once locally, not needed on server)
DEPLOYMENT.md         (optional — documentation only)
.env.example          (optional)
```

---

## Post-Deployment Verification

| Step | What to check |
|------|--------------|
| 1 | Open live URL — app loads without JS errors |
| 2 | PWA install prompt appears after ~3s |
| 3 | Register an account — row appears in Supabase `profiles` |
| 4 | Complete onboarding — redirects to dashboard |
| 5 | Admin login works — all 25 tabs load |
| 6 | Lesson access — 7-day trial starts correctly |
| 7 | PayPal buttons — redirect to correct PayPal pages |
| 8 | DevTools → Application → Service Workers — registered & active |
| 9 | DevTools → Application → Manifest — all fields populated |
| 10 | Mobile test — add to home screen, opens standalone |

---

## Environment Variables Reference

| Variable | File | Notes |
|----------|------|-------|
| `SUPABASE_URL` | `config.js` | Your Supabase project URL |
| `SUPABASE_ANON_KEY` | `config.js` | Supabase anon/public key — safe to expose (RLS enforces isolation) |

> Never use or expose your Supabase `service_role` key in client code.

---

## Architecture

```
Static Host (Vercel / Netlify)
  └── index.html              ← SPA shell + all UI screens
       ├── ./storage.js        ← SSOT localStorage state (appState_v1)
       ├── ./config.js         ← Supabase credentials
       ├── ./data.js           ← 177 Supabase functions + p9/10 extension
       ├── ./access-control.js ← Gate functions (admin/beta/premium/trial)
       ├── ./auth.js           ← onAuthStateChange + user hydration
       ├── ./app.js            ← Boot shim
       ├── ./phase2.js         ← Admin: user management
       ├── ./phase3.js         ← Admin: referrals, suspicious users
       ├── ./phase4.js         ← AI personalisation, analytics
       ├── ./phase5.js         ← Investor / cohort analytics
       ├── ./phase6.js         ← Health, launch, financial tabs
       ├── ./phase7.js         ← PWA, push notifications, community
       ├── ./phase8.js         ← Enterprise, clinician, consent
       ├── ./phase9.js         ← AI orchestration, journeys, automation
       └── ./phase10.js        ← Feature flags, A/B tests, i18n, infra
  └── sw.js                   ← Service Worker v10.0 (cache + push + sync)
  └── manifest.json           ← PWA manifest v10.0.0

Supabase (BaaS)
  ├── auth                    ← Email/password auth (v2 SDK)
  ├── 53 database tables      ← All with Row-Level Security
  └── realtime                ← Community + notification streams
```

---

## Troubleshooting

**"[showScreen] Screen not ready" in console**  
Expected on first visit — p8/p9 screens (journeys, clinician, etc.) aren't injected until phases bootstrap (~1-2s). The null guard prevents any crash.

**Service Worker not registering**  
Must be served over HTTPS (or localhost). Ensure your host provisions SSL.

**Login or signup failing**  
Confirm Email auth is enabled in Supabase → Authentication → Providers → Email.

**Admin panel shows no users**  
Your user's `profiles.role` must be `admin`. Set it directly in the Supabase table editor.

**Tables missing errors in browser console**  
Re-run `supabase_schema.sql` in the Supabase SQL Editor.

**PayPal redirects not working**  
PayPal NCP links are live — verify your PayPal account is in good standing and the button IDs in `index.html` match your PayPal dashboard.
