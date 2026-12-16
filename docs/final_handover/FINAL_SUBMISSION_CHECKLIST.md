# Smart Inventory — Final Submission Checklist (CSS3344 MAD Assignment)

Use this checklist before finalizing GitHub merge/push to `main` and Google Drive upload.

---

## 1. Completed & Verified Engineering Deliverables

- [x] **Live Supabase Cloud Database (Gate 7 COMPLETE):** Frankfurt PostgreSQL 17.12 (`aws-0-eu-central-1.pooler.supabase.com:5432`), migrations `001`–`003` applied & idempotent (`26` tables, `242` columns, `21` forced RLS policies under `smart_inventory_app`, `7` seeded UOMs, `4` unit conversions, `0` leaked credentials).
- [x] **Architecture A Dual Backends Connected to Live Supabase Cloud:** User Backend (`:4000`, `smart-inventory-user`) + Independent Admin Backend (`:4001`, `smart-inventory-admin`) sharing one PostgreSQL pool (`PG_POOL_MAX=5`); Admin Backend rejects Guest/Register/STAFF/demoted refresh with `HTTP 403`.
- [x] **Mobile Dual Login (User Login 4000 + Admin Login 4001) & Dedicated Mobile Admin Console:** Isolated `AuthRealm.user` / `AuthRealm.admin` storage keys & JWT audiences, `LoginView` portal selector, `AdminPortalViewModel`, and 4-tab responsive Liquid Glass `MobileAdminConsoleView`.
- [x] **All 6 MAD Essential Features Verified:** Secure Auth, MVVM Reactive Dashboard, Location-Aware GPS Facility Map, Camera/Gallery Data Submission + Validation, Local Offline Caching (SQLite + Drift v2, 21 tables), and Asynchronous Notifications.
- [x] **Compulsory Web Admin Portal (`web_admin/`):** TypeScript `tsc --noEmit` (0 errors), Vitest `21/21 PASS`, Vite production build (`307.52 kB` JS, `8.18 kB` CSS), SEC-02 in-memory token hardening.
- [x] **Complete Automated Regression Suite (`172 / 172 PASS, 0 failures`):**
  - Backend: `35 / 35 PASS`
  - Web Admin: `21 / 21 PASS`
  - Flutter Unit/Widget/Drift/Dual-Login: `115 / 115 PASS`
  - Live Cross-Platform Flutter <-> Backend HTTP E2E: `1 / 1 PASS`
  - `dart analyze lib/ test/`: `0 errors, 0 warnings`
- [x] **Installable Android Debug APK Built & Live Emulator Verified (`emulator-5554`, Pixel 10 Pro XL API 37.0):**
  - Path: `build/app/outputs/flutter-apk/app-debug.apk`
  - Size: `200,261,767` bytes (`190.98 MB`)
  - SHA-256: `626003110924C1B68E553A6A6828FFCC4CEF8AE3378DD5AF4D3291DF9F58C03D`
  - Verified User Login (`10.0.2.2:4000`), Admin Login (`10.0.2.2:4001`), and live connectivity to Dual Backends on Supabase PG 17.12.
- [x] **Free-First Cloud Deployment Manifests Prepared (Zero Bank Card):** `render.yaml`, `backend/Dockerfile`, `web_admin/vercel.json`, `docs/DEPLOYMENT_GUIDE.md` (honestly marked **NOT YET PUBLICLY DEPLOYED**).
- [x] **Technical Report Markdown & Regenerated PDF:** `docs/final_handover/MAD_TECHNICAL_REPORT.md` + `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf`.
- [x] **Local Submission Staging Folder Ready** (without uploading to Google Drive) & **Secret Hygiene Verified** (`backend/.env` git-ignored, zero secrets tracked).

---

## 2. Human / Owner Final Actions Before External Submission

- [ ] **Fill Academic Metadata:** Replace `[Group Member 1..4 Name]` and `[Student ID]` placeholders in `docs/final_handover/MAD_TECHNICAL_REPORT.md` and re-export PDF.
- [ ] **Approve & Push to GitHub `main`:** Review local branch `feat/cloud-supabase-drift-gate1-5`, merge/push to `https://github.com/bcs24020033/smart-inventory` (`main`).
- [ ] **Optional Free-Tier Public Hosting Activation:** Connect Render Blueprint (`render.yaml`) and/or Vercel (`web_admin/vercel.json`) with Supabase `DATABASE_URL` secret.
- [ ] **Optional Physical Android Device Test & Release Signing:** Test APK on a real Android 10+ phone; create an authorized release keystore if submitting a signed release build.
- [ ] **Upload to Course Google Drive Folder:** Upload `app-debug.apk` and finalized `Smart_Inventory_MAD_Technical_Report.pdf`.
