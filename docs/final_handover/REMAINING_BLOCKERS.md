# Smart Inventory — Remaining Blockers & Owner-Only Actions

There are **zero open engineering, compilation, schema, or automated test blockers** inside the codebase (166 / 166 automated tests PASS, fresh Debug APK built & verified on `emulator-5554`). All remaining items below are strictly external, credential-gated, hardware-gated, or academic actions reserved for the Project Owner:

| # | Item | Classification | Current State | Owner Action Required |
|---|---|---|---|---|
| 1 | **Team Metadata & Public GitHub URL in Technical Report** | Academic / Submission | Explicit non-fabricated placeholders in `docs/final_handover/MAD_TECHNICAL_REPORT.md` | Replace `[Group Member Name]`, `[Student ID]`, `[Contributions]`, and `[INSERT PUBLIC GITHUB REPOSITORY URL BEFORE FINAL SUBMISSION]`, then re-run PDF generation |
| 2 | **Push Source Code to Public GitHub Repository** | Governance Boundary | Local commits only (remote push intentionally withheld) | Review local commits, verify zero `.env`/secret files, push to public GitHub repo |
| 3 | **Upload APK + Final PDF to Google Drive** | Academic Submission | External cloud upload intentionally withheld | Upload `build/app/outputs/flutter-apk/app-debug.apk` and finalized `Smart_Inventory_MAD_Technical_Report.pdf` to the course Google Drive folder |
| 4 | **Physical Android Handset Hardware QA** | Hardware Availability (`IMPLEMENTED BUT NOT VERIFIED`) | Verified on Android API 37 Emulator (`emulator-5554`) | Install Debug APK on a physical Android 10+ handset to verify real Camera shutter, Gallery picker, physical GPS fix, and offline airplane-mode reconnect |
| 5 | **Live Remote Supabase Cloud Provisioning** | External Cloud Credentials (`BLOCKED BY EXTERNAL REQUIREMENT`) | Migrations `001`–`003`, RLS, and Full HTTP E2E verified on real PostgreSQL 17 (`PGlite`) | Create Supabase project, set `DATABASE_URL` & `DB_DRIVER=postgres` in `backend/.env`, run `cd backend && npm run migrate`, and verify `/api/v1/health` reports `dbDriver: "postgres"` |
| 6 | **Release Signing Key & Google Play Store Publication (+5% Bonus)** | Governance / External Account (`BLOCKED BY EXTERNAL REQUIREMENT`) | Release keystore intentionally not generated | If pursuing the +5% Bonus, generate release keystore securely outside Git, configure `android/key.properties`, build signed AAB/APK, and publish |
| 7 | **Weekly Progress Updates (5%) & Peer Evaluation (5%)** | External Course Submissions (`BLOCKED BY EXTERNAL REQUIREMENT`) | Outside codebase scope | Submit via course LMS / Google Forms per instructor schedule |
