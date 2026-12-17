# Smart Inventory — Remaining Project Owner Actions

**Prepared Date:** `2026-12-17`  
**Verified Git Branch / HEAD:** `feature/streamlit-web-admin-migration` @ `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`

All safe local documentation, test reconciliation, Streamlit screenshot capture, PDF generation, and audit verification work is complete. The actions below strictly require **project owner input, device access, or explicit authorization**.

---

## Mandatory Actions Before Final Academic Submission

### 1. Supply Real Team Information & Peer Evaluation
- Edit `docs/final_handover/MAD_TECHNICAL_REPORT.md` (Section `1.1`) to replace:
  - `[Group Member 1..4 Name]`
  - `[Student ID]`
  - `[To be completed by team]` (roles and individual contributions)
- Complete the course's separate **Weekly Progress Updates** (`5%`) and **Peer Evaluation** (`5%`) forms outside the repository.

### 2. Capture the `8` Missing Flutter Mobile Screenshots
- Start an Android Emulator (or connect an Android device) and launch `build/app/outputs/flutter-apk/app-debug.apk` (or `flutter run`).
- Capture the `8` screens listed in `docs/final_handover/SCREENSHOT_AND_EVIDENCE_CHECKLIST.md` into `docs/final_handover/screenshots/`:
  1. `mobile_01_login.png`
  2. `mobile_02_dashboard.png`
  3. `mobile_03_inventory.png`
  4. `mobile_04_product_detail.png`
  5. `mobile_05_camera_submission.png`
  6. `mobile_06_gps_facility_map.png`
  7. `mobile_07_offline_sync.png`
  8. `mobile_08_notifications.png`
- Embed the captured screenshots into Section `6.1` of `docs/final_handover/MAD_TECHNICAL_REPORT.md`.

### 3. Regenerate the Final Submission PDF
- Re-export `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` from the finalized `MAD_TECHNICAL_REPORT.md` after completing Actions #1 and #2, and visually inspect all pages before uploading.

### 4. Review, Commit & Publish to GitHub
- Review `git status --short` and `git diff` to confirm all changes are expected and zero secrets are included (`git check-ignore -v backend/.env streamlit_admin/.streamlit/secrets.toml`).
- Commit the SEC-ST-003 remediation, test suites, screenshots, and final handover documentation on `feature/streamlit-web-admin-migration`.
- Push `feature/streamlit-web-admin-migration` to `origin` (`https://github.com/bcs24020033/smart-inventory`) and merge/push to `main` if desired for final course grading.

### 5. Upload Academic Submission Package
- Upload the finalized `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf` and `build/app/outputs/flutter-apk/app-debug.apk` (or a newly built cloud/release APK if deploying publicly) to the official CSS3344 submission portal / Google Drive folder.

---

## Optional Actions (Require Separate Explicit Owner Authorization)

### 6. Production Supabase RLS Runtime Activation (`SEC-ST-003`)
1. Back up production Supabase PostgreSQL database.
2. Confirm the exact runtime login role (`SELECT current_user, rolbypassrls FROM pg_roles WHERE rolname = current_user;`).
3. Review and apply `docs/final_security/proposed_004_grant_app_role.sql` (adjust grantee if not `postgres`).
4. Review and apply `docs/final_security/proposed_005_workspaces_owner_rls_policy.sql`.
5. Set `DB_USE_APP_ROLE=true` in production Node.js Backend and Streamlit Cloud Secrets, restart services, and run smoke verification (rollback instantly by setting `DB_USE_APP_ROLE=false`).

### 7. Free-First Public Cloud Deployment
1. Update `render.yaml` to remove the legacy React `smart-inventory-web-admin` static entry, configure explicit `CORS_ORIGIN`, and document `DB_USE_APP_ROLE`.
2. Deploy Node.js User Backend (`server.js`) and Admin Backend (`adminServer.js`) on Render Free or Railway Free with dashboard secrets (`DATABASE_URL`, distinct `>=32`-char `USER_JWT_SECRET` / `ADMIN_JWT_SECRET`).
3. Deploy `streamlit_admin/app.py` on **Streamlit Community Cloud** from GitHub with `DATABASE_URL`, `SUPABASE_DB_SSL="require"`, and `DB_USE_APP_ROLE` in App Settings -> Secrets (confirming `.streamlit/config.toml` resolution).
4. If distributing the mobile APK against public cloud APIs, rebuild with `--dart-define=API_BASE_URL=https://<user-api>/api/v1 --dart-define=ADMIN_API_BASE_URL=https://<admin-api>/api/v1` (and configure a real release keystore in `android/app/build.gradle.kts` if building `--release`).
