# Smart Inventory — Phase 2: Android Build Configuration Audit Report

---

## Executive Summary

A read-only build toolchain audit of the **Smart Inventory** Flutter application was performed to evaluate Flutter 3.50.1 compatibility with current Android Gradle Plugin (AGP), Gradle Wrapper, Kotlin, Java, and Android SDK settings.

* **Audit Status:** Completed (100% Read-Only)
* **Current AGP Version:** `9.1.0` (Triggers Flutter 3.50.1 minimum AGP `9.1.1` warning)
* **Current Gradle Wrapper Version:** `9.3.1` (Triggers Flutter 3.50.1 Gradle `9.5.0` recommendation warning)
* **Current Kotlin Version:** `2.4.0`
* **Current Java Runtime:** Temurin OpenJDK `21.0.13+9` (LTS)
* **Current Android SDK:** `37.0.0` (`android-37.0`)
* **Final Verdict:** **READY FOR CONTROLLED FIX**

---

## 1. Current Configuration Breakdown

### 1.1 Toolchain Matrix

| Component | Current Configured Version | Location / Source | Flutter 3.50.1 Compatibility Status |
| :--- | :--- | :--- | :--- |
| **Flutter SDK** | `3.50.1` | `flutter.sdk` in `android/local.properties` | Base Framework |
| **Dart SDK** | `3.14.0` | `C:\Users\Ling\Downloads\flutter\bin\cache\dart-sdk` | Base Engine |
| **Java JDK** | Temurin `21.0.13+9` (LTS) | `C:\Java\jdk-21` (Specified in Flutter config) | Fully Compatible |
| **Android SDK** | `37.0.0` (`android-37.0`) | `C:\Users\Ling\AppData\Local\Android\Sdk` | Fully Compatible |
| **Android Build Tools** | `37.0.0` | `C:\Users\Ling\AppData\Local\Android\Sdk\build-tools\37.0.0` | Fully Compatible |
| **Android Platform Tools** | `37.0.1` (ADB `1.0.41`) | `C:\Users\Ling\AppData\Local\Android\Sdk\platform-tools` | Fully Compatible |
| **Gradle Wrapper** | `9.3.1` | `android/gradle/wrapper/gradle-wrapper.properties` | **Warning** (Flutter recommends >= 9.5.0) |
| **Android Gradle Plugin** | `9.1.0` | `android/settings.gradle.kts` | **Warning** (Below Flutter minimum 9.1.1) |
| **Kotlin Gradle Plugin** | `2.4.0` | `android/settings.gradle.kts` | Fully Compatible |
| **Version Catalog** | *Not Present* | `gradle/libs.versions.toml` | N/A |

---

## 2. Compatibility & Root Cause Findings

### 2.1 AGP Version Warning (`9.1.0` < `9.1.1`)
* **Finding:** Flutter 3.50.1 `flutter_tools` build validator enforces a minimum supported AGP version threshold of **`9.1.1`** when AGP 9.x is selected.
* **Root Cause:** `android/settings.gradle.kts` specifies `id("com.android.application") version "9.1.0" apply false`. Because `9.1.0` is lower than `9.1.1`, Flutter build tools emit a minimum version compatibility warning.
* **Solution:** Upgrade AGP from `9.1.0` to **`9.1.1`** (or stable `8.7.3` / `8.8.0`).

### 2.2 Gradle Wrapper Recommendation (`9.3.1` < `9.5.0`)
* **Finding:** Flutter 3.50.1 build tools issue a deprecation warning for Gradle `9.3.1` and recommend upgrading to at least **Gradle `9.5.0`**.
* **Root Cause:** `android/gradle/wrapper/gradle-wrapper.properties` specifies `distributionUrl=https\://services.gradle.org/distributions/gradle-9.3.1-all.zip`.
* **Solution:** Upgrade distribution URL to `https://services.gradle.org/distributions/gradle-9.5.0-all.zip`.

### 2.3 Java 21 & Kotlin DSL Compatibility
* **Finding:** Project already uses Kotlin Gradle Script (`build.gradle.kts`, `settings.gradle.kts`, `app/build.gradle.kts`).
* **Configurations Verified:**
  * `android/app/build.gradle.kts` explicitly specifies:
    * `namespace = "com.smartinventory.smart_inventory"`
    * `compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }`
    * `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }`
* **Result:** Kotlin 2.4.0 with JVM target 17 running on JDK 21 is fully compatible with Gradle 9.5.0 and AGP 9.1.1.

---

## 3. Plugin Compatibility Audit

The project's resolved Flutter dependencies in `pubspec.lock` were audited for AGP 9.1.1 / Gradle 9.5.0 compatibility:

1. **`sqlite3_flutter_libs` (`0.5.42`):** Native C++ binaries compiled for Android NDK/SDK, compatible with AGP 8.x/9.x and Android SDK 37.
2. **`flutter_secure_storage` (`9.2.4`):** Uses Android `EncryptedSharedPreferences` / KeyStore AndroidX libraries, compatible with minSdk 21+ and AGP 8.x/9.x.
3. **`path_provider` (`2.1.6`):** Standard Flutter platform channel plugin, compatible with AGP 8.x/9.x.
4. **`provider` (`6.1.5+1`):** Pure Dart framework plugin, platform independent.

---

## 4. Recommended Target Versions (Minimal Safe Changes)

To satisfy Flutter 3.50.1 validation rules with the smallest possible change footprint:

| Configuration File | Current Value | Target Value | Purpose |
| :--- | :--- | :--- | :--- |
| `android/settings.gradle.kts` | `id("com.android.application") version "9.1.0"` | `id("com.android.application") version "9.1.1"` | Satisfies Flutter minimum AGP threshold (`9.1.1`) |
| `android/gradle/wrapper/gradle-wrapper.properties` | `gradle-9.3.1-all.zip` | `gradle-9.5.0-all.zip` | Satisfies Flutter Gradle recommendation (`>= 9.5.0`) |

---

## 5. Required File Changes (For Phase 2 Controlled Fix)

### 5.1 `android/settings.gradle.kts`
```kotlin
// Change line 18 from:
id("com.android.application") version "9.1.0" apply false
// To:
id("com.android.application") version "9.1.1" apply false
```

### 5.2 `android/gradle/wrapper/gradle-wrapper.properties`
```properties
# Change line 6 from:
distributionUrl=https\://services.gradle.org/distributions/gradle-9.3.1-all.zip
# To:
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip
```

---

## 6. Post-Change Validation Commands

When the controlled fix is authorized, run the following verification steps:

1. **Fetch Dependencies:**
   ```powershell
   flutter pub get
   ```
2. **Execute Unit/Widget Tests:**
   ```powershell
   flutter test
   ```
3. **Validate Static Analysis:**
   ```powershell
   flutter analyze
   ```
4. **Build Android Debug APK:**
   ```powershell
   Remove-Item Env:ANDROID_PREFS_ROOT -ErrorAction SilentlyContinue
   $env:ANDROID_USER_HOME = "$env:USERPROFILE\.android"
   flutter build apk --debug
   ```

---

## 7. Risks and Rollback Plan

* **Risk:** AGP 9.1.1 or Gradle 9.5.0 may require downloading new Gradle wrapper zip artifacts during the first build execution.
* **Rollback Plan:** Revert `android/settings.gradle.kts` to version `9.1.0` and `gradle-wrapper.properties` to `gradle-9.3.1-all.zip`.

---

## Final Verdict

### **READY FOR CONTROLLED FIX**

> **READ-ONLY AUDIT COMPLETE:** No files or project configuration settings were modified during this audit. Awaiting authorization to execute the two-line configuration fix in `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`.
