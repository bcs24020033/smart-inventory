# Smart Inventory — Technical Research
## 10. Architecture Decision Records (ADR-001 through ADR-008)

- **Date:** `2026-12-12`

---

### `ADR-001` — Asynchronous `IInventoryRepository` Contract in Flutter (`AUD-CRIT-02`)
- **Problem:** All `35` methods on `IInventoryRepository` are synchronous, preventing Drift SQLite DAOs, disk persistence, or HTTP hydration without breaking ViewModels and UI.
- **Recommended Solution:** Convert `IInventoryRepository` to `Future<...>` across all read/write methods and add `applyServerSnapshot(...)` for backend convergence.
- **Alternatives:** Keep sync wrapper with RAM mirror (fails on large tables and breaks Drift `Future`/`Stream` idioms).
- **Advantages / Disadvantages:** Enables 1:1 Drift drop-in in F2.2 and clean loading states; requires updating all `4` ViewModels and `OfflineSyncEngine` now.
- **Compatibility / Security / Cost:** 100% compatible with Dart `3.14.0` & Flutter `docs.flutter.dev` MVVM guide; `$0`.
- **Reason for Selection:** Eliminates `AUD-CRIT-02` permanently before building additional features.

### `ADR-002` — Node.js 26 + Fastify 5 + Built-In `node:sqlite` for Backend REST API
- **Problem:** Project has zero backend or central database; mobile app uses mocked transport (`AUD-CRIT-04`).
- **Recommended Solution:** Build `backend/` on Node.js `v26.13.0`, Fastify `5.x`, `@fastify/cors`, `@fastify/multipart`, built-in `node:sqlite`, and built-in `node:crypto`.
- **Alternatives:** Express 5 + `better-sqlite3` (C++ `node-gyp` build issues on Windows), Python FastAPI (dual ecosystem).
- **Advantages / Disadvantages:** Zero native C++ build friction, built-in Ajv JSON Schema validation (`API3 BOPLA`), instant `fastify.inject()` tests, WAL-mode ACID SQLite; needs Postgres adapter when scaling to multi-instance cloud.
- **Reason for Selection:** Fastest, cleanest, zero-friction production-grade backend verified live on local Node `v26.13.0`.

### `ADR-003` — Strict Preservation of F2.1 Drift Gate (`lib/services/database_service.dart`) + Pre-F2.2 File-Backed Local Cache
- **Problem:** Formal human F2.1 Gate 1 & Tier-2 Gate 2 sign-off is still pending (§8.2, §21), yet operational data & `SyncQueue` must persist across mobile restarts (`AUD-HIGH-01`).
- **Recommended Solution:** Keep `lib/services/database_service.dart` byte-identical (SHA-256 `802D6E8A...EE66B1F`), generate ZERO unauthorized Drift `.g.dart` tables, and implement a crash-safe `LocalFileInventoryRepository` (atomic temp-file + rename JSON store via `path_provider` / `dart:io`) implementing async `IInventoryRepository`.
- **Advantages / Disadvantages:** 100% honors §8.2 & §21 governance while delivering genuine cross-restart offline persistence & real `D25` crash recovery today; lacks SQLite relational indexing on-device until F2.2 unlocks.
- **Reason for Selection:** Only approach that achieves real offline durability without violating the explicit F2.1 Database Approval Gate.

### `ADR-004` — React 19 + Vite + TypeScript + Custom Liquid Glass CSS Tokens for Web Admin
- **Problem:** No React Web Admin exists (`web/` is Flutter web shell).
- **Recommended Solution:** Build `web_admin/` with React `19`, Vite, TypeScript, and a dedicated custom Liquid Glass CSS token system (`tokens.css`) matching Flutter's Light & Dark Soft Blue Gradient glass aesthetics.
- **Alternatives:** Next.js + Material UI (SSR overhead + generic UI clashes with mandatory Liquid Glass §6).
- **Reason for Selection:** Exact visual parity with Flutter, clean SPA architecture, unlimited free static hosting on Cloudflare Pages.

### `ADR-005` — Real Cryptographic SHA-256 & IETF Draft-09 Idempotent Sync (`AUD-CRIT-04`)
- **Problem:** `enqueueSyncOperation` used `String.hashCode`, sent fabricated 4-field stubs, ignored `nextRetryAt`, and treated `401` as terminal failure.
- **Recommended Solution:** Pure-Dart RFC 6234 SHA-256 over canonical sorted JSON payload, full `payloadJson` stored in `SyncQueueItemSnapshot`, enforced `nextRetryAt` + `Retry-After` backoff, `401` token refresh retry, and server 3-state `sync_idempotency_keys` table.
- **Reason for Selection:** Achieves real `D22`–`D30` compliance with zero extra Dart dependency bloat.

### `ADR-006` — OWASP `scrypt` Password Hashing & Server-Authoritative RBAC + Custom Roles
- **Problem:** Demo auth accepted any credentials as `usr_owner_01` and UI exposed QA Role Simulator (`AUD-CRIT-03`).
- **Recommended Solution:** `node:crypto.scryptSync` + unique 16-byte salt + `timingSafeEqual`, HMAC-SHA256 JWT + revocable DB refresh tokens, centralized server RBAC + active-membership + workspace-isolation guards, and strict `kDebugMode` gating removing QA tools from production.
- **Reason for Selection:** Complies with OWASP MASVS v2, OWASP API Top 10:2023, and `RBAC-01`–`03`.

### `ADR-007` — Native Android `MethodChannel` Device Features (`GPS`, `Camera`, `Notifications`, `Connectivity`)
- **Problem:** Device features (§14) are needed without breaking Flutter `3.50.1` + AGP `9.1.1` builds or bloating `pubspec.yaml` (§16).
- **Recommended Solution:** Implement `com.smartinventory/device_features` `MethodChannel` in `MainActivity.kt` wrapping Android `LocationManager`, `ConnectivityManager`, `NotificationManager`, and Android Photo Picker / Camera `Intent`, with clean runtime permission checks and graceful non-Android/denied fallbacks.
- **Reason for Selection:** Zero third-party Gradle/desugaring risks, zero `pubspec.yaml` bloat, real Android OS APIs.

### `ADR-008` — Authorized Targeted Android AGP Patch Upgrade (`9.1.0 -> 9.1.1`)
- **Problem:** Normal Android build fails because Flutter `3.50.1` rejects AGP `9.1.0` (`AUD-CRIT-01`).
- **Recommended Solution:** Update `android/settings.gradle.kts:20` strictly from `"9.1.0"` to `"9.1.1"` while preserving Gradle `9.3.1` and Kotlin `2.4.0`.
- **Reason for Selection:** Explicitly authorized by user (§16) with minimal surface area and zero unrelated upgrades.
