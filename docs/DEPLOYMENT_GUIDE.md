# Smart Inventory — Free-First Deployment Preparation Guide (Architecture A + Supabase)

> **Honest Deployment Status:**
> - **Supabase PostgreSQL 17.12 (Frankfurt Cloud):** **LIVE & MIGRATED** (`001`–`003`, 26 tables, 21 forced RLS policies, 7 seeded UOMs).
> - **User Backend (Port 4000) & Independent Admin Backend (Port 4001):** **LOCAL + SUPABASE CLOUD VERIFIED** (`http://localhost:4000/api/v1`, `http://localhost:4001/api/v1`, Emulator `http://10.0.2.2:4000/api/v1` & `http://10.0.2.2:4001/api/v1`). **NOT YET DEPLOYED TO A PUBLIC HTTPS HOST** (no cloud hosting CLI or account token is authenticated locally).
> - **React Web Admin (`web_admin/`):** **PRODUCTION BUNDLE BUILT (`web_admin/dist/`) & LOCAL VERIFIED** (`http://localhost:5173`). **NOT YET DEPLOYED TO A PUBLIC HTTPS HOST.**
> - **Flutter Android App:** **DEBUG APK BUILT & EMULATOR-VERIFIED** (`build/app/outputs/flutter-apk/app-debug.apk`). Release signing requires an authorized Android upload keystore.

---

## 1. Architecture A Deployment Topology

| Component | Runtime / Artifact | Local / Emulator Endpoint | Free-First Public Host (No Bank Card) | Public Status |
|---|---|---|---|---|
| **Shared Cloud Database** | Supabase PostgreSQL 17.12 (Frankfurt, Nano, Session Pooler) | `aws-0-eu-central-1.pooler.supabase.com:5432` | **Supabase Free Plan** | **LIVE & MIGRATED** |
| **User Backend API** | Fastify 5 + Node.js (`backend/src/server.js`) | `http://localhost:4000/api/v1` (Emulator: `10.0.2.2:4000`) | Render Free Web Service (Docker) | Prepared (`render.yaml`, `Dockerfile`) |
| **Independent Admin Backend API** | Fastify 5 + Node.js (`backend/src/adminServer.js`) | `http://localhost:4001/api/v1` (Emulator: `10.0.2.2:4001`) | Render Free Web Service (Docker) | Prepared (`render.yaml`, `Dockerfile`) |
| **React Web Admin Console** | Vite 6 + React 19 static bundle (`web_admin/dist/`) | `http://localhost:5173` | Vercel Hobby / Cloudflare Pages / Render Static | Prepared (`web_admin/vercel.json`, `render.yaml`) |
| **Flutter Android Mobile App** | Android Debug APK (`app-debug.apk`) + Offline Drift SQLite | Dual Login: `10.0.2.2:4000` (User) & `10.0.2.2:4001` (Admin) | Direct APK sideload / Play Internal Testing | Debug APK Built & Emulator Verified |

---

## 2. Local Development & Demo Startup (Connected to Live Supabase Cloud)

### 2.1 Dual Backends (User Port 4000 + Admin Port 4001)
Ensure `backend/.env` exists (copied from `backend/.env.example`, ignored by Git) with:
- `DB_DRIVER=postgres`
- `DATABASE_URL=<Supabase Session Pooler URI with URL-encoded password>`
- `SUPABASE_DB_SSL=require`
- `PG_POOL_MAX=5`
- Distinct 64-hex `USER_JWT_SECRET` and `ADMIN_JWT_SECRET`

Start both services sharing one PostgreSQL pool:
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm ci
npm run start:all
```
Verify both health endpoints:
```powershell
Invoke-RestMethod http://127.0.0.1:4000/api/v1/health
Invoke-RestMethod http://127.0.0.1:4001/api/v1/health
```
Both return `"dbDriver": "postgres"` with isolated `authAudience` (`smart-inventory-user` vs `smart-inventory-admin`).

### 2.2 React Web Admin Console (Port 5173 -> Port 4001)
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
npm ci
npm run dev
```
Open `http://localhost:5173`. `web_admin` defaults to `VITE_ADMIN_API_BASE_URL=http://localhost:4001/api/v1`.

### 2.3 Flutter Android App (Dual User & Admin Login)
- **Android Emulator** (defaults to `http://10.0.2.2:4000/api/v1` and `http://10.0.2.2:4001/api/v1`):
  ```powershell
  cd C:\Users\Ling\StudioProjects\smart_inventory
  flutter run
  ```
- **Physical Android Device on LAN or Cloud HTTPS:**
  - Configure endpoints live in the app via **Configure Server URL** on the Login screen (persists in `FlutterSecureStorage`), OR build with compile-time defines:
  ```powershell
  flutter build apk --debug `
    --dart-define=API_BASE_URL=https://smart-inventory-user-api.onrender.com/api/v1 `
    --dart-define=ADMIN_API_BASE_URL=https://smart-inventory-admin-api.onrender.com/api/v1
  ```

---

## 3. Free-First Public Cloud Deployment Plan (Zero Bank Card Required)

### 3.1 Option A — Render Free Blueprint (`render.yaml`, Recommended Single-Platform)
Render Free Web Services and Static Sites do **not** require a credit card (note: free web services spin down after 15 minutes of inactivity and cold-start in ~30–50 seconds; all persistent state lives safely in Supabase Cloud PostgreSQL).
1. Push your verified branch/release to `https://github.com/bcs24020033/smart-inventory` (human approval required before pushing to `main`).
2. Sign in to [Render](https://render.com) with GitHub -> **New + -> Blueprint** -> select `bcs24020033/smart-inventory`.
3. Render reads `render.yaml` and creates:
   - `smart-inventory-user-api` (Docker, `node src/server.js`, health `/api/v1/health`)
   - `smart-inventory-admin-api` (Docker, `node src/adminServer.js`, health `/api/v1/health`)
   - `smart-inventory-web-admin` (Static Site from `web_admin/dist`)
4. In Render Dashboard Environment Variables, paste `DATABASE_URL` (Supabase Frankfurt Session Pooler URI) into both backend services and confirm `CORS_ORIGIN` matches the exact `https://*.onrender.com` URL of `smart-inventory-web-admin`.
5. Verify both `GET /api/v1/health` URLs return HTTP 200 with `"dbDriver": "postgres"`.

### 3.2 Option B — Vercel Hobby / Cloudflare Pages for Web Admin + Render Free for Backends
- **Vercel Hobby (No card required):** Import GitHub repo, set Root Directory = `web_admin` (`web_admin/vercel.json` is pre-configured with SPA rewrites and security headers), set `VITE_ADMIN_API_BASE_URL=https://<your-admin-backend>/api/v1`.
- **Cloudflare Pages (No card required):** Root = `web_admin`, Build = `npm ci && npm run build`, Output = `dist`, Env = `VITE_ADMIN_API_BASE_URL`.
- **Important Note on Koyeb / Railway / Fly.io:** Koyeb/Fly.io typically require card verification for anti-abuse; Railway trial credits expire after 30 days. Therefore **Supabase Free + Render Free + Vercel Hobby / Cloudflare Pages** is the most reliable zero-card stack.

---

## 4. Production Security Hardening Checklist

1. **Isolated JWT Secrets:** `USER_JWT_SECRET` and `ADMIN_JWT_SECRET` MUST be distinct 256-bit random values; production startup fails fast if identical or weak.
2. **Strict CORS:** Never use `*` in production; set `CORS_ORIGIN` to the exact HTTPS Web Admin origin.
3. **TLS Everywhere:** Keep `SUPABASE_DB_SSL=require` (or `verify-full` with CA cert) and enforce HTTPS on public endpoints. For Android release builds, disable cleartext traffic in `network_security_config.xml`.
4. **No Demo Credentials in Production:** `SEED_DEMO` defaults to `false` in production and `/api/v1/auth/guest` is disabled when `NODE_ENV=production`.
5. **Android Release Signing:** Create a dedicated release keystore outside the repo (`android/key.properties`, git-ignored) and replace the debug signing placeholder in `android/app/build.gradle.kts` before Play Store / release distribution.
