# 09 — Deployment Preparation Report

**Policy:** Free-First, Local Preparation Only — **ZERO unauthorized external deployments, cloud pushes, store submissions, or committed secrets.**  
**Status:** **PREPARED & VERIFIED LOCALLY**

---

## 1. Deployment Artifacts Created

| Artifact | Path | Purpose |
|---|---|---|
| **Backend Production Dockerfile** | `backend/Dockerfile` | Lightweight `node:24-alpine` image (built-in `node:sqlite`), non-root `appuser`, persistent `/data` & `/uploads` mount points, HTTP `/api/v1/health` `HEALTHCHECK` |
| **Backend Env Template** | `backend/.env.example` | Documents `NODE_ENV`, `HOST`, `PORT`, `DB_PATH`, `UPLOAD_DIR`, `JWT_SECRET`, `ACCESS_TOKEN_TTL_SECONDS`, `REFRESH_TOKEN_TTL_SECONDS`, `CORS_ORIGIN` (placeholders only) |
| **Web Admin Env Template** | `web_admin/.env.example` | Documents `VITE_API_BASE_URL` |
| **Render Free-Tier Blueprint** | `render.yaml` | Declarative Infrastructure-as-Code for Render Free Docker Web Service (`smart-inventory-api`) + Render Free Static Site (`smart-inventory-admin`) with SPA rewrite & auto-generated `JWT_SECRET` |
| **Deployment Guide** | `docs/DEPLOYMENT_GUIDE.md` | Step-by-step instructions for local 3-tier startup, Docker run, Render Blueprint, Cloudflare Pages alternative, Android release AAB build, and production security checklist |

---

## 2. Free-First Hosting Options Documented

1. **Local / LAN Self-Hosted (Zero Cost):** Direct Node.js + Vite + Flutter APK or Docker container with persistent volume.
2. **Render Free Tier (`render.yaml`):** Docker web service for backend + free static site for React Web Admin (documented free-tier ephemeral disk caveat and persistent disk / free Neon or Supabase PostgreSQL upgrade path).
3. **Cloudflare Pages / Vercel Hobby (Zero Cost):** Drop-in static hosting for `web_admin/dist`.
4. **Android Internal Distribution:** `build\app\outputs\flutter-apk\app-debug.apk` built locally; release AAB requires operator's Android signing keystore (`android/key.properties`, intentionally excluded from repository).
