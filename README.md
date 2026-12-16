# Smart Inventory — Offline-First Inventory & Expiration Tracker

> Multi-tenant, offline-first inventory management and FEFO expiration tracking platform developed for **CSS3344 Mobile Application Development (SEP 2025/2026)**.

---

## 1. Project Overview

**Smart Inventory** helps clinics, pharmacies, warehouses, and retail operators manage stock levels, batches, expiration dates (FEFO — First-Expired, First-Out), transfers, and multi-workspace team governance even in unreliable network conditions.

Key engineering pillars:
- **Offline-First Mobile Resilience:** Local relational **SQLite + Drift v2** persistence with a durable FIFO mutation outbox, SHA-256 payload hashing, idempotent replay protection, incremental cursor sync, and `409` conflict resolution.
- **Exact Scaled Quantity Arithmetic:** All stock quantities are stored as scaled integers (`1,000,000 = 1.000000` unit) with rational unit conversions (`KG <-> G`, `L <-> ML`) to eliminate IEEE-754 floating-point drift.
- **Immutable Ledger & Multi-Workspace Security:** Append-only stock ledger and audit trails enforced by database triggers, strict tenant isolation across workspaces, and realm-separated User vs. Admin authentication (**Architecture A**).

---

## 2. System Architecture

```text
+----------------------------------+        +-----------------------------------+
|   Flutter Android Mobile App     |        | Python Streamlit Web Admin        |
|  (MVVM + Provider + Drift v2)    |        | (streamlit_admin/app.py — Cloud)  |
+----------------+-----------------+        +-----------------+-----------------+
                 | HTTPS / REST                               | TLS (sslmode=require)
                 | aud: smart-inventory-user                  | Per-session RBAC + RLS
                 v                                            |
+----------------+-----------------+                          |
|   Fastify User Backend (:4000)   |                          |
| Auth, Guest, Catalog, Movements, |                          |
| Transfers, Media Uploads, Sync   |                          |
+----------------+-----------------+                          |
                 |                                            |
                 +---------------------+----------------------+
                                       |
                      +----------------+----------------+
                      |                                 |
                      v                                 v
      +---------------+---------------+   +-------------+--------------+
      |  Supabase PostgreSQL 17.12    |   |  Local SQLite WAL          |
      |  (Primary Cloud DB, 26 Tables,|   |  (Zero-Config Local Dev    |
      |   21 RLS Policies, Triggers)  |   |   & Isolated Unit Tests)   |
      +-------------------------------+   +----------------------------+
```
*(Legacy React + Fastify Admin Backend `web_admin/` + `backend/src/adminServer.js` are preserved in-repo as rollback reference.)*

---

## 3. Technology Stack

| Layer | Technologies |
|---|---|
| **Mobile Application** | Flutter (`3.x`), Dart (`3.x`), Provider (`ChangeNotifier` MVVM), Drift (`SQLite v2`, `21` tables, `3` DAOs), Kotlin Native Platform Channels (`MainActivity.kt`), `mobile_scanner` |
| **User & Admin Backends** | Node.js (ESM), Fastify `v5`, `@fastify/cors`, `@fastify/multipart`, `pg` (`node-postgres`), `node:sqlite`, `@electric-sql/pglite` (PG17 test engine) |
| **Cloud & Local Databases** | Supabase PostgreSQL 17 (Supavisor Session Pooler `:5432`, RLS policies, PL/pgSQL immutability triggers) + Local SQLite WAL + Mobile Drift v2 |
| **Web Admin Portal (Primary)** | Python 3.11+, Streamlit (`streamlit_admin/`), `psycopg[binary]`, Plotly, Pandas, Pytest (Streamlit Community Cloud $0/no-card deployment) |
| **Web Admin Portal (Legacy Archive)** | React 19, TypeScript, Vite (`web_admin/` — retained as rollback reference) |
| **Security & Auth** | Scrypt password hashing, HMAC-SHA256 JWT with audience isolation (`smart-inventory-user` vs `smart-inventory-admin`), refresh token rotation, live token revocation, RBAC + custom roles |

---

## 4. Core Features

1. **Authentication, Registration & Guest Sandbox:** Email/password registration, login, refresh token rotation, password change with live session revocation, and an isolated read-only Guest Demo Workspace.
2. **Multi-Workspace & RBAC Governance:** Workspace creation/switching, OWNER/ADMIN/MANAGER/STAFF roles, custom permission sets, member invitation/revocation, and immutable audit logs.
3. **Catalog, Batches & Exact-Math Inventory Operations:** Product/category/warehouse/location CRUD, optimistic concurrency (`If-Match`), Stock-In, Stock-Out, Adjustments, Reservations, Quarantine, Disposal, Reversals, and Inter-Warehouse Transfers.
4. **FEFO Expiration Tracking & Alerts:** Visual expiration urgency indicators (`EXPIRED`, `EXPIRING_SOON`, `OK`), FEFO batch ordering, low-stock thresholds, and Android local notifications (`NotificationCompat`).
5. **Offline-First Sync & Conflict Resolution:** Mobile Drift v2 local SQLite database, FIFO offline mutation queue, `Idempotency-Key` + `X-Payload-Hash` deduplication, incremental `/sync/pull?since=`, and `409` Keep-Server / Rebase-Retry UI.
6. **Native Device Features:** Camera & Gallery photo upload (`<= 1024px` downscaling), live barcode scanning (`mobile_scanner`), GPS Nearest Facility Locator (`FUSED`/`GPS` + Haversine distance), continuous `ConnectivityManager` reconnect detection, and adaptive Light/Dark Phone/Tablet Liquid Glass UI.
7. **Compulsory Web Admin Console:** Independent Admin Backend (`:4001`), strictly in-memory token management, governance overview, audit log filtering, and formula-injection-safe CSV exports.

---

## 5. Installation Prerequisites

- **Node.js** `>= 22.13` (for `node:sqlite` + ESM support) and **npm**
- **Flutter SDK** `>= 3.24` and **Dart SDK** `>= 3.5`
- **Android Studio / Android SDK** (API 36 `compileSdk`/`targetSdk`, ADB Platform Tools)
- *(Optional for Cloud DB)* A free **Supabase** project (PostgreSQL 17)

---

## 6. Backend Setup (`backend/`)

```bash
cd backend
npm install

# Zero-config local mode (SQLite WAL, starts User :4000 + Admin :4001)
npm run start:all
```

Or run services individually:
```bash
npm run start:user   # User Backend on http://localhost:4000
npm run start:admin  # Admin Backend on http://localhost:4001
```

---

## 7. Database Setup (Supabase PostgreSQL 17 & SQLite/Drift)

### Cloud Database (Supabase PostgreSQL 17)
1. Create a Free Plan project on [Supabase](https://supabase.com/dashboard) and copy the **Supavisor Session Pooler (`:5432`)** connection string.
2. Copy the environment template (never commit `backend/.env`):
   ```bash
   cd backend
   cp .env.example .env
   ```
3. Configure `DB_DRIVER=postgres`, `DATABASE_URL`, `SUPABASE_DB_SSL=require` (or `verify-full` with `SUPABASE_CA_CERT_PATH`), and distinct `USER_JWT_SECRET` / `ADMIN_JWT_SECRET`.
4. Apply checksum-verified ordered migrations (`001_initial_schema.sql`, `002_rls_and_workspace_isolation.sql`, `003_seed_reference_data.sql`) and run the cloud integration verifier:
   ```bash
   npm run db:migrate
   npm run db:status
   npm run verify:supabase
   ```

Full setup, Free Plan sizing, TLS CA pinning, and backup/rollback instructions: [`docs/database/SUPABASE_SETUP_GUIDE.md`](docs/database/SUPABASE_SETUP_GUIDE.md).

### Local SQLite Fallback & Mobile Drift v2
- Backend defaults to `DB_DRIVER=sqlite` (`backend/data/smart_inventory.db`, WAL + foreign keys) when `DATABASE_URL` is unset.
- Flutter mobile automatically initializes and migrates its on-device **Drift v2** SQLite database (`21` tables, `v1 -> v2` migration + automatic corruption backup/recovery) on first launch.

---

## 8. Web Admin Setup — Python Streamlit (`streamlit_admin/`)

```bash
pip install -r streamlit_admin/requirements.txt
cp streamlit_admin/.streamlit/secrets.toml.example streamlit_admin/.streamlit/secrets.toml
# Fill DATABASE_URL in streamlit_admin/.streamlit/secrets.toml (never commit secrets.toml)
streamlit run streamlit_admin/app.py
```

- **Public Free Hosting ($0 / No Bank Card):** Deploy `streamlit_admin/app.py` directly on **Streamlit Community Cloud**. See [`docs/streamlit_migration/DEPLOYMENT_GUIDE.md`](docs/streamlit_migration/DEPLOYMENT_GUIDE.md).
- **Migration Docs:** See [`docs/streamlit_migration/`](docs/streamlit_migration/) (`MIGRATION_PLAN.md`, `FUNCTIONAL_MAPPING.md`, `SECURITY_REVIEW.md`, `DATABASE_COMPATIBILITY.md`, `TEST_REPORT.md`, `DEPLOYMENT_GUIDE.md`, `MIGRATION_COMPLETION_REPORT.md`).

*(Legacy React Web Admin archive under `web_admin/` can still be built locally via `cd web_admin && npm install && npm run build` if needed for rollback.)*

---

## 9. Flutter Mobile Setup (`lib/`, `android/`)

```bash
flutter pub get

# Run against local User Backend (Android Emulator uses 10.0.2.2:4000)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000

# Or for a physical Android phone connected via USB (with `adb reverse tcp:4000 tcp:4000`)
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:4000
```

---

## 10. Testing & Verification Instructions

```bash
# 1. Python Streamlit Web Admin Suite (20 tests: Auth, Scrypt Parity, RBAC, D05/D07/D20, CSV, AppTest all 11 pages)
python -m pytest streamlit_admin/tests -v

# 2. Backend Suite (35 tests: Auth, RBAC, Domain Math, Architecture A, Security, Real PG17 Migrations/RLS/HTTP E2E, .env/TLS)
cd backend && npm test

# 3. Supabase Cloud Harness Self-Test (offline real PostgreSQL 17 via PGlite)
cd backend && node scripts/verify_supabase_cloud.mjs --pglite-selftest

# 4. Flutter Static Analysis & Automated Tests (116 unit/widget/Drift/UI tests)
dart analyze lib/ test/
flutter test --no-pub --no-version-check

# 5. Live Flutter-to-Backend HTTP E2E Test (requires backend running on :4000)
flutter test test/live_backend_e2e_test.dart --no-pub --no-version-check
```

---

## 11. Android APK Information

| Field | Value |
|---|---|
| **Artifact Path** | `build/app/outputs/flutter-apk/app-debug.apk` *(git-ignored build output; rebuild via `flutter build apk --debug`)* |
| **Application ID** | `com.smartinventory.smart_inventory` |
| **Version** | `1.0.0` (`versionCode: 1`) |
| **SDK Targets** | `compileSdk = 36`, `targetSdk = 36` |
| **Supported ABIs** | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| **Verified Size** | `200,261,767` bytes (`190.98 MB`) |
| **SHA-256** | `319069D7385FF78A34C668C59CB634BD591CF78380916A760B60CE3AAF648353` |
| **Device Testing Status** | Android Emulator (`sdk_gphone16k_x86_64`, API 37): **VERIFIED**; Physical Android Handset: **NOT TESTED** (see [`docs/final_handover/PHYSICAL_ANDROID_DEVICE_TEST_REPORT.md`](docs/final_handover/PHYSICAL_ANDROID_DEVICE_TEST_REPORT.md)) |

---

## 12. Assignment Information

- **Course:** CSS3344 Mobile Application Development (SEP 2025/2026)
- **Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker
- **Deliverables & Handover Reports:**
  - Technical Report: [`docs/final_handover/MAD_TECHNICAL_REPORT.md`](docs/final_handover/MAD_TECHNICAL_REPORT.md) & [`Smart_Inventory_MAD_Technical_Report.pdf`](docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf)
  - Assignment Compliance Matrix: [`docs/final_handover/MAD_ASSIGNMENT_FINAL_COMPLIANCE_REPORT.md`](docs/final_handover/MAD_ASSIGNMENT_FINAL_COMPLIANCE_REPORT.md)
  - Database & Cloud Architecture: [`docs/database/`](docs/database/)
  - Live Demonstration Guide: [`docs/final_handover/DEMONSTRATION_GUIDE.md`](docs/final_handover/DEMONSTRATION_GUIDE.md)
  - Finalization Reports: [`docs/final_handover/THREE_PRIORITY_FINALIZATION_REPORT.md`](docs/final_handover/THREE_PRIORITY_FINALIZATION_REPORT.md)
- **Team Members:** *(Owner to fill final student names & IDs prior to submission)*
