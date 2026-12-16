# Smart Inventory — Deployment Preparation Guide (Free-First)

> **Governance Notice:** This guide prepares Smart Inventory for local, containerized, and free-tier cloud deployment. No external deployment, store publishing, or secret injection has been executed automatically.

---

## 1. Architecture Overview

| Component | Runtime / Build Output | Recommended Free-First Host | Local Default |
|---|---|---|---|
| **Backend REST API + Central SQLite DB** | Node.js 24+ (`node:sqlite` + Fastify 5) | Docker / Render Free Web Service / Railway Trial | `http://localhost:4000/api/v1` |
| **React Web Admin** | Vite static bundle (`web_admin/dist/`) | Render Static Site / Cloudflare Pages / Vercel Hobby | `http://localhost:5173` |
| **Flutter Android Mobile App** | Android APK (`build/app/outputs/flutter-apk/app-debug.apk` or signed release AAB) | Internal sideload / Play Internal Testing | Emulator `10.0.2.2:4000/api/v1` |

---

## 2. Local Development Startup (3-Tier Stack)

### 2.1 Backend API + Central SQLite Database
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
copy .env.example .env
npm ci
npm start
```
Verify health:
```powershell
Invoke-RestMethod http://127.0.0.1:4000/api/v1/health
```

### 2.2 React Web Admin Console
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
copy .env.example .env
npm ci
npm run dev
```
Open `http://localhost:5173` in a browser.

### 2.3 Flutter Android App
- **Android Emulator** (uses default `http://10.0.2.2:4000/api/v1`):
  ```powershell
  cd C:\Users\Ling\StudioProjects\smart_inventory
  flutter run
  ```
- **Physical Android Device on LAN** (or production HTTPS backend):
  ```powershell
  flutter run --dart-define=API_BASE_URL=https://api.your-domain.com/api/v1
  ```
- **Debug APK Build:**
  ```powershell
  flutter build apk --debug
  ```
- **Release APK / AAB Build (requires Android keystore):**
  ```powershell
  flutter build appbundle --release --dart-define=API_BASE_URL=https://api.your-domain.com/api/v1
  ```
  > Never pass `--dart-define=ENABLE_QA_TOOLS=true` in production builds; QA role simulation and mock transport selectors remain disabled (`false`) by default (`AUD-CRIT-03`).

---

## 3. Containerized Deployment (Docker)

```bash
cd backend
docker build -t smart-inventory-api:1.0.0 .
docker run -d \
  --name smart-inventory-api \
  -p 4000:4000 \
  -v smart_inv_data:/data \
  -v smart_inv_uploads:/uploads \
  -e JWT_SECRET="$(openssl rand -hex 32)" \
  -e CORS_ORIGIN="https://admin.your-domain.com" \
  smart-inventory-api:1.0.0
```
- The container runs as non-root `appuser`.
- Built-in `HEALTHCHECK` polls `http://127.0.0.1:4000/api/v1/health` every 30s.
- Mount `/data` and `/uploads` on persistent volumes so SQLite WAL state and uploaded product images survive restarts.

---

## 4. Free-Tier Cloud Deployment Blueprints

### 4.1 Render (Blueprint Included: `render.yaml`)
1. Push the repository to a private Git repository.
2. In Render Dashboard -> **New + -> Blueprint**, select `render.yaml`.
3. Render provisions:
   - `smart-inventory-api` (Docker runtime, auto-generated `JWT_SECRET`, `/api/v1/health` check).
   - `smart-inventory-admin` (Static Site from `web_admin/dist` with SPA rewrite `/* -> /index.html`).
4. Update `CORS_ORIGIN` on the API service and `VITE_API_BASE_URL` on the static site to match their exact `https://*.onrender.com` URLs.
5. **SQLite Persistence Caveat on Free Tier:** Render's free tier uses an ephemeral filesystem that resets on redeploy/sleep. For durable free-tier cloud persistence, attach a Render Persistent Disk (Starter) OR swap the database adapter to free-tier managed PostgreSQL (Neon / Supabase) using the identical schema DDL in `backend/src/db/schema.js`.

### 4.2 Cloudflare Pages (Alternative for React Web Admin)
- **Root directory:** `web_admin`
- **Build command:** `npm ci && npm run build`
- **Output directory:** `dist`
- **Environment variable:** `VITE_API_BASE_URL=https://smart-inventory-api.onrender.com/api/v1`

---

## 5. Production Security Hardening Checklist

Before exposing Smart Inventory to real production traffic:
1. **TLS/HTTPS Everywhere:** Terminate TLS 1.3 at the reverse proxy/edge (Render/Cloudflare/Nginx). Remove cleartext `localhost`/`10.0.2.2` exceptions from `android/app/src/main/res/xml/network_security_config.xml` for release builds (`cleartextTrafficPermitted="false"` globally).
2. **Strong Secrets:** Replace the default development `JWT_SECRET` with a 256-bit cryptographically random secret stored in the platform secret manager.
3. **Seeded Accounts:** Disable or replace the 4 seeded demo accounts (`SmartInv2026!`) before production onboarding, or force immediate password rotation on first login.
4. **Strict CORS:** Never use `CORS_ORIGIN=*` in production; allow only the exact Web Admin HTTPS origin.
5. **Rate Limiting & Reverse Proxy:** Enable reverse-proxy rate limiting on `/api/v1/auth/login` and `/api/v1/sync/mutations` (in addition to backend security headers `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`).
6. **Android Signing & ProGuard/R8:** Configure a release keystore in `android/key.properties` (never committed to Git) and enable R8 shrinking/obfuscation.
7. **F2.1 Database Approval Gate:** Once human Gate 1 & Tier-2 Gate 2 sign-off is formally granted, implement Flutter Drift F2.2 SQLite persistence to replace the pre-F2.2 atomic JSON disk repository (`LocalFileInventoryRepository`).
