# Smart Inventory — Gradle Compatibility & Risk Assessment Report (Phase V2 - Corrected)

---

## Executive Summary

This report delivers the **Phase V2 Corrected Compatibility & Risk Assessment** for **Smart Inventory**. It evaluates Candidate Configuration B against Flutter 3.50.1 SDK rules, Gradle/AGP/KGP version matrices, native C/C++ dependencies, and Android storage/database libraries (`drift`, `sqlite3_flutter_libs`, `flutter_secure_storage`).

* **Audit Mode:** 100% Read-Only Technical & Compatibility Assessment
* **Evaluated Target:** Candidate Configuration B (AGP 9.3.1, Gradle 9.5.0, KGP 2.4.20)
* **Overall Risk Rating:** `MEDIUM–HIGH / UNVERIFIED`
* **Final Phase Recommendation:** **HOLD — MORE INVESTIGATION REQUIRED**

---

## 1. Candidate Configuration B Overview

| Component | Current Value | Candidate Value (Config B) | Source Location |
| :--- | :--- | :--- | :--- |
| **Android Gradle Plugin (AGP)** | `9.1.0` | **`9.3.1`** | `android/settings.gradle.kts` L18 |
| **Gradle Wrapper** | `9.3.1` | **`9.5.0`** | `android/gradle/wrapper/gradle-wrapper.properties` L6 |
| **Kotlin Gradle Plugin (KGP)** | `2.4.0` | **`2.4.20`** | `android/settings.gradle.kts` L19 |
| **`android.builtInKotlin`** | `false` | **`false`** | `android/gradle.properties` L7 |
| **`android.newDsl`** | `false` | **`false`** | `android/gradle.properties` L5 |

---

## 2. Corrected Classloader & Subproject AGP Analysis

* **Verified Declarations:**
  * Root project settings: AGP `9.3.1` in `android/settings.gradle.kts`.
  * `:flutter_secure_storage 9.2.4`: AGP `8.5.1` in `.pub-cache/.../flutter_secure_storage-9.2.4/android/build.gradle`.
  * `:sqlite3_flutter_libs 0.5.42`: AGP `8.7.3` in `.pub-cache/.../sqlite3_flutter_libs-0.5.42/android/build.gradle`.
* **Corrected Resolution Classification:**
  ```text
  NOT VERIFIED — requires actual Gradle execution.
  ```
  * All previous assertions claiming parent-first classloader precedence necessarily causes root AGP 9.3.1 to override subproject buildscript classpaths have been **removed**.
  * Without executing an actual Gradle build, the effective AGP plugin version used during subproject compilation cannot be established as a verified fact.

---

## 3. Corrected Risk Assessment

### **Overall Risk: MEDIUM–HIGH / UNVERIFIED**

> **Risk Assessment Rationale:** This rating reflects an evidence-based uncertainty assessment due to read-only constraints, not proof that Candidate B is incompatible.

### Unverified Operational Items
The following items remain strictly **UNVERIFIED** without a permitted Gradle execution:
1. **Effective AGP Plugin Resolution:** How subprojects with local AGP 8.5.1 / 8.7.3 buildscript classpaths resolve under Gradle 9.5.0 when the root project declares AGP 9.3.1.
2. **JNI CMake NDK Compilation:** Physical compilation of `jni 1.2.1` (`libdartjni.so`) under AGP 9.3.1 and CMake.
3. **SQLite AAR Native Library Packaging:** APK packaging of precompiled `libsqlite3.so` binaries from `sqlite3-native-library-3.52.0.aar`.
4. **Android Secure Storage Runtime:** Hardware KeyStore and EncryptedSharedPreferences runtime behavior on Android devices under AGP 9.3.1.
5. **Physical APK Build:** Execution of `flutter build apk` or `gradlew assembleDebug`.

---

## 4. Categorized Evidence Matrix

| Evidence Item | Directly Verified | Officially Documented | Reasonable Inference | Not Verified |
| :--- | :---: | :---: | :---: | :---: |
| **Flutter 3.50.1 Template Constants** | **X** (SDK source) | | | |
| **KGP 2.4.0 & AGP 9.1.0 Build Blockers** | **X** (SDK checker) | | | |
| **SQLite AAR `libsqlite3.so` Entries** | **X** (Zipfile read) | | | |
| **`jni 1.2.1` Native C Sources** | **X** (100% C read) | | | |
| **`path_provider.g.dart` JNI Wrappers** | **X** (6 JNI wrappers) | | | |
| **Subproject Java Language (0 Kotlin)** | **X** (0 Kotlin files) | | | |
| **AGP 9.3.1 / Gradle 9.5.0 Matrix** | | **X** (SDK / AGP docs) | | |
| **Subproject AGP 9.3.1 DSL Compatibility**| | **X** (`namespace` DSL) | | |
| **Effective Subproject AGP Resolution**| | | | **X** (Requires Gradle build) |
| **Physical APK Build Compilation** | | | | **X** (Requires Gradle build) |

---

## 5. Final Recommendation

### **HOLD — MORE INVESTIGATION REQUIRED**
