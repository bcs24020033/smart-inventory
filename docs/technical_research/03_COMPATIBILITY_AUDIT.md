# Smart Inventory — Technical Research
## 03. Environment & Dependency Compatibility Audit

- **Audit Date:** `2026-12-12`

---

## 1. Local Toolchain Compatibility Matrix

| Component | Installed / Configured Version | Required / Compatible Range | Status | Action Required |
| :--- | :--- | :--- | :---: | :--- |
| **Flutter SDK** | `3.50.1` (`stable`, `2026-11-18`) | Project SDK (`^3.13.5`) | **COMPATIBLE** | None |
| **Dart SDK** | `3.14.0` | `>=3.13.5 <4.0.0` | **COMPATIBLE** | None |
| **Android Gradle Plugin (AGP)** | **`9.1.0`** (`android/settings.gradle.kts:20`) | Flutter `3.50.1` minimum: **`9.1.1`** | **INCOMPATIBLE (BLOCKER)** | **Authorized upgrade `9.1.0 -> 9.1.1`** (§16) |
| **Gradle Wrapper** | `9.3.1` (`gradle-wrapper.properties:5`) | Compatible with AGP `9.1.1` | **COMPATIBLE** | Verify via real `flutter build apk --debug` after AGP `9.1.1` edit |
| **Kotlin Gradle Plugin (KGP)** | `2.4.0` (`android/settings.gradle.kts:21`) | Compatible with AGP `9.1.1` & Flutter `3.50.1` | **VERIFY ON BUILD** | Preserve `2.4.0` unless Gradle error proves otherwise |
| **Java / JDK** | `27.0.1` (`2026-10-25`) | `build.gradle.kts` compiles Java 17 target | **COMPATIBLE** | Verify normal APK build |
| **`drift` & `sqlite3_flutter_libs`** | `drift ^2.24.0`, `sqlite3_flutter_libs ^0.5.28` (`pubspec.yaml`) | Compatible with Dart `3.14.0` | **DEFERRED BY F2.1 GATE** | Keep `pubspec.yaml` untouched; do NOT run `build_runner` until F2.1 Gate passes |
| **`flutter_secure_storage`** | `^9.2.4` | Compatible with Android API 23+ & Flutter `3.50.1` | **COMPATIBLE** | Keep untouched |
| **Node.js & npm** | Node `v26.13.0`, npm `11.20.0` | Fastify 5 (`>=20`), React 19 + Vite 6 (`>=20`) | **COMPATIBLE** | Invoke `npm.cmd` on Windows PowerShell (execution policy blocks `npm.ps1`) |
| **Node `node:sqlite` & `node:crypto`** | Built into Node `v26.13.0` | `DatabaseSync` & `scryptSync` verified live (`exitCode = 0`) | **VERIFIED** | Use `DatabaseSync` (or `Database`) with WAL + `PRAGMA foreign_keys = ON` |
| **Android Emulators** | `Medium_Phone_API_37.0`, `Pixel_10_Pro_XL` | Android SDK installed at `%LOCALAPPDATA%\Android\Sdk` | **AVAILABLE** | Can boot AVD in Phase 9 for live runtime verification |

---

## 2. AGP `9.1.0 -> 9.1.1` Targeted Compatibility Analysis (§16)

- **Problem:** `android/settings.gradle.kts:20` specifies `id("com.android.application") version "9.1.0"`. Flutter `3.50.1`'s Gradle validation (`flutter_tools/gradle`) hard-fails any normal `flutter build apk` or Android Studio Run when AGP `< 9.1.1`.
- **Why Patch Upgrade (`9.1.0 -> 9.1.1`) Is Safe & Minimal:**
  - Moving strictly from `9.1.0` to `9.1.1` is a patch release within the same `9.1.x` AGP minor series — preserving Gradle `9.3.1`, Kotlin `2.4.0`, `android.builtInKotlin=false`, `android.newDsl=false`, and all existing subproject configurations (`flutter_secure_storage`, `sqlite3_flutter_libs`).
  - Unlike Candidate Config B (`AGP 9.3.1 / Gradle 9.5.0 / KGP 2.4.20`, marked `HOLD` in `gradle_compatibility_risk_assessment.md`), `9.1.1` requires **zero** Gradle wrapper or KGP upgrades.
- **Verification Plan:** Edit line 20 of `android/settings.gradle.kts` from `"9.1.0"` to `"9.1.1"`, then run normal `flutter build apk --debug --no-pub --no-version-check` (WITHOUT `--android-skip-build-dependency-validation`) and record exact exit code and APK artifact details.

---

## 3. Flutter `3.50.1` Static Analysis Compatibility Notes

- Current `dart analyze` produces `0` errors, `0` warnings, and `42` info notices (`29` `deprecated_member_use` from Flutter `3.50.1` deprecations + `13` `prefer_initializing_formals`).
- Remediation will eliminate all `prefer_initializing_formals` and inspect/update deprecated Flutter widget properties where safe while keeping `0` errors and `0` warnings.
