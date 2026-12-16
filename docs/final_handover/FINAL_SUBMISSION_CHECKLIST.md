# Smart Inventory — Final Submission Checklist (CSS3344 MAD Assignment)

Use this checklist before finalizing GitHub push and Google Drive submission.

---

## 1. Engineering & Verification Artifacts (Completed Automatically)

- [x] **All 6 MAD Essential Features Implemented & Verified:** Secure Auth, MVVM Reactive Dashboard, Location-Aware GPS Facility Map, Interactive Camera/Gallery Data Submission + Validation, Local Offline Caching (SQLite + Drift v2), and Asynchronous Notifications.
- [x] **Architecture A Dual-Backend Topology:** User Backend (`:4000`) & Independent Admin Backend (`:4001`) with realm-isolated JWT audiences & role enforcement.
- [x] **Unified Async PostgreSQL 17 + SQLite Backend:** All 9 routes/services, `rbac.js`, `seed.js`, and `app.js` refactored to async `DatabaseAdapter`; strict PG `GROUP BY`/`HAVING` fixed; OID-based row normalization verified.
- [x] **Supabase PostgreSQL 17 Migrations (`001`–`003`) & RLS:** Verified idempotent with 26 tables, Groups A/B/C & non-empty barcode indexes, PL/pgSQL immutability triggers, RLS isolation, and Full HTTP E2E on real PostgreSQL 17 (`PGlite`).
- [x] **Local Mobile SQLite + Drift v2 (`SmartInventoryDatabase`):** 21 tables, 3 DAOs, WAL + FK, `v1 -> v2` migration, automatic corrupt-file quarantine/rebuild, incremental `?since=` cursors, and 409 Keep-Server / Rebase-Retry.
- [x] **Compulsory Web Admin Portal (`web_admin/`):** React 18 + TypeScript + Vite (`tsc --noEmit` 0 errors, Vitest `21/21 PASS`, `vite build` PASS).
- [x] **Automated Regression Suite (`166 / 166 PASS`):** Backend `33/33`, Web Admin `21/21`, Flutter `111/111`, Live Cross-Platform Flutter <-> Backend E2E `1/1`.
- [x] **Installable Android Debug APK Built & Verified on Emulator (`emulator-5554`, API 37):**
  - Path: `build/app/outputs/flutter-apk/app-debug.apk`
  - Size: `200,261,767` bytes
  - SHA-256: `319069D7385FF78A34C668C59CB634BD591CF78380916A760B60CE3AAF648353`
- [x] **Technical Report Markdown & PDF Generated:**
  - Markdown: `docs/final_handover/MAD_TECHNICAL_REPORT.md`
  - PDF: `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` (`511,318` bytes)
- [x] **All 9 Final Handover Reports Created/Updated in `docs/final_handover/`.**
- [x] **Secret Hygiene Verified:** Zero `.env` files, real passwords, API keys, or release keystores committed.

---

## 2. Owner Finalization Actions Before Submission

- [ ] **Fill Academic Metadata:** Open `docs/final_handover/MAD_TECHNICAL_REPORT.md` and replace `[Group Member 1..4 Name]`, `[Student ID]`, `[To be completed by team]`, and `[INSERT PUBLIC GITHUB REPOSITORY URL BEFORE FINAL SUBMISSION]`.
- [ ] **Regenerate Final PDF:** After filling team metadata & GitHub URL, regenerate `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf`.
- [ ] **Physical Android Device Smoke Check (Recommended):** Install `build/app/outputs/flutter-apk/app-debug.apk` on a real Android 10+ handset and verify live Camera, Gallery, GPS, and airplane-mode offline sync.
- [ ] **Optional Live Supabase Cloud Connection:** Provision Supabase project, configure `backend/.env` (`DB_DRIVER=postgres`, `DATABASE_URL`), run `cd backend && npm run migrate`, and verify `/api/v1/health` returns `dbDriver: "postgres"`.
- [ ] **Commit & Push to Public GitHub Repository:** Review `git status`, commit finalized changes, and push to the public GitHub repository URL included in the PDF.
- [ ] **Upload to Course Google Drive Folder:** Upload `app-debug.apk` (or signed release APK if pursuing +5% bonus) and the finalized `Smart_Inventory_MAD_Technical_Report.pdf`.
- [ ] **Submit Weekly Progress Updates (5%) & Peer Evaluation (5%)** via the course LMS.
