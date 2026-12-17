# Smart Inventory — Final Submission-Readiness Assessment & Checklist

**Assessment Date:** `2026-12-17`  
**Course:** CSS3344 Mobile Application Development (SEP 2025/2026)  
**Verified Git Branch / HEAD:** `feature/streamlit-web-admin-migration` @ `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`

> **Classification Legend:**
> - **`READY`** — Complete and verified.
> - **`READY WITH CONDITIONS`** — Completed, but requires specified owner input, approval, or configuration.
> - **`BLOCKED`** — Cannot proceed without explicit approval or external action.
> - **`NOT TESTED`** — Insufficient live/runtime verification evidence for that scope.

---

## 1. Engineering Completion vs. Academic Submission Readiness

- **Engineering Implementation & Local Verification:** **`READY`** (subject to optional production RLS activation and public hosting deployment if required).
- **Final Academic Submission Package:** **`READY WITH CONDITIONS`** — blocked from final course upload only by owner-provided team information, `8` missing Flutter mobile screenshots (followed by PDF regeneration), and GitHub commit/push approval.

---

## 2. Comprehensive 13-Point Submission-Readiness Matrix

| # | Assessment Item | Classification | Verified Evidence & Exact Conditions / Blockers |
|---|---|---|---|
| 1 | **Flutter Mobile Application** | **READY WITH CONDITIONS** | All 6 essential MAD features & 12 audited criteria implemented (`lib/`, `android/`); `116` passed / `1` env-gated skip (`0` failures); `flutter analyze --no-pub` has `0` errors / `0` warnings; `app-debug.apk` (`200.26 MB`) built. **Conditions:** Release `build.gradle.kts` currently uses debug signing; default API URLs target `10.0.2.2:4000/:4001` (cloud rebuild requires `--dart-define`). |
| 2 | **Backend (Node.js Dual APIs)** | **READY WITH CONDITIONS** | Architecture A User (`:4000`, `46` routes) & Admin (`:4001`, `52` routes) backends pass `42/42` tests with `0` `npm audit` vulnerabilities and full route-level RLS wiring (`44` workspace-scoped endpoints / `78` registrations). **Conditions:** Public hosting not yet activated; `render.yaml` needs cleanup from legacy React config; `/tmp/uploads` is ephemeral on free PaaS. |
| 3 | **Streamlit Web Admin** | **READY WITH CONDITIONS** | All `11` admin pages, scrypt/GoTrue auth, live revocation checks, per-session state isolation, and RLS context wiring pass `33/33` pytest tests and `compileall`; `7` real local screenshots captured. **Conditions:** Not yet deployed on Streamlit Community Cloud; `pip-audit` not installed locally; minor non-blocking `rowcount` observation in `admin_service.py:176`. |
| 4 | **Database (SQLite/Drift v2 + Supabase PG17)** | **READY WITH CONDITIONS** | Local Drift v2 (`21` tables, `3` DAOs, WAL, corruption quarantine) and isolated PG17 migrations `001`–`003` (`26` tables, `21` forced RLS policies) verified. **Conditions:** Production Supabase runtime currently uses `DB_USE_APP_ROLE=false` (unapproved `proposed_004`/`005`); free-tier Supabase auto-pauses after `7` days idle. |
| 5 | **Security** | **READY WITH CONDITIONS** | All `16/16` isolated PG17 RLS scenarios, JWT audience separation, RBAC, BOLA/BFLA, `SEC-01..04`, `SEC-ST-001..006`, and `0` tracked secrets verified. **Condition / Blocker:** Production Supabase RLS activation (`proposed_004`, `proposed_005`, `DB_USE_APP_ROLE=true`) is **NOT APPROVED** and remains blocked on explicit owner sign-off. |
| 6 | **Testing** | **READY** *(local & isolated)* | Reconciled in `TEST_COUNT_RECONCILIATION_REPORT.md`: **`191` active-stack passed / `1` env-gated skip** (`116` Flutter + `42` Backend + `33` Streamlit) + `21` legacy `web_admin` = **`212` unique passed cases (`0` failed)**; `16/16` isolated PG17 RLS scenarios PASS (non-additive subset). *(Note: live public hosting & production DB testing are `NOT TESTED`.)* |
| 7 | **Technical Report (`MAD_TECHNICAL_REPORT.md`)** | **READY WITH CONDITIONS** | Complete 12-section report updated with Streamlit architecture, ERD, reconciled test counts, accurate security/deployment status, `7` real Streamlit screenshots, and `11` references. **Conditions:** Owner must populate team names/IDs/contributions and insert `8` Flutter mobile screenshots. |
| 8 | **PDF (`Smart_Inventory_MAD_Technical_Report.pdf`)** | **READY WITH CONDITIONS** | Generated (`12` pages, `2.22 MB`, `7` embedded PNGs, running headers/page numbers, `0` missing markers verified via `pypdf`). **Condition:** Must be regenerated after owner supplies team info and mobile screenshots. |
| 9 | **Screenshots & Visual Evidence** | **READY WITH CONDITIONS** | **`7 / 7` Streamlit Web Admin screenshots** captured live and embedded. **Condition:** **`8 / 8` Flutter Android mobile screenshots** are `MISSING` (no ADB emulator/device attached during this pass; tracked in `SCREENSHOT_AND_EVIDENCE_CHECKLIST.md`). |
| 10 | **Team Information** | **BLOCKED** | Team member names, student IDs, roles, individual contributions, and peer evaluation forms cannot be fabricated and require direct input from the project owner/group members. |
| 11 | **GitHub Repository** | **BLOCKED** | Local branch `feature/streamlit-web-admin-migration` (`b1bf236`) has no upstream tracking branch and contains uncommitted SEC-ST-003 remediation & final documentation deliverables; `origin/main` (`7b19f77`) is behind. Commit/push/merge requires explicit owner approval. |
| 12 | **Public Deployment** | **NOT TESTED** *(Activation `BLOCKED`)* | Deployment artifacts exist (`backend/Dockerfile`, `streamlit_admin/`, `render.yaml` needing update), but zero public services are deployed and no public HTTPS endpoints have been tested. |
| 13 | **Final Academic Submission (Overall)** | **READY WITH CONDITIONS** | Engineering, security remediation (local/isolated), automated verification, Streamlit visual evidence, and core technical report are complete. Final course submission awaits owner completion of Items #9 (`8` mobile screenshots), #10 (team metadata), #8 (PDF re-export), and #11 (GitHub commit/push). |
