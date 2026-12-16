# Smart Inventory — Gradle Validation Baseline Report (Phase V1 - Corrected)

---

## Executive Summary

This report delivers the **Phase V1 Corrected Baseline Snapshot** for the **Smart Inventory** Flutter application based on actual read-only command executions performed in `C:\Users\Ling\StudioProjects\smart_inventory`.

* **Audit Mode:** 100% Read-Only Shell Execution & File Snapshot
* **Current AGP Version:** `9.1.0` (`android/settings.gradle.kts` L18)
* **Current Gradle Wrapper Version:** `9.3.1` (`android/gradle/wrapper/gradle-wrapper.properties` L6)
* **Current KGP Version:** `2.4.0` (`android/settings.gradle.kts` L19)
* **Final Phase Recommendation:** **HOLD — MORE INVESTIGATION REQUIRED**

---

## 1. Actual System Environment Command Execution

Executed in working directory `C:\Users\Ling\StudioProjects\smart_inventory`:

```powershell
# Command 1: Flutter Version
C:\Users\Ling\StudioProjects\smart_inventory> flutter --version
Flutter 3.50.1 • channel stable • https://github.com/flutter/flutter.git
Framework • revision ae9b586f34 (2 weeks ago) • 2026-11-18 17:01:07 -0800
Engine • hash 51379e6df48ea8ee7205623b90fe66491cad8df3 (revision 4d35714800)
Tools • Dart 3.14.0 • DevTools 2.61.0

# Command 2: Dart Version
C:\Users\Ling\StudioProjects\smart_inventory> dart --version
Dart SDK version: 3.14.0 (stable) (Wed Nov 4 16:28:39 2026 -0800) on "windows_x64"

# Command 3: System Java Version
C:\Users\Ling\StudioProjects\smart_inventory> java -version
java version "27.0.1.0.3" 2026-10-25
Java(TM) SE Runtime Environment (build 27.0.1.0.3+1-2)
Java HotSpot(TM) 64-Bit Server VM (build 27.0.1.0.3+1-2, mixed mode, sharing)

# Command 4: System JAVA_HOME Inspection
C:\Users\Ling\StudioProjects\smart_inventory> Write-Output "JAVA_HOME=$env:JAVA_HOME"
JAVA_HOME=C:\Java\jdk-27

# Command 5: Flutter Doctor Verbose Inspection
C:\Users\Ling\StudioProjects\smart_inventory> flutter doctor -v
[√] Flutter (Channel stable, 3.50.1, on Microsoft Windows [Version 10.0.26300.9974], locale en-US)
    • Flutter version 3.50.1 on channel stable at C:\Users\Ling\Downloads\flutter
    • Dart version 3.14.0
[√] Windows Version (Windows 11 or higher, 26H2, 2009)
[√] Android toolchain - develop for Android devices (Android SDK version 37.0.0)
    • Android SDK at C:\Users\Ling\AppData\Local\Android\Sdk
    • Platform android-37.0, build-tools 37.0.0
    • ANDROID_HOME = C:\Users\Ling\AppData\Local\Android\Sdk
    • Java binary at: C:\Java\jdk-21\bin\java
      This JDK is specified in your Flutter configuration (`flutter config --jdk-dir`).
    • Java version OpenJDK Runtime Environment Temurin-21.0.13+9 (build 21.0.13+9-LTS)

# Command 6: Android SDK Installed Platforms
C:\Users\Ling\StudioProjects\smart_inventory> Get-ChildItem "C:\Users\Ling\AppData\Local\Android\Sdk\platforms"
android-34/
android-35/
android-36/
android-37.0/

# Command 7: Android SDK Installed Build-Tools
C:\Users\Ling\StudioProjects\smart_inventory> Get-ChildItem "C:\Users\Ling\AppData\Local\Android\Sdk\build-tools"
36.0.0/
37.0.0/

# Command 8: Git Status in Project Root
C:\Users\Ling\StudioProjects\smart_inventory> git status --porcelain
fatal: not a git repository (or any of the parent directories): .git
```

### Key JDK Distinction
* System environment variable `$env:JAVA_HOME` points to `C:\Java\jdk-27`.
* Flutter CLI configuration (`flutter config --jdk-dir`) explicitly specifies `C:\Java\jdk-21` (Temurin `21.0.13+9-LTS`), which is used during Android builds.

---

## 2. Android Gradle File Configuration Baseline

1. **`android/settings.gradle.kts`**:
   * Line 18: `id("com.android.application") version "9.1.0" apply false`
   * Line 19: `id("org.jetbrains.kotlin.android") version "2.4.0" apply false`
2. **`android/gradle/wrapper/gradle-wrapper.properties`**:
   * Line 6: `distributionUrl=https\://services.gradle.org/distributions/gradle-9.3.1-all.zip`
3. **`android/gradle.properties`**:
   * Line 5: `android.newDsl=false`
   * Line 7: `android.builtInKotlin=false`
4. **`android/app/build.gradle.kts`**:
   * `namespace = "com.smartinventory.smart_inventory"`
   * `compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }`
   * `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }`

---

## 3. Resolved Pub Dependency Baseline (`pubspec.lock`)

Read directly from `C:\Users\Ling\StudioProjects\smart_inventory\pubspec.lock`:

| Package | Declared Version (`pubspec.yaml`) | Resolved Version (`pubspec.lock`) |
| :--- | :--- | :--- |
| **`provider`** | `^6.1.2` | `6.1.5+1` |
| **`drift`** | `^2.24.0` | `2.35.4` |
| **`sqlite3_flutter_libs`** | `^0.5.28` | `0.5.42` |
| **`path_provider`** | `^2.1.5` | `2.1.6` |
| **`path_provider_android`** | Transitive | `2.3.1` |
| **`jni`** | Transitive | `1.2.1` |
| **`jni_flutter`** | Transitive | `1.1.0` |
| **`flutter_secure_storage`** | `^9.2.4` | `9.2.4` |

---

## 4. Unverified Baseline Items & Limitations

* **Subproject AGP Resolution:** Subprojects `:flutter_secure_storage` (declaring AGP 8.5.1) and `:sqlite3_flutter_libs` (declaring AGP 8.7.3) have local buildscript classpath declarations. Effective runtime plugin resolution remains **NOT VERIFIED without an actual Gradle execution**.
* **Physical Build Compilation:** No Gradle Sync or `flutter build apk` was executed.

---

## 5. Final Recommendation

### **HOLD — MORE INVESTIGATION REQUIRED**
