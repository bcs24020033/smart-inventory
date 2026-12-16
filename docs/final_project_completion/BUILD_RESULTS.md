# Smart Inventory — Build & Static Analysis Results

- **Date:** 2026-12-16
- **Build Environment:** Windows, Node.js `v26.13.0`, Flutter SDK `3.50.1 • channel stable`, Android Gradle Plugin `9.1.1`, Gradle `9.3.1`, Kotlin `2.4.10`

## 1. Static Analysis & Build Verification Matrix (Completion Baseline — Updated in `docs/targeted_remediation/`)

| Component | Command | Result | Output / Artifact Details |
| --- | --- | --- | --- |
| Flutter Static Analysis | `dart analyze lib/ test/` | **PASS** | `0` errors, `0` warnings (32 upstream Flutter `3.50.1` `package:flutter/material.dart` deprecation infos only) |
| Android Debug APK | `flutter build apk --debug --no-pub --no-version-check` | **PASS** | `build/app/outputs/flutter-apk/app-debug.apk` (`200,261,767` bytes / `~200.3 MB`, built in `37.3s`) |
| Android Release APK / AAB | *Held per Owner Gate 5* | **NOT EXECUTED** | Release signing keystore & production config intentionally held |
| Web Admin TypeScript Check | `.\node_modules\.bin\tsc.cmd --noEmit` | **PASS** | `0` TypeScript errors |
| Web Admin Production Bundle | `npm.cmd run build` (`tsc --noEmit && vite build`) | **PASS** | `dist/index.html` (`0.46 kB`), `dist/assets/index-DboBvZ_N.css` (`8.18 kB`), `dist/assets/index-CKJPx1PR.js` (`307.00 kB`, gzip `88.62 kB`), built in `929ms` |
| Backend Runtime & Boot | `node src/server.js` + `npm.cmd test` | **PASS** | Fastify boots cleanly on `0.0.0.0:4000`, `17/17` tests pass |

## 2. Build Hygiene & Notes
- `pubspec.yaml`, `android/settings.gradle.kts`, `lib/services/database_service.dart`, and `backend/src/db/schema.js` were NOT modified during builds (pre-existing Drift dependency declarations in `pubspec.yaml` date back to the untouched `hold-baseline-20261216` commit `16a735d`).
- Zero `.g.dart` or `.drift` generated files exist in the workspace.
- Gradle/AGP/KGP deprecation notices emitted by Flutter `3.50.1 • channel stable` are upstream SDK advisories; build files were intentionally left unchanged to respect governance freeze boundaries.
