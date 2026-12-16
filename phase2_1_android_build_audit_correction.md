# Smart Inventory — Phase 2.1: Android Build Configuration Audit Correction Report

---

## Executive Summary

This second read-only audit provides a comprehensive technical correction and deep-dive analysis of the Android build toolchain for **Smart Inventory** under Flutter 3.50.1, Dart 3.14.0, and Java 21.

* **Audit Status:** Completed (100% Read-Only)
* **Build Blocker Identified:** AGP `9.1.0` is explicitly rejected by Flutter 3.50.1 build validator (`minimum supported AGP = 9.1.1`).
* **Kotlin Plugin Gap:** `android/app/build.gradle.kts` was missing `id("org.jetbrains.kotlin.android")` in its `plugins { ... }` block despite having a `kotlin { ... }` configuration block.
* **Version Catalog (`libs.versions.toml`):** Confirmed **Not Present** in both `gradle/` and `android/gradle/`.
* **Final Verdict:** **READY FOR CONTROLLED FIX**

---

## 1. Corrected Current Configuration

| Tool / Setting | Configured Value | Source File | Status / Role |
| :--- | :--- | :--- | :--- |
| **Flutter SDK** | `3.50.1` | `android/local.properties` | Base Framework |
| **Dart SDK** | `3.14.0` | `C:\Users\Ling\Downloads\flutter\bin\cache\dart-sdk` | Compiler Engine |
| **Java JDK** | Temurin OpenJDK `21.0.13+9` (LTS) | `C:\Java\jdk-21` (Flutter Configured) | Gradle JVM Runtime |
| **Android SDK** | `37.0.0` (`android-37.0`) | `C:\Users\Ling\AppData\Local\Android\Sdk` | Target Android Platform |
| **Platform Tools** | `37.0.1` (ADB `1.0.41`) | `C:\Users\Ling\AppData\Local\Android\Sdk\platform-tools` | ADB & Fastboot |
| **Gradle Wrapper** | `9.3.1` | `android/gradle/wrapper/gradle-wrapper.properties` | **Warning** (Flutter recommends >= 9.5.0) |
| **Android Gradle Plugin** | `9.1.0` | `android/settings.gradle.kts` | **Build Blocker** (Flutter requires >= 9.1.1) |
| **Kotlin Gradle Plugin** | `2.4.0` | `android/settings.gradle.kts` (`apply false`) | KGP Classpath Provider |
| **Version Catalog** | *Not Present* | `gradle/libs.versions.toml` | N/A |

---

## 2. Issue 1 — Kotlin Plugin Application Analysis

### 2.1 Investigation Findings
* **Settings Declaration (`android/settings.gradle.kts`, line 19):**
  ```kotlin
  id("org.jetbrains.kotlin.android") version "2.4.0" apply false
  ```
* **App Build Script (`android/app/build.gradle.kts`, lines 1–5):**
  ```kotlin
  plugins {
      id("com.android.application")
      // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
      id("dev.flutter.flutter-gradle-plugin")
  }
  ```
* **Property Setting (`android/gradle.properties`, line 7):** `android.builtInKotlin=false`

### 2.2 Technical Analysis
1. **Kotlin Provider:** External Kotlin Gradle Plugin (KGP 2.4.0) is supplied via `settings.gradle.kts` with `apply false`.
2. **Current Validity:** `android.builtInKotlin=false` directs AGP NOT to use built-in Kotlin, requiring KGP.
3. **App Script Discrepancy:** `android/app/build.gradle.kts` contains a comment stating:  
   `// The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.`  
   However, `id("org.jetbrains.kotlin.android")` was omitted from the `plugins { ... }` block before `dev.flutter.flutter-gradle-plugin`.
4. **Correct Configuration:** Explicitly applying `id("org.jetbrains.kotlin.android")` in `app/build.gradle.kts` ensures that KGP compiler options (`kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }`) are resolved cleanly by Gradle.

---

## 3. Issue 2 — AGP and Gradle Compatibility Matrix

| Component | Minimum Required | Recommended | Current Project | Status Classification |
| :--- | :--- | :--- | :--- | :--- |
| **AGP** | `9.1.1` | `9.1.1` (or `8.7.3`) | `9.1.0` | **Actual Build Blocker** (Rejected by Flutter validator) |
| **Gradle Wrapper** | `8.10.2` | `9.5.0` | `9.3.1` | **Flutter Warning** (Deprecation notice for < 9.5.0) |
| **Java JDK** | Java 17 | Java 21 | Java 21 | **Fully Compatible** |
| **Kotlin Plugin** | `1.9.20` | `2.1.0` / `2.4.0` | `2.4.0` | **Fully Compatible** |

---

## 4. Issue 3 — AGP 9 Migration (`android/gradle.properties`)

```properties
org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
android.newDsl=false
android.builtInKotlin=false
```

* **`android.newDsl=false`:** Keeps legacy AGP DSL compatibility. Should remain `false` for initial controlled fix.
* **`android.builtInKotlin=false`:** Directs build system to use external KGP. Should remain `false` to preserve compatibility with native Flutter plugins (`sqlite3_flutter_libs`, `flutter_secure_storage`).

---

## 5. Issue 4 — Flutter Plugin Compatibility Evidence

Inspected native Android plugin build files in pub cache (`C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\`):

1. **`sqlite3_flutter_libs-0.5.42` (`android/build.gradle`):**
   * Uses `com.android.tools.build:gradle:8.7.3` buildscript classpath.
   * `namespace = "eu.simonbinder.sqlite3_flutter_libs"`, `compileSdk = 35`, `minSdk = 21`.
   * Loads native C++ binaries via Dart FFI. **Fully Compatible.**
2. **`flutter_secure_storage-9.2.4` (`android/build.gradle`):**
   * Uses `com.android.tools.build:gradle:8.5.1` buildscript classpath.
   * `namespace = "com.it_nomads.fluttersecurestorage"`, `compileSdk 34`, `minSdkVersion 19`.
   * Uses AndroidX `security-crypto:1.1.0-alpha06` and `tink-android:1.9.0`. **Fully Compatible.**
3. **`path_provider_android-2.3.1`:** Uses Dart FFI with `jni` and `jni_flutter`. **Fully Compatible.**
4. **`provider-6.1.5+1`:** Pure Dart package, platform independent.

---

## 6. Issue 5 — Version Catalog Audit

* `gradle/libs.versions.toml`: **NOT PRESENT**
* `android/gradle/libs.versions.toml`: **NOT PRESENT**
* Build configuration relies entirely on inline version declarations in `settings.gradle.kts`.

---

## 7. Recommended Controlled Fix Plan

To satisfy Flutter 3.50.1 build requirements with minimal risk:

### 7.1 Proposed Changes

#### File 1: `android/settings.gradle.kts`
```kotlin
// Line 18: Change AGP from 9.1.0 to 9.1.1
id("com.android.application") version "9.1.1" apply false
```

#### File 2: `android/gradle/wrapper/gradle-wrapper.properties`
```properties
# Line 6: Upgrade Gradle distribution to 9.5.0
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip
```

#### File 3: `android/app/build.gradle.kts`
```kotlin
// Add Kotlin plugin application before Flutter plugin:
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}
```

---

## 8. Rollback Procedure

If any issue occurs during post-fix build validation:
1. Revert `android/settings.gradle.kts` line 18 to `version "9.1.0"`.
2. Revert `android/gradle/wrapper/gradle-wrapper.properties` line 6 to `gradle-9.3.1-all.zip`.
3. Revert `android/app/build.gradle.kts` plugins block by removing `id("org.jetbrains.kotlin.android")`.

---

## Final Verdict

### **READY FOR CONTROLLED FIX**

> **READ-ONLY AUDIT COMPLETE:** No project files, dependencies, or build configurations were modified during this audit. Awaiting explicit authorization to apply the 3-file controlled fix in `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, and `android/app/build.gradle.kts`.
