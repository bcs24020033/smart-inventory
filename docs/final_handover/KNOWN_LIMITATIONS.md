# Smart Inventory — Known Limitations & Non-Goals

This document records all current technical, environmental, and governance-bounded limitations transparently so stakeholders have an accurate picture prior to pilot or production planning.

---

## 1. Governance-Bounded Limitations (Intentional Until Owner Sign-off)

1. **No Drift Local Database Yet (Gates 1 & 4 Pending):**
   - Mobile offline persistence currently uses atomic file-backed JSON snapshots (`LocalFileInventoryRepository`) + `FlutterSecureStorage` for credentials, rather than compiled Drift SQLite tables (`DRIFT_GEN_COUNT = 0`).
   - Suitable for local demonstrations and moderate datasets; large-scale enterprise catalogs (>10k SKUs/transactions) should migrate to Drift once Gates 1 & 4 are approved.
2. **Backend Schema Normalization Deferred (Gate 3 Pending):**
   - `backend/src/db/schema.js` remains frozen at its approved baseline hash until Gate 3 authorizes schema normalization.
3. **43 OPEN Tier-2 Policies Deferred (Gate 2 Pending):**
   - Unratified business policy parameters use safe conservative defaults until formal Owner ratification.
4. **No Production Deployment, TLS, Cloud Storage, or Release Signing (Gate 5 Pending):**
   - Backends run over local HTTP for development/demo only; `NODE_ENV=production` intentionally fails fast unless distinct strong `USER_JWT_SECRET` and `ADMIN_JWT_SECRET` (with `ADMIN_JWT_SECRET !== USER_JWT_SECRET`), explicit `CORS_ORIGIN`, and persistent storage paths are configured.
   - Android build is a **Debug APK** only; no release keystore, Play App Signing, or ProGuard/R8 release bundle has been generated. (`android/app/src/main/res/xml/network_security_config.xml` is already hardened to HTTPS-only; loopback HTTP is isolated to `android/app/src/debug/res/xml/network_security_config.xml`.)
5. **Web Admin Session Persistence Across Browser Refresh (Gate 5 Production Enhancement):**
   - **Architecture A** is implemented and verified (`Flutter Mobile -> User Backend :4000`, `React Web Admin -> Independent Admin Backend :4001`, both sharing the SQLite WAL business database with isolated JWT secrets, audiences, session prefixes, login gates, and route boundaries).
   - Web Admin currently stores Admin Backend JWTs strictly **in memory** (`SEC-02`) rather than in Web Storage (`sessionStorage`/`localStorage`).
   - **UX Consequence:** Refreshing the browser tab (`F5`) clears in-memory tokens and requires signing in again until Gate 5 authorizes production HTTPS TLS termination with `HttpOnly`/`Secure`/`SameSite` session cookies and CSRF protection on the Independent Admin Backend.

---

## 2. Environment & QA Limitations

6. **Physical Android Hardware QA — `NOT VERIFIED`:**
   - All Android runtime testing was performed on the Android 17 Emulator (`emulator-5554`, `sdk_gphone16k_x86_64`).
   - Hardware-dependent Kotlin `MethodChannel` features (physical camera photo capture, real GPS fix, Android notification channel delivery, mobile cellular/Wi-Fi handoff, OEM battery optimization) must be verified on a physical Android device before field rollout.
7. **In-Memory Rate Limiter Scope (`SEC-04`):**
   - Backend rate limiting (`backend/src/security/rbac.js`) is process-local in-memory with periodic pruning. Multi-instance horizontal scaling in production (Gate 5) should back rate limiting with Redis or an API gateway.
8. **Single-Node SQLite Concurrency:**
   - User Backend and Independent Admin Backend share a single local `node:sqlite` database configured with `WAL` mode and `PRAGMA busy_timeout = 5000`. High-concurrency or multi-host production deployments (Gate 5) should migrate to managed PostgreSQL or a dedicated single-writer architecture with automated backups.
9. **Flutter SDK Info Notices:**
   - Running `dart analyze lib/ test/` reports 0 errors and 0 warnings, with 34 `info`-level notices from Flutter 3.47+ preview deprecating `package:flutter/material.dart` in favor of `package:material_ui/material_ui.dart` (SDK-wide migration deferred because `pubspec.yaml` is protected).
10. **Android Build Toolchain Deprecation Warnings:**
    - `flutter build apk --debug` succeeds cleanly (`exitCode 0`), emitting advisory notices that future Flutter releases will recommend Gradle `>= 9.5.0`, AGP `>= 9.3.1`, and Kotlin `>= 2.4.20`. `android/settings.gradle.kts` is governance-protected and intentionally unchanged.
