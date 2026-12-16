# Smart Inventory — Phase 2.3: Final Version Alignment & Plugin Compatibility Audit Report

---

## Executive Summary

This third read-only audit performs source-level extraction of version constants from the local Flutter SDK (`C:\Users\Ling\Downloads\flutter`), evaluates official toolchain compatibility ranges, clarifies Flutter's automatic Kotlin plugin application behavior, and conducts a direct source code audit of all 5 active native Android plugin dependencies.

* **Audit Mode:** 100% Read-Only Source Code Analysis
* **Verified KGP Build Blocker:** Current KGP `2.4.0` < minimum required `2.4.10` (`errorKGPVersion` in `DependencyVersionChecker.kt`).
* **Verified AGP Build Blocker:** Current AGP `9.1.0` < minimum required `9.1.1` (`errorAGPVersion` in `DependencyVersionChecker.kt`).
* **Plugin Audit Result:** 0 out of 5 active Android plugins apply external KGP or contain Kotlin files. All 5 are 100% compatible with AGP 9.3.1, Gradle 9.5.0, and KGP 2.4.20.
* **Final Verdict:** **READY FOR CONTROLLED FIX**

---

## 1. Exact Flutter 3.50.1 Template & Validation Constants

Extracted directly from the local Flutter SDK source code:

| Constant Name | Exact Value | Source File | Line Number |
| :--- | :---: | :--- | :---: |
| `templateDefaultGradleVersion` | `'9.5.0'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | Line 31 |
| `templateAndroidGradlePluginVersion` | `'9.3.1'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | Line 38 |
| `templateKotlinGradlePluginVersion` | `'2.4.20'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | Line 45 |
| `errorGradleVersion` | `Version(9, 3, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 88 |
| `warnGradleVersion` | `Version(9, 5, 0)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 87 |
| `errorAGPVersion` | `AndroidPluginVersion(9, 1, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 93 |
| `warnAGPVersion` | `AndroidPluginVersion(9, 3, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 92 |
| `errorKGPVersion` | `Version(2, 4, 10)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 97 |
| `warnKGPVersion` | `Version(2, 4, 20)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | Line 96 |

---

## 2. Version Compatibility Comparison

| Tool / Plugin | Current Config | Config A (Minimum Supported) | Config B (Flutter Template Default) | Official Compatibility Status |
| :--- | :---: | :---: | :---: | :--- |
| **AGP** | `9.1.0` | `9.1.1` | **`9.3.1`** | `9.1.0` triggers FATAL ERROR (`errorAGPVersion`). `9.3.1` passes clean with zero warnings. |
| **Gradle Wrapper** | `9.3.1` | `9.3.1` | **`9.5.0`** | `9.3.1` triggers WARN (`warnGradleVersion`). `9.5.0` passes clean with zero warnings. |
| **Kotlin Plugin** | `2.4.0` | `2.4.10` | **`2.4.20`** | `2.4.0` triggers FATAL ERROR (`errorKGPVersion`). `2.4.20` passes clean with zero warnings. |
| **Java JDK** | `21.0.13` | Java 17 | **Java 21** | Supported by Gradle 8.5+ and 9.x. |

### Evaluation Summary
* **Configuration A (Minimum-Supported: AGP 9.1.1, Gradle 9.3.1, KGP 2.4.10):** Passes minimum thresholds but triggers 3 deprecation warnings during Flutter build validation.
* **Configuration B (Flutter Template Default: AGP 9.3.1, Gradle 9.5.0, KGP 2.4.20):** Passes all Flutter SDK version checks without any warnings or error messages. Officially supported by Kotlin & AGP matrix (`validateGradleAndKGP('2.4.20', '9.5.0') == true` and `validateAgpAndKgp('2.4.20', '9.3.1') == true`).

---

## 3. Kotlin Application Mechanism Verification

* **Source File:** `packages/flutter_tools/gradle/src/main/kotlin/FlutterPluginUtils.kt` (Lines 703–718)
* **Exact Mechanism:**
  When `android.builtInKotlin=false` in `android/gradle.properties`, `FlutterPluginUtils.detectApplyingKotlinGradlePlugin` checks if `app/build.gradle.kts` explicitly applies KGP.
  If omitted from `app/build.gradle.kts`, Flutter **dynamically invokes `pluginManager.apply("kotlin-android")`**.
  Gradle resolves the KGP implementation from the root project's buildscript classpath, which was registered via `id("org.jetbrains.kotlin.android") version "..." apply false` in `android/settings.gradle.kts`.
* **Conclusion:** Explicitly adding `id("org.jetbrains.kotlin.android")` to `android/app/build.gradle.kts` is **not required**. Leaving `android/app/build.gradle.kts` as generated matches Flutter 3.50.1's default template 1:1.

---

## 4. Complete Plugin Compatibility Audit

Direct source code inspection of all active native Android dependencies in `.pub-cache`:

1. **`flutter_secure_storage` (`9.2.4`)**:
   * **Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\flutter_secure_storage-9.2.4\android\build.gradle`
   * **Declarations:** `classpath 'com.android.tools.build:gradle:8.5.1'`, `apply plugin: 'com.android.library'`, `compileSdk 34`, `minSdkVersion 19`.
   * **Applies External KGP:** No. Written 100% in Java (`FlutterSecureStoragePlugin.java`).
   * **Built-in Kotlin Migration Required:** No.
2. **`sqlite3_flutter_libs` (`0.5.42`)**:
   * **Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\sqlite3_flutter_libs-0.5.42\android\build.gradle`
   * **Declarations:** `classpath("com.android.tools.build:gradle:8.7.3")`, `apply plugin: "com.android.library"`, `compileSdk = 35`, `minSdk = 21`.
   * **Applies External KGP:** No. Loads pre-compiled native SQLite C++ libraries via Dart FFI.
   * **Built-in Kotlin Migration Required:** No.
3. **`path_provider_android` (`2.3.1`)**:
   * **Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\path_provider_android-2.3.1\`
   * **Declarations:** FFI-based Dart package (no native `android/` build.gradle required).
   * **Applies External KGP:** No.
   * **Built-in Kotlin Migration Required:** No.
4. **`jni` (`1.2.1`)**:
   * **Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\jni-1.2.1\android\`
   * **Declarations:** Native C/C++ CMake build script (`CMakeLists.txt`, `dartjni.c`).
   * **Applies External KGP:** No.
   * **Built-in Kotlin Migration Required:** No.
5. **`jni_flutter` (`1.1.0`)**:
   * **Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\jni_flutter-1.1.0\android\build.gradle`
   * **Declarations:** `apply plugin: 'com.android.library'`, `compileSdk = 35`, `minSdk = 21`.
   * **Applies External KGP:** No. Written 100% in Java (`JniFlutterPlugin.java`).
   * **Built-in Kotlin Migration Required:** No.

---

## 5. Final Recommendation & Minimal Controlled Fix

**Configuration B (Flutter Template Default)** is selected as the safest, most durable setup. It eliminates all build warnings and aligns 100% with Flutter 3.50.1 template standards.

### Smallest Justified Configuration Changes (2 Files)

#### File 1: `android/settings.gradle.kts`
```kotlin
// Change line 18 from:
id("com.android.application") version "9.1.0" apply false
// To:
id("com.android.application") version "9.3.1" apply false

// Change line 19 from:
id("org.jetbrains.kotlin.android") version "2.4.0" apply false
// To:
id("org.jetbrains.kotlin.android") version "2.4.20" apply false
```

#### File 2: `android/gradle/wrapper/gradle-wrapper.properties`
```properties
# Change line 6 from:
distributionUrl=https\://services.gradle.org/distributions/gradle-9.3.1-all.zip
# To:
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip
```

---

## Final Verdict

### **READY FOR CONTROLLED FIX**

> **AUDIT COMPLETE:** No project source files, dependencies, or build configurations were modified during this investigation. Awaiting explicit authorization to apply the controlled fix in `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`.
