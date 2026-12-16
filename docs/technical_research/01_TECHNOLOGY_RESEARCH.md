# Smart Inventory — Technical Research
## 01. Comprehensive Technology Research

- **Research Date:** `2026-12-12`
- **Local Toolchain Verified:** Flutter `3.50.1` / Dart `3.14.0`, Node.js `v26.13.0` / npm `11.20.0`, Python `3.11.9`, Java `27.0.1`, Android SDK (`Medium_Phone_API_37.0`, `Pixel_10_Pro_XL`)

---

## 1. Flutter Architecture & State Management (`docs.flutter.dev`, accessed `2026-12-12`)

- **Official Recommendation (Compass App Guide):** Separate the application into a **UI Layer** (View + `ChangeNotifier` ViewModel) and a **Data Layer** (Repositories + Stateless Services) wired via `package:provider` (`MultiProvider` + constructor DI).
- **Assessment of Existing `smart_inventory` App:**
  - **Aligned:** Uses MVVM (`lib/viewmodels/`), `ChangeNotifier`, `MultiProvider` (`lib/main.dart`), pure domain rules (`lib/core/domain/`), and responsive `<720dp`/`>=720dp` navigation.
  - **Non-Aligned / Must Fix:** `IInventoryRepository` is **synchronous** (`35` sync methods), violating official async repository guidelines and blocking Drift/HTTP integration (`AUD-CRIT-02`); `21` modal `TextEditingController`s are leaked (`AUD-HIGH-07`); zero custom `Semantics` labels (`AUD-MED-07`); no async loading/error Command states.

## 2. Database & Local Persistence (`drift.simonbinder.eu`, `nodejs.org/api/sqlite`, accessed `2026-12-12`)

- **Drift (Flutter Local SQLite — F2.2 Target):** Supports Dart `Table` classes, `.references()` FKs, `transaction()` atomic blocks (including savepoints), `batch()`, and `MigrationStrategy`. **Critical SQLite rule:** `PRAGMA foreign_keys = ON` MUST run in `beforeOpen`; `onUpgrade` MUST run `PRAGMA foreign_keys = OFF` before transactional table alterations, verify with `PRAGMA foreign_key_check` in debug mode, and re-enable FKs.
- **Node.js `node:sqlite` (`v26.13.0`):** Built directly into Node.js (Stability 1.2 RC in v24/25, `Database` / `DatabaseSync` in v26.11+), zero C++ `node-gyp` build issues on Windows, supports `PRAGMA journal_mode = WAL`, `PRAGMA foreign_keys = ON`, `STRICT` tables, `timeout`, and `ERR_SQLITE_ERROR` (`errcode: 2067` unique violations -> HTTP `409`). Requires explicit `BEGIN`/`COMMIT`/`ROLLBACK` helper wrapper.

## 3. Backend REST API (`fastify.dev`, `expressjs.com`, `nodejs.org`, accessed `2026-12-12`)

- **Fastify 5:** Encapsulated plugin architecture, built-in JSON Schema validation (Ajv), compiled fast serialization, native `async`/`await`, `fastify.inject()` for zero-port integration testing, lower memory footprint (~78 MB vs ~119 MB Express 5 under load).
- **Express 5:** Minimalist middleware stack, native async rejection forwarding, largest ecosystem, requires external schema validator (Zod/Joi) and Supertest.
- **Central Auth & Crypto:** Node `node:crypto` natively provides `scrypt` (OWASP 2nd-preferred memory-hard KDF), `randomBytes`, `timingSafeEqual`, HMAC-SHA256 JWT signing/verification, and SHA-256 hashing with zero native addon dependencies.

## 4. React Web Admin (`react.dev`, `vite.dev`, W3C WAI-ARIA APG, accessed `2026-12-12`)

- **React 19 + Vite + TypeScript:** Official React documentation recommends Vite (`react-ts` template) for client-side SPAs. Vite transpiles via esbuild/Oxc while `tsc --noEmit` enforces strict TypeScript checking.
- **State & Accessibility:** Use React Context for low-frequency global state (auth session, active workspace, Light/Dark theme) and modular API service hooks; enforce semantic landmarks (`<header>`, `<nav>`, `<main>`), `<button>` elements, hyphenated `aria-*` attributes, keyboard focus management, and WCAG 2.2 AA contrast across Light & Dark Liquid Glass modes.

## 5. Offline-First Sync (`draft-ietf-httpapi-idempotency-key-header-09`, accessed `2026-12-12`)

- **IETF `Idempotency-Key` Draft-09 (Nov 2026):** Three-state server lifecycle (**absent**, **in-flight**, **complete**), request payload fingerprint (`X-Payload-Hash` SHA-256), `409` on in-flight conflict, `422` on mismatched payload reuse, atomic commit of domain write + idempotency record in one DB transaction.
- **Retry & Concurrency:** Exponential backoff with jitter honoring `Retry-After`; optimistic concurrency via `If-Match` (`ETag`/version); client transactional outbox with aggregate-scoped FIFO+Skip (`D22`) and stale-processing crash recovery (`D25`).

## 6. Security Standards (OWASP MASVS v2, API Top 10:2023, Password Storage Cheat Sheet, accessed `2026-12-12`)

- **Server-Side Enforcement (`MASVS-AUTH`, `API1 BOLA`, `API2 Broken Auth`, `API3 BOPLA`, `API5 BFLA`):** Never rely on client-side RBAC; enforce deny-by-default RBAC AND workspace-scoped object ownership on every API route; allowlist request/response fields.
- **Mobile Storage (`MASVS-STORAGE-1/2`):** Android Keystore (`flutter_secure_storage`), zero hardcoded passwords or production QA backdoors.
- **Password Hashing:** Argon2id (1st choice) or `scrypt` (`N=2^16, r=8, p=2` or `N=2^17, r=8, p=1`, unique cryptographic salt, constant-time comparison).

## 7. Device Features (`docs.flutter.dev`, `pub.dev`, accessed `2026-12-12`)

- **Official Plugin Capabilities vs. Native Android `MethodChannel`:**
  - `geolocator` (`ACCESS_COARSE_LOCATION` + `ACCESS_FINE_LOCATION` on Android 12+); `image_picker` (system Android Photo Picker — zero `READ_MEDIA_IMAGES` needed on Android 13+); `connectivity_plus` (`ACCESS_NETWORK_STATE`, interface-only not reachability); `flutter_local_notifications` (`POST_NOTIFICATIONS` on Android 13+, requires core library desugaring in Gradle).
  - **Key Compatibility Finding:** Given `gradle_compatibility_risk_assessment.md` (AGP `9.1.1` + Kotlin `2.4.0`), adding 4+ third-party Android plugins increases AGP/desugaring build risk, whereas implementing a clean Android `MethodChannel` bridge in `MainActivity.kt` (`LocationManager`, `ConnectivityManager`, `NotificationManager`, Android Photo Picker / Camera `Intent`) provides real Android hardware integration with **zero** `pubspec.yaml` bloat and **zero** third-party Gradle incompatibility!

## 8. Deployment Research (`render.com`, `neon.com`, `supabase.com`, `cloudflare.com`, `vercel.com`, accessed `2026-12-12`)

- Verified late-2026 free-tier limits: Render cut free bandwidth to `5 GB/mo` (April 2026) and expires free Postgres after `30` days; Neon expanded free Postgres to `1 GB/project` (October 2026) with no expiry; Supabase offers `500 MB` DB with `7`-day inactivity pause; Cloudflare Pages offers unlimited static bandwidth; Vercel Hobby is strictly non-commercial.
