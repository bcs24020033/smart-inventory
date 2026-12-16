# 03 — Environment Readiness Report

- **Audit Date:** `2026-12-16 11:20 (+08:00)`
- **Host OS:** Windows (`windows_x64`)
- **Environment Status:** **READY FOR FULL-STACK DEVELOPMENT & EMULATOR VALIDATION**

---

## 1. Verified Toolchains

| Tool | Observed Version | Readiness |
| :--- | :--- | :---: |
| **Node.js** | `v26.13.0` (built-in `node:sqlite`, `node:test`) | **READY** |
| **npm** | `11.20.0` | **READY** |
| **Flutter SDK** | `3.50.1` (`channel stable`, rev `ae9b586f34`) | **READY** |
| **Dart SDK** | `3.14.0` (`stable`, `windows_x64`) | **READY** |
| **Git** | `2.56.1.windows.1` | **READY** |
| **Local Port `4000`** | Free (`PORT_4000_FREE`) prior to development | **READY** |

---

## 2. Connected Target Devices

| Device ID | Type | OS / API | Validation Capability |
| :--- | :--- | :--- | :--- |
| `emulator-5554` | Android Virtual Device (`sdk_gphone16k_x86_64`) | Android 17 (API 37) | Emulator UI, network (`10.0.2.2:4000`), Light/Dark, MethodChannel smoke testing |
| Physical Android Device | **None connected** | N/A | **Physical hardware QA remains NOT VERIFIED** |

---

## 3. Environment Constraints & Notes

- PowerShell profile loading shows an unsigned local `profile.ps1` notice on subshells; this does not affect command exit codes or tool execution.
- Flutter 3.50.1 emits benign `deprecated_member_use` `info` lints for `package:flutter/material.dart` (SDK migration advisory) and Gradle/AGP/KGP advisories; neither blocks analysis (`0` errors, `0` warnings) nor APK builds. `android/settings.gradle.kts` and `pubspec.yaml` remain strictly protected.
