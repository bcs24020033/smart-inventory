# Smart Inventory — Technical Research
## 09. Free-First Hosting & Deployment Architecture Research (Late 2026)

- **Date:** `2026-12-12`
- **Governance Note:** No external cloud deployment or Git push is executed without explicit user authorization (§17). All deployment artifacts (`Dockerfile`, `render.yaml`, `.env.example`, Cloudflare Pages config) are prepared ready-to-deploy.

---

## 1. Verified 2026 Free-Tier Platform Matrix

| Platform | Role | 2026 Verified Free Limits | Card Needed? | Key Restrictions / Caveats |
| :--- | :--- | :--- | :---: | :--- |
| **Cloudflare Pages** *(Selected for Web Admin)* | React Web Admin Static SPA + HTTPS CDN | **Unlimited** static requests & bandwidth; `500` builds/mo; `100` custom domains; auto TLS | No | Edge Functions capped at `10 ms` CPU — fine because our Fastify API runs separately |
| **Render (Hobby)** *(Selected for Backend API)* | Traditional persistent Node.js Fastify API + Auto HTTPS | `512 MB` RAM, shared CPU, `750` free hours/mo, `5 GB/mo` outbound bandwidth (reduced April 2026) | No (suspends at cap) | Spins down after **`15 min`** idle (~30–60s cold start); **ephemeral local disk** (SQLite file wiped on spin-down — MUST use external DB in cloud!); free Render Postgres expires in `30` days |
| **Neon (Free)** *(Selected for Cloud Central DB)* | Serverless PostgreSQL | **`1 GB`/project** (upgraded Oct 2026), `100` projects, `100` CU-hrs/mo (~`400` active hrs @ `0.25` CU), `5 GB` egress, **no expiry** | No | Scales to zero after `5 min` idle (auto-wakes on query); includes `5 GB` S3-compatible Object Storage |
| **Supabase (Free)** *(Alternative)* | Managed Postgres + Storage | `500 MB` DB, `2` active projects, `1 GB` file storage, `5 GB` egress | No | **Pauses after `7` days inactivity** (manual dashboard unpause required) |
| **Vercel (Hobby)** *(Rejected)* | Frontend + Serverless Node | `100 GB` Fast Data Transfer, `1M` invocations | No | **Strictly non-commercial** terms of service |

---

## 2. Recommended Free-First Deployment Topology

1. **React Web Admin (`web_admin/`):** Deploy `npm run build` (`dist/`) to **Cloudflare Pages** (zero bandwidth anxiety, instant global HTTPS, zero cold start, `VITE_API_BASE_URL=https://<render-service>.onrender.com/api/v1`).
2. **Backend REST API (`backend/`):** Deploy Node.js 26 Fastify service to **Render** via `Dockerfile` / `render.yaml` (`NODE_ENV=production`, `JWT_SECRET`, `CORS_ORIGIN`, `DATABASE_URL`).
3. **Central Database:**
   - **Local / University Live Demo:** Zero-dependency local SQLite file (`backend/data/smart_inventory.db` via `node:sqlite` WAL mode) — starts in `<1s`, works offline on localhost/LAN without internet dependencies!
   - **Cloud Production:** Connect to **Neon Serverless PostgreSQL** (zero 30-day expiry, zero 7-day manual unpause, persistent across Render container restarts).
4. **File Uploads:** Local disk `backend/uploads/` for local/demo runs; Neon `5 GB` S3-compatible object storage (or Cloudflare R2) for cloud deployments so uploads survive Render spin-downs.

---

## 3. Security & Backup Checklist for Cloud Deployment

- Never commit `.env` or real `JWT_SECRET` (only `.env.example` committed).
- Enforce HTTPS only (`Strict-Transport-Security`, restricted `CORS_ORIGIN` matching Cloudflare Pages domain).
- Automated daily backup: `sqlite3` online backup / Neon 6-hour instant restore + manual snapshot before migrations.
