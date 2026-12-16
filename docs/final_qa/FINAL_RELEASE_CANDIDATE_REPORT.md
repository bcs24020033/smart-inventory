# Smart Inventory — Final Release Candidate Sign-Off Report

**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Course:** CSS3344 Mobile Application Development (MAD)  
**Audit Date:** 2026-12-16  
**Release Candidate Artifact:** `build/app/outputs/flutter-apk/app-debug.apk` (synced to `build/google_drive_submission_package/Smart_Inventory_app-debug.apk`)  
- **Size:** `200,261,767` bytes (`190.98 MiB`)  
- **SHA-256:** `09B2B54816D0890B6D6D5EC218414388221ADC162A1840C1243EDCA0B377BE52`

---

## 1. Independent QA Auditor Final Verdict

### **VERDICT: QUALIFIED ACCEPTANCE (RELEASE CANDIDATE READY)**

The Smart Inventory application passes **every permitted automated, integration, security, performance, database-parity, and live Android 17 emulator verification gate** with **194 / 194 automated tests passing (0 failures)**, **0 open Critical or High defects**, **0 emulator crashes or layout overflows**, and **0 Supabase Cloud pollution**.

Acceptance is formally **QUALIFIED** (not unconditional production release) because four explicitly out-of-scope / hardware-gated activities remain the responsibility of the project owners prior to final academic hand-in or public deployment.

---

## 2. Release Gate Scorecard

| Gate | Criteria | Evidence | Verdict |
| :--- | :--- | :--- | :---: |
| **Gate A — Functional & Contract Quality** | 0 open Critical/High defects; all 6 MAD features implemented & verified | 4 genuine defects (`QA-DEF-001`..`004`) found, repaired, and regression-verified | **PASS** |
| **Gate B — Automated Regression Stability** | 100% pass across Flutter, Backend, Web Admin, and PG 17 QA suites | **194 / 194 PASS** (`116` Flutter + `1` Live E2E + `35` Backend + `21` Web Admin + `21` PG17 QA) | **PASS** |
| **Gate C — Live Android Emulator Execution** | Fresh APK runs Dual Login, Admin Console, User App, GPS, Native OS Notification, Landscape, Dark Mode, Cold Restart with 0 crashes | Verified live on `emulator-5554` (Pixel 10 Pro XL API 37); `logcat` = **0 crashes / 0 overflows** | **PASS** |
| **Gate D — Security & Multi-Tenant Isolation** | Separate JWT realms (`4000`/`4001`), BOLA `403`, STAFF Admin `403`, Forced PG RLS, Secret hygiene | All `SEC-01`..`SEC-13` PASS; 21 forced RLS policies confirmed on Supabase Cloud PG 17.12 | **PASS** |
| **Gate E — Supabase Cloud Preservation** | Zero test writes or schema corruption on live Supabase Cloud | Read-only audit confirmed 26 tables, Migrations 001–003 intact, 0 QA test rows | **PASS** |
| **Gate F — Physical Device & Human UAT** | Real physical Android phone testing + external human UAT sign-off | No physical device attached; no external human testers available | **NOT TESTED (Owner Action)** |
| **Gate G — Public Hosting & Release Signing** | Live public HTTPS deployment + Play Store `.jks` release signing | Blueprints (`render.yaml`, `Dockerfile`, `vercel.json`) ready; Debug APK only | **NOT DEPLOYED / NOT SIGNED (Owner Action)** |

---

## 3. Mandatory Owner Pre-Submission Checklist

Before submitting the assignment to LMS / Google Drive and merging to GitHub `main`, the project owners must complete:

1. **Physical Device Smoke Check:** Install `Smart_Inventory_app-debug.apk` on a real Android phone to verify real camera autofocus/capture, real outdoor GPS fix, and physical usability.
2. **Human UAT & Academic Metadata:** Record real team member names, student IDs, contribution percentages, and physical-device screenshots in `docs/MAD_TECHNICAL_REPORT.md` and regenerate the final PDF if needed.
3. **Git Review & Merge:** Review local branch `feat/cloud-supabase-drift-gate1-5` commits (`git log`), verify `backend/.env` remains excluded, and merge/push to GitHub `main` when ready.
4. **Optional Public Cloud Deployment:** If live public URLs are required for grading demo, deploy `backend` (`render.yaml` / `Dockerfile`) and `web_admin` (`vercel.json`) with strong production JWT secrets and HTTPS enabled.
