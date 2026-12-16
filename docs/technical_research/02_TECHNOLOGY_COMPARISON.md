# Smart Inventory — Technical Research
## 02. Technology Stack & Architectural Comparison

- **Date:** `2026-12-12`

---

## 1. Backend Runtime & Framework Comparison

| Criterion | **Option A: Node.js 26 + Fastify 5 + `node:sqlite`** *(Selected)* | Option B: Node.js 26 + Express 5 + `better-sqlite3` | Option C: Python 3.11 + FastAPI + SQLAlchemy |
| :--- | :--- | :--- | :--- |
| **Problem Solved** | High-integrity workspace-scoped REST API + ACID central DB + shared schema with JS/TS Web Admin | Familiar middleware REST API | Typed Python REST API |
| **Advantages** | Built-in JSON Schema validation (Ajv); `fastify.inject()` zero-port tests; zero C++ native compile (`node:sqlite` built into Node `v26.13.0`); shared JS/TS mental model with React Web Admin; fast (~132k req/s, ~78 MB RAM) | Universal familiarity; native async errors in Express 5 | Strong Pydantic validation; auto OpenAPI docs |
| **Disadvantages** | `node:sqlite` requires manual `BEGIN`/`COMMIT`/`ROLLBACK` helper; single-node SQLite locally (needs Postgres adapter for multi-instance cloud) | `better-sqlite3` requires C++ Build Tools / `node-gyp` on Windows (high setup friction); external validation library needed | Separate language ecosystem from React/JS; requires virtualenv + uvicorn + pip native wheels |
| **Compatibility** | **VERIFIED** on local Node `v26.13.0` & npm `11.20.0` (`DatabaseSync` + `scryptSync` tested live) | Native addon risk on Windows Node 26 | Python `3.11.9` present, no venv yet |
| **Security Implications** | Native `node:crypto` `scrypt` + HMAC-SHA256 JWT + Ajv strict schema stripping (`API3 BOPLA`) | Requires extra middleware for strict property stripping | Strong via Pydantic |
| **Performance** | High throughput, low RSS, WAL-mode sub-millisecond indexed SQLite queries | Slightly lower validated POST throughput & higher RSS | Good async throughput |
| **Cost** | `$0` local; `$0` cloud on Render + Neon Postgres | `$0` local | `$0` local |
| **Technical Risks** | Sync SQLite blocks event loop on unindexed scans (mitigated by WAL + indexes + bounded pagination) | Windows `node-gyp` build failures | Dual-language maintenance overhead |
| **Reason for Selection** | **Selected:** Zero native build friction on Windows Node `v26.13.0`, built-in Ajv validation, instant `fastify.inject()` tests, clean migration path to Neon PostgreSQL. | Rejected due to `node-gyp` friction and missing built-in schema validation. | Rejected to keep unified JS/TS backend+web stack. |

---

## 2. Central Database Engine Comparison (Local vs. Cloud Deployment)

| Criterion | **Local/Demo: SQLite (`node:sqlite` WAL + FK + CHECK)** *(Selected for Local/CI)* | **Cloud Target: Neon Serverless PostgreSQL** *(Selected for Deployment)* | Supabase PostgreSQL |
| :--- | :--- | :--- | :--- |
| **Integrity** | Full ACID transactions, `PRAGMA foreign_keys = ON`, composite `UNIQUE`, partial unique indexes (`WHERE`), `CHECK`, triggers | Full PostgreSQL ACID, partial unique indexes, `SELECT ... FOR UPDATE`, `1 GB` free storage, zero expiry | `500 MB` free storage, pauses after `7` days idle |
| **Alignment with F2.1 (`12a6_a`–`12a6_r7`)** | Mirrors SQLite/Drift dialect 1:1 (partial unique indexes for Group A/B/C, scaled `INTEGER` `1,000,000`) | 100% compatible with Revision 12A.6 SQL constraints | Compatible, smaller quota |
| **Cost** | `$0` (zero external service needed for live university demo) | `$0` free tier (`100` CU-hrs/mo, no card required) | `$0` free tier (`2` project cap) |

---

## 3. React Web Admin Stack Comparison

| Criterion | **Option A: React 19 + Vite + TypeScript + Custom Liquid Glass CSS** *(Selected)* | Option B: Next.js App Router + Tailwind + Material UI |
| :--- | :--- | :--- |
| **Advantages** | Official `react.dev` SPA recommendation; fast builds; zero SSR complexity; full custom CSS token fidelity for **Liquid Glass** (exact color, blur, border parity with Flutter); deploys to Cloudflare Pages with unlimited bandwidth | Built-in SSR; large component kits |
| **Disadvantages** | Manual routing/auth guard setup (lightweight and clean for Admin SPA) | Material UI/Tailwind defaults fight the mandatory custom Liquid Glass aesthetic; Vercel Hobby prohibits commercial use |
| **Reason for Selection** | **Selected:** Cleanest SPA architecture for an authenticated Admin Console with exact Liquid Glass visual parity to Flutter. | Rejected due to SSR overhead and generic UI library clash. |

---

## 4. Flutter Device Integration Comparison

| Criterion | **Option A: Native Android `MethodChannel` Bridge (`MainActivity.kt`) + Graceful Fallback** *(Selected)* | Option B: 4 Third-Party Plugins (`geolocator`, `image_picker`, `connectivity_plus`, `flutter_local_notifications`) |
| :--- | :--- | :--- |
| **Advantages** | **Zero `pubspec.yaml` changes** (honors §16 minimal dependency rule); **zero AGP `9.1.1` / Kotlin `2.4.0` / desugaring breakage**; uses official Android OS APIs (`LocationManager`, `ConnectivityManager`, `NotificationManager`, Photo Picker / Camera); instant testability via mock channel | Prebuilt cross-platform wrappers |
| **Disadvantages** | Android-specific native implementation (iOS/desktop fall back gracefully to clear status/file picker) | High risk of breaking AGP `9.1.1` + Flutter `3.50.1` builds (documented in `gradle_compatibility_risk_assessment.md`), requires Gradle desugaring edits |
| **Reason for Selection** | **Selected:** Real Android hardware integration with zero Gradle/plugin regression risk and 100% clean `pubspec.yaml`. | Rejected to avoid unverified third-party AGP 9.1.1 incompatibilities. |
