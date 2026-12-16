# Smart Inventory — Full Project Baseline Audit
## 01. Initial Project State (Pre-Development Checkpoint)

- **Audit Date:** `2026-12-12`
- **Project Root:** `C:\Users\Ling\StudioProjects\smart_inventory`
- **Git Repository Status:** `HAS_GIT = False` (non-Git directory; baseline preserved via SHA-256 registry & backup discipline)
- **Prior Independent Mobile Audit Baseline:** `docs/mobile_app_independent_audit/01..09.md` (`28` findings: `4` CRITICAL, `9` HIGH, `8` MEDIUM, `3` LOW, `4` INFORMATIONAL; Verdict `C`)

---

## 1. Verified Component Inventory at Baseline

| Sub-System | Location | Baseline Status | Verified Evidence |
| :--- | :--- | :---: | :--- |
| **Flutter Mobile App** | `lib/` (`45` Dart files), `test/` (`9` Dart files) | **PARTIALLY COMPLETE (Demo/In-Memory)** | `dart analyze`: `0` errors, `0` warnings, `42` info; `flutter test`: `47/47` passing; `IInventoryRepository` is synchronous (`AUD-CRIT-02`); in-memory only (`AUD-HIGH-01`); unguarded QA Role Simulator (`AUD-CRIT-03`); `21` leaked `TextEditingController`s (`AUD-HIGH-07`) |
| **Android Build Config** | `android/` (`settings.gradle.kts`, `gradle-wrapper.properties`) | **BROKEN FOR NORMAL BUILD** | AGP `9.1.0` (`settings.gradle.kts:20`) rejected by Flutter `3.50.1` (min `9.1.1`) (`AUD-CRIT-01`). User explicitly authorized `9.1.0 -> 9.1.1` upgrade (§16). |
| **Flutter Local DB (Drift F2.2)** | `lib/services/database_service.dart` | **LOCKED BY F2.1 GATE (UNTOUCHED)** | SHA-256 = `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F`; `0` `.g.dart`/`.sql`/Drift tables. Formal F2.1 Gate sign-off remains human-pending. |
| **Backend REST API & Central DB** | *(None — `backend/` does not exist)* | **NOT STARTED** | Mobile app uses `SimulatedOfflineRestApiService`; `HttpRestApiService` is unwired and lacks payloads/auth endpoints (`AUD-CRIT-04`) |
| **React Web Admin** | *(None — `web_admin/` does not exist; `web/` is Flutter's default web shell)* | **NOT STARTED** | Must be built from scratch with matching Adaptive Liquid Glass Light & Dark design language |
| **Historical F2.1 Design Artifacts** | `.artifacts/.../revision_12a6/` & `revision_12a6_review/` | **PRESERVED INTACT** | `34` historical `.md` + `7` review `.md` (`12a6_r1`–`12a6_r7`); `19` pre-DDL Tier-2 `OPEN-*` + `POLICY-GAP-INV-01` remain pending formal human approval |

---

## 2. Verified Local Toolchain Baseline

| Tool / Runtime | Verified Version / Path | Notes |
| :--- | :--- | :--- |
| **Flutter SDK** | `3.50.1` (`stable`, `2026-11-18`) | `C:\Users\Ling\Downloads\flutter\bin\flutter.bat` |
| **Dart SDK** | `3.14.0` (`DevTools 2.61.0`) | Included in Flutter SDK |
| **Node.js / npm** | Node `v26.13.0` / npm `11.20.0` (`npm.cmd`) | Built-in `node:sqlite` (`DatabaseSync`), `node:crypto` (`scryptSync`), `node:test`; use `npm.cmd` on Windows PowerShell |
| **Python** | `3.11.9` | Available for tooling/verification scripts |
| **Java / JDK** | Java `27.0.1` (`2026-10-25`) | HotSpot 64-Bit Server VM |
| **Android SDK & Emulators** | `C:\Users\Ling\AppData\Local\Android\Sdk` | Two AVDs installed: `Medium_Phone_API_37.0`, `Pixel_10_Pro_XL` (none currently booted) |
| **Git** | `2.56.1.windows.1` | Installed globally; project directory is not a Git repo (`HAS_GIT = False`) |

---

## 3. Baseline File SHA-256 Checkpoint (Preservation Control)

| Protected File | Baseline SHA-256 |
| :--- | :--- |
| `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` |
| `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` |
| `android/app/build.gradle.kts` | `04EBCB3A6E5838A9C35C4FEEB93C4682FFBA9ABF5E1C47DFA4B1E48880243D9A` |

---

## 4. Preserved Finding IDs From Independent Mobile Audit (`28` Entries)

- **CRITICAL (`4`):** `AUD-CRIT-01`, `AUD-CRIT-02`, `AUD-CRIT-03`, `AUD-CRIT-04`
- **HIGH (`9`):** `AUD-HIGH-01` through `AUD-HIGH-09`
- **MEDIUM (`8`):** `AUD-MED-01` through `AUD-MED-08`
- **LOW (`3`):** `AUD-LOW-01` through `AUD-LOW-03`
- **INFORMATIONAL (`4`):** `AUD-INFO-01` through `AUD-INFO-04`
