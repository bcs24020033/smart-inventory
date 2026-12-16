# 07 — Android Device Readiness & Native Integration Report

- **Date:** 2026-12-15
- **Phase:** Phase H — Android Device Readiness

---

## 1. Connected Device Probe Results

| Command | Observed Output |
| :--- | :--- |
| `flutter devices --no-version-check` | `Windows (desktop)`, `Chrome (web)`, `Edge (web)` — **0 Android devices or emulators attached** |
| `adb devices -l` | `List of devices attached` (empty) |

Because **no physical Android device or running Android emulator** was available on this host workstation, **no live Android hardware runtime testing was executed** and none is claimed.

---

## 2. Verified Android Build & Static Configuration

| Check | Status | Evidence |
| :--- | :---: | :--- |
| **Debug APK Build** | **BUILD VERIFIED** | `flutter build apk --debug --no-pub --no-version-check` succeeded (`105.9s`, `build\app\outputs\flutter-apk\app-debug.apk`). |
| **Application ID & JVM Target** | **VERIFIED** | `android/app/build.gradle.kts`: `namespace` & `applicationId` = `com.smartinventory.smart_inventory`, Java 17 / Kotlin JVM 17. |
| **Security Manifest Hardening** | **VERIFIED** | `android/app/src/main/AndroidManifest.xml`: `android:allowBackup="false"`, `android:networkSecurityConfig="@xml/network_security_config"`, `<queries>` entry for `android.media.action.IMAGE_CAPTURE`. |
| **Permissions Declared** | **VERIFIED** | `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `CAMERA`, `POST_NOTIFICATIONS`; optional hardware `<uses-feature android:required="false">`. |
| **Native Kotlin MethodChannel Bridge** | **STATICALLY VERIFIED** | `MainActivity.kt` registers `com.smartinventory/device_features` handling `isNetworkConnected`, `getCurrentLocation` (with runtime permission request), `showLocalNotification` (with Android 13+ `POST_NOTIFICATIONS` guard & NotificationChannel), and `capturePhotoBase64` (JPEG Base64 via `MediaStore.ACTION_IMAGE_CAPTURE` with runtime `CAMERA` permission request). |
| **Release Signing Configuration** | **PRE-PRODUCTION NOTICE** | `android/app/build.gradle.kts` currently uses debug signing for `release` builds; a production upload keystore is required prior to Google Play release. |
| **Gradle / AGP / KGP Tooling Advisory** | **OBSERVED (GOVERNANCE PROTECTED)** | Flutter build logs note upcoming deprecation warnings for Gradle `9.3.1`, AGP `9.1.1`, and KGP `2.4.10`. `android/settings.gradle.kts` was intentionally left **unmodified** per Phase F governance rules. |

---

## 3. On-Device Hardware Runtime Verification Matrix

| On-Device Test Case | Verification State | Notes / Pre-Release Action Required |
| :--- | :---: | :--- |
| Application cold startup on Android OS | **NOT VERIFIED** | Install `app-debug.apk` on Android 12+ device or emulator and verify launch. |
| Live login & token persistence (`FlutterSecureStorage` / Keystore) | **NOT VERIFIED** | Automated tests verified with `InMemorySecureStorageService`; verify Android Keystore on device. |
| Navigation & real touch ergonomics (small & large Android displays) | **NOT VERIFIED** | Widget-tested at `360×640`, `412×915`, `900×1024`, `1024×768` with 0 overflows; confirm real touch feel on hardware. |
| Native Camera capture (`capturePhotoBase64`) + upload | **NOT VERIFIED** | Wired in `CatalogFormSheets` & `WorkspaceAdminView`; test runtime camera permission & photo return on hardware. |
| Native GPS (`getCurrentLocation`) | **NOT VERIFIED** | Wired in `showCreateLocationSheet` & `WorkspaceAdminView`; verify GPS fix on hardware. |
| Native Connectivity monitoring (`ConnectivityManager`) | **NOT VERIFIED** | Toggle Airplane Mode on physical device to confirm automatic offline transition. |
| Native Local Notifications (`POST_NOTIFICATIONS` on Android 13+) | **NOT VERIFIED** | Trigger Test Alert in `WorkspaceAdminView` on Android 13+ device. |
| Offline persistence & sync after Android OS process kill | **NOT VERIFIED** | Cold-restart file durability verified via live E2E on Windows Dart VM; confirm under Android app-process kill. |
