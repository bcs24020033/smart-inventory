# Smart Inventory — Public Web Admin Deployment Report

**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Audit Date:** 2026-12-16  
**Task Status:** **BLOCKED (Awaiting Owner Cloud Account Authorization — Zero Cloud CLI / Provider OAuth Credentials Installed Locally)**

> **Honesty Statement:** No live public HTTPS URLs were fabricated or provisioned in this session because this workstation has **zero cloud hosting CLIs or authenticated provider accounts** (`render`, `vercel`, `netlify`, `wrangler`, `flyctl`, `railway` are all absent/unauthenticated), and deploying requires owner-owned cloud account authorization plus entering the real Supabase `DATABASE_URL` in the provider's encrypted secrets dashboard. All deployment configurations, Dockerfiles, CORS rules, PaaS `PORT` handling, and an automated 6-check verification harness (`backend/scripts/verify_public_web_admin.mjs`) are verified and ready for immediate 1-click activation once authorized.

---

## 1. Free No-Credit-Card Hosting Provider Research (2026 Status)

| Provider | Credit Card Required? | React/Vite Frontend (`web_admin/`) | Node.js Fastify Admin Backend (`backend/`) | Current 2026 Free-Tier Limitations | Suitability |
| :--- | :---: | :---: | :---: | :--- | :---: |
| **Render** | **No** | Yes (Free Static Site) | **Yes (Full Docker / Node.js Web Service)** | Free Web Service sleeps after **15 min** idle (~50–60s cold start), 750 hrs/mo, 512 MB RAM, 0.1 CPU; Hobby workspace bandwidth **5 GB/mo** (since April 2026). Free Render Postgres expires after 30 days (not needed — we use Supabase Cloud PG 17.12). | **SELECTED (Backend + 1-Click Blueprint)** |
| **Cloudflare Pages / Workers Static Assets** | **No** | **Yes (Unlimited Static Bandwidth)** | No traditional Node.js server (V8 isolates, 10 ms CPU cap) | Cannot run Fastify `app.listen()` natively without rewrite; ideal static CDN pair with Render backend. | **RECOMMENDED OPTIONAL FRONTEND CDN** |
| **Vercel (Hobby)** | **No** | **Yes (Excellent Vite DX)** | Serverless Functions only (no persistent server process) | Hobby plan strictly **non-commercial**; Fastify requires serverless wrapper (`api/index.js`) instead of standard `adminServer.js`. | **ALTERNATIVE FRONTEND HOST (`web_admin/vercel.json` Ready)** |
| **Netlify** | **No** | Yes | Serverless Functions only | Switched to **300 credits/mo** hard cap (Sept 2025+) shared across deploys, bandwidth, and compute. | Secondary |
| **Koyeb** | **Yes (Disqualified)** | Static via container | Full server | Requires credit card with **$29 temporary pre-authorization hold** (since Feb 2026). | **REJECTED (Violates No-Card Rule)** |

---

## 2. Selected Public Deployment Architecture

```text
[Public Browser / Evaluator]
        |  HTTPS (TLS 1.3)
        v
[Web Admin Frontend — React 18 + Vite]
  Option A (1-Click Blueprint): Render Static Site (https://smart-inventory-web-admin.onrender.com)
  Option B (Unlimited Static BW): Cloudflare Pages or Vercel (web_admin/ root)
  Build Env: VITE_ADMIN_API_BASE_URL=https://<admin-api-host>/api/v1
  (ZERO backend secrets or Supabase service-role keys in frontend bundle)
        |  HTTPS REST API + Strict CORS (Origin = exact Web Admin URL, non-wildcard)
        v
[Independent Admin Backend — Node.js 24 + Fastify (Docker)]
  Host: Render Free Web Service (backend/Dockerfile, CMD: node src/adminServer.js)
  JWT Audience: smart-inventory-admin (distinct ADMIN_JWT_SECRET != USER_JWT_SECRET)
  Guards: STAFF -> 403, GUEST -> 403, REGISTER -> 403, /sync/pull -> 404
        |  TLS (SUPABASE_DB_SSL=require, PG_POOL_MAX=5)
        v
[Existing Supabase Cloud PostgreSQL 17.12 — Frankfurt EU Central Session Pooler]
  26 tables, Migrations 001-003 applied, 21 Forced RLS Policies (smart_inventory_app)
```

---

## 3. Local Pre-Deployment Hardening Completed & Verified

1. **PaaS Dynamic `PORT` Binding Fixed ([`backend/src/adminServer.js`](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/src/adminServer.js)):**
   - Updated standalone Admin Backend startup to bind `Number(process.env.ADMIN_PORT || process.env.PORT || 4001)` so Render's injected `PORT` always matches `/api/v1/health` whether deployed via Blueprint (`render.yaml`) or manually in Render Dashboard.
2. **Zero Native Addon Build Friction ([`backend/Dockerfile`](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/Dockerfile)):**
   - Verified `backend/package.json` uses Node 24's built-in `node:sqlite` + pure-JS `pg` & `fastify` (`0` native C++ build dependencies), ensuring clean `node:24-alpine` builds.
3. **Production Security Fail-Fast Verified ([`backend/src/config/env.js`](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/src/config/env.js)):**
   - In `NODE_ENV=production`, server refuses to boot if `CORS_ORIGIN="*"`, if `ADMIN_JWT_SECRET === USER_JWT_SECRET`, if JWT secrets are default/short (`<32` chars), if `DATABASE_URL` is missing, or if `SUPABASE_DB_SSL=disable`.
   - `backend/npm test` re-verified: **35 / 35 PASS**.
4. **Automated Public Verification Script Created ([`backend/scripts/verify_public_web_admin.mjs`](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/scripts/verify_public_web_admin.mjs)):**
   - Ready to verify all 6 required checks (`PUB-01`..`PUB-06`) immediately after live URLs come online.

---

## 4. Exact Step-by-Step Instructions for Owner Authorization (3 Minutes, No Credit Card)

Because `main` on `https://github.com/bcs24020033/smart-inventory` contains the verified `render.yaml` Blueprint and `web_admin/vercel.json`, activate public hosting in **one** of these two ways:

### Path A — Recommended 1-Click Render Blueprint (No Credit Card)
1. Go to **https://dashboard.render.com** and sign in with GitHub (`bcs24020033`) — **skip any credit card prompt** (Free tier requires no card).
2. Click **New + -> Blueprint**.
3. Select repository **`bcs24020033/smart-inventory`** (branch **`main`**). Render automatically detects `render.yaml` with:
   - `smart-inventory-admin-api` (Free Docker Web Service, `node src/adminServer.js`)
   - `smart-inventory-user-api` (Free Docker Web Service, `node src/server.js` — optional if mobile app also needs public HTTPS API)
   - `smart-inventory-web-admin` (Free Static Site, `web_admin/dist`)
4. When Render prompts for the `sync: false` environment variable **`DATABASE_URL`**, paste your **Supabase Frankfurt Session Pooler URI** from local `backend/.env` (never commit it to Git).
   - `USER_JWT_SECRET` and `ADMIN_JWT_SECRET` are auto-generated as distinct cryptographically strong secrets by Render (`generateValue: true`).
5. Click **Apply** and wait ~2–4 minutes for builds to turn **Live**.
6. Note the actual assigned `.onrender.com` URLs (if Render appended a suffix like `-xxxx.onrender.com`, update:
   - `CORS_ORIGIN` on `smart-inventory-admin-api` to match the exact Web Admin `https://...` URL, and
   - `VITE_ADMIN_API_BASE_URL` on `smart-inventory-web-admin` to `https://<actual-admin-api>.onrender.com/api/v1`, then trigger a Static Site rebuild).

### Path B — Optional Bandwidth-Saving Split (Render Backend + Cloudflare Pages / Vercel Frontend)
- Deploy `smart-inventory-admin-api` on **Render** (`Root Directory: backend`, `Runtime: Docker`, `Docker Command: node src/adminServer.js`, `Health Check Path: /api/v1/health`, env vars: `NODE_ENV=production`, `DB_DRIVER=postgres`, `SUPABASE_DB_SSL=require`, `PG_POOL_MAX=5`, `DATABASE_URL=<pooler URI>`, distinct 64-char `USER_JWT_SECRET` & `ADMIN_JWT_SECRET`, `CORS_ORIGIN=https://<your-web-admin-domain>`).
- Deploy `web_admin/` on **Cloudflare Pages** or **Vercel** (`Root Directory: web_admin`, `Build Command: npm run build`, `Output Directory: dist`, env var: `VITE_ADMIN_API_BASE_URL=https://<your-render-admin-api>.onrender.com/api/v1`).

---

## 5. Post-Deployment Verification Command (Run Immediately Once URLs Are Live)

```powershell
$env:WEB_ADMIN_URL="https://<your-live-web-admin-url>"
$env:ADMIN_API_URL="https://<your-live-admin-api-url>"
$env:ADMIN_EMAIL="owner@smartinventory.app"
$env:ADMIN_PASSWORD="<your-owner-password>"
$env:STAFF_EMAIL="staff@smartinventory.app"
$env:STAFF_PASSWORD="<your-staff-password>"
node backend/scripts/verify_public_web_admin.mjs
```

---

## 6. Current Public Verification Status Table

| # | Required Check | Status | Evidence / Blocker |
| :-: | :--- | :---: | :--- |
| 1 | Web Admin loads publicly over HTTPS | **NOT VERIFIED (BLOCKED)** | Awaiting owner Render / Cloudflare / Vercel account authorization |
| 2 | Admin Backend API is publicly reachable | **NOT VERIFIED (BLOCKED)** | Awaiting owner Render Web Service activation & `DATABASE_URL` entry |
| 3 | Admin Login works publicly | **NOT VERIFIED (BLOCKED)** | Verified locally against PG17 & Android Emulator (`200 OK`); pending public URL |
| 4 | Unauthorized users rejected (`401`) | **NOT VERIFIED (BLOCKED)** | Verified locally (`35/35` Backend + `21/21` PG17 QA); pending public URL |
| 5 | Normal USER (`STAFF`) & `GUEST` rejected (`403`) | **NOT VERIFIED (BLOCKED)** | Verified locally & on Android 17 emulator (`403`); pending public URL |
| 6 | Essential Admin functions work publicly | **NOT VERIFIED (BLOCKED)** | Verified locally (`11/11` HTTP `200 OK`); pending public URL |

## 7. Remaining Limitations
- **Free-tier cold start:** Render Free Web Services spin down after 15 minutes of inactivity (~50–60s first-request wake-up).
- **Render Hobby Bandwidth Cap:** 5 GB/month outbound bandwidth on Render Free tier (mitigated if static frontend is placed on Cloudflare Pages).
- **Ephemeral `/tmp/uploads`:** Render Free containers do not retain local disk files across restarts; persistent file uploads in production should use Supabase Storage buckets.
