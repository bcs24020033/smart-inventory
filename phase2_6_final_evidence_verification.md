# Smart Inventory — Phase 2.6: Final Evidence Verification Report

---

## Executive Summary

This sixth read-only investigation completes the final evidence verification for the **Smart Inventory** Android build toolchain audit under Flutter 3.50.1. It verifies exact line references for all nine Flutter SDK version constants, performs complete C source reading for `jni 1.2.1`, directly inspects the transformed `sqlite3-native-library:3.52.0` AAR in local Gradle cache, traces the complete Dart JNI call chain for `path_provider_android 2.3.1`, analyzes legacy subproject AGP buildscript classpaths, categorizes evidence into strict truth tiers, and confirms that Candidate Configuration B (AGP 9.3.1, Gradle 9.5.0, KGP 2.4.20) is ready for execution.

* **Audit Mode:** 100% Read-Only Source Code & Binary Cache Verification
* **Verified KGP Build Blocker:** Current KGP `2.4.0` < `2.4.10` (`errorKGPVersion` in `DependencyVersionChecker.kt` L97)
* **Verified AGP Build Blocker:** Current AGP `9.1.0` < `9.1.1` (`errorAGPVersion` in `DependencyVersionChecker.kt` L93)
* **AAR Binary Verification:** `sqlite3-native-library-3.52.0.aar` directly inspected in Gradle cache (`jni/arm64-v8a/libsqlite3.so`, `armeabi-v7a/`, `x86_64/`).
* **Final Verdict:** **READY FOR CONTROLLED FIX**

---

## 1. Verified Flutter SDK Line References

Extracted directly from local Flutter 3.50.1 SDK files (`C:\Users\Ling\Downloads\flutter`):

| Constant Name | Exact Value | Exact File Path | Line Number |
| :--- | :---: | :--- | :---: |
| `templateDefaultGradleVersion` | `'9.5.0'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | **Line 31** |
| `templateAndroidGradlePluginVersion` | `'9.3.1'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | **Line 38** |
| `templateKotlinGradlePluginVersion` | `'2.4.20'` | `packages/flutter_tools/lib/src/android/gradle_utils.dart` | **Line 45** |
| `warnGradleVersion` | `Version(9, 5, 0)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 87** |
| `errorGradleVersion` | `Version(9, 3, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 88** |
| `warnAGPVersion` | `AndroidPluginVersion(9, 3, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 92** |
| `errorAGPVersion` | `AndroidPluginVersion(9, 1, 1)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 93** |
| `warnKGPVersion` | `Version(2, 4, 20)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 96** |
| `errorKGPVersion` | `Version(2, 4, 10)` | `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt` | **Line 97** |

---

## 2. JNI Native Source Verification (`jni 1.2.1`)

* **Complete Source Reading:**
  * Read complete `src/dartjni.c` (551 lines), `src/include/dart_api_dl.c` (80 lines), `src/third_party/global_jni_env.c` (2758 lines), and headers `dartjni.h` (368 lines), `dart_api_dl.h` (175 lines), `global_jni_env.h` (559 lines), `jni_constants.h` (39 lines).
* **Compilation Path & Conditional Logic:**
  * Under `#if defined(__ANDROID__)`, `Java_com_github_dart_1lang_jni_JniPlugin_setClassLoader` receives the Java `ClassLoader` from `JniPlugin.java` during initialization and stores it in `jni_context.classLoader`.
  * `src/CMakeLists.txt` configures `add_library(jni SHARED "dartjni.c" "third_party/global_jni_env.c" "include/dart_api_dl.c")`, links `log`, and adds `-Wl,-z,max-page-size=16384` for Android 15 16kB page alignment support.
* **Java Helper:** `android/src/main/java/com/github/dart_lang/jni/JniPlugin.java` (25 lines) + shared Java classes in `java/src/main/java/` (`PortContinuation.java`, `PortProxy.java`). **0 Kotlin files.**
* **Excluded Artifacts:** `.cxx/`, `build/`, `.gradle/`.

---

## 3. SQLite AAR Verification (`sqlite3_flutter_libs 0.5.42`)

* **Local AAR Artifact Location:** Cached in Gradle's global dependency store:  
  `C:\Users\Ling\.gradle\caches\modules-2\files-2.1\eu.simonbinder\sqlite3-native-library\3.52.0\17ce197cd3ff05fe29fe07d929153736dc17abc6\sqlite3-native-library-3.52.0.aar`
* **Transformed AAR Content Inspection:** Inspected Gradle transform cache:  
  `C:\Users\Ling\.gradle\caches\9.3.1\transforms\649780bf1675dfc942a283a3e7368f6a\workspace\transformed\sqlite3-native-library-3.52.0\jni\`
* **Verified Native Shared Libraries (`.so`):**
  * `arm64-v8a/libsqlite3.so`
  * `armeabi-v7a/libsqlite3.so`
  * `x86_64/libsqlite3.so`
* **Execution Mechanics:** `sqlite3_flutter_libs` packages pre-compiled `.so` binaries via AAR dependency `eu.simonbinder:sqlite3-native-library:3.52.0`. It does NOT build C/C++ source code via CMake or NDK. `Sqlite3FlutterLibsPlugin.java` provides a fallback `System.loadLibrary("sqlite3")` method channel handler for Android 6.0.1 loader compatibility.

---

## 4. `path_provider_android 2.3.1` JNI Call-Chain Verification

* **Package Structure:** No `android/` directory or Gradle build script exists at package root.
* **Resolved Dependency Versions (`pubspec.lock`):** `jni: "1.2.1"`, `jni_flutter: "1.1.0"`.
* **Dart JNI Call-Chain Analysis:**
  1. `PathProviderAndroid` (`lib/src/path_provider_android_real.dart` 153 lines) initializes `_applicationContext`:
     `late final Context _applicationContext = androidApplicationContext.as(Context.type);`
     `androidApplicationContext` is provided by `package:jni_flutter` (`JniFlutterPlugin.getApplicationContext()`), returning the Android `android.content.Context` instance.
  2. `getApplicationSupportPath()` calls `_applicationContext.filesDir` (JNI call to `android.content.Context.getFilesDir()`), returning a `java.io.File`. Retrieves `file.path` via `toDartString()`.
  3. `getApplicationCachePath()` calls `_applicationContext.cacheDir` (JNI call to `android.content.Context.getCacheDir()`).
  4. `getExternalStoragePath()` calls `_applicationContext.getExternalFilesDir(null)` (JNI call to `android.content.Context.getExternalFilesDir()`).
  5. `getExternalCachePaths()` / `getExternalStoragePaths()` call `_applicationContext.externalCacheDirs` and `_applicationContext.getExternalFilesDirs()`.
* **Conclusion:** All platform calls execute via Dart FFI through `package:jni`'s compiled native library `libdartjni.so` and `package:jni_flutter`'s application context plugin. `path_provider_android` delegates all Android native execution to `jni` and `jni_flutter`.

---

## 5. Legacy AGP Classpath Assessment

* **Evaluated Dependencies:**
  * `flutter_secure_storage-9.2.4` (`classpath 'com.android.tools.build:gradle:8.5.1'`)
  * `sqlite3_flutter_libs-0.5.42` (`classpath("com.android.tools.build:gradle:8.7.3")`)
* **Gradle Classloader Interaction:**
  When the root project applies AGP 9.3.1 via `settings.gradle.kts` (`id("com.android.application") version "9.3.1" apply false`), AGP version **`9.3.1`** is loaded into the parent buildscript classloader.
  When subprojects (`:flutter_secure_storage`, `:sqlite3_flutter_libs`) execute `apply plugin: 'com.android.library'`, Gradle resolves the plugin against the root project's parent classloader (`9.3.1`).
  Subproject buildscript classpath declarations requesting older AGP versions (8.5.1 / 8.7.3) are ignored because AGP classes are already loaded in the parent classloader.
* **Remaining Uncertainty:** Subproject buildscript classpath declarations do NOT cause Gradle build errors when the root project supplies AGP 9.3.1, but exact Gradle runtime classloader isolation behavior under Gradle 9.5.0 remains unverified by physical build execution.

---

## 6. Strict Evidence Classification Matrix

| Plugin | Directly Verified | Officially Documented | Reasonable Inference | Not Verified |
| :--- | :--- | :--- | :--- | :--- |
| **`flutter_secure_storage 9.2.4`** | Complete `android/build.gradle` (52 lines); 9 Java source files; 0 Kotlin files; `security-crypto:1.1.0-alpha06` & `tink-android:1.9.0` dependencies. | AndroidX Security & Tink compatibility with AGP 8/9. | Pure Java plugin using modern AGP DSL (`namespace`, `compileSdk`) resolves against root project's AGP 9.3.1 classloader. | Physical compilation and runtime execution during an actual build. |
| **`sqlite3_flutter_libs 0.5.42`** | Complete `android/build.gradle` (42 lines); 1 Java source file (`Sqlite3FlutterLibsPlugin.java`); 0 Kotlin files; `sqlite3-native-library:3.52.0` AAR cached locally in Gradle transforms with pre-built `libsqlite3.so` binaries (`arm64-v8a`, `armeabi-v7a`, `x86_64`). | AGP 9.x packaging support for AAR pre-compiled native libraries. | Java library plugin using modern AGP DSL (`namespace`, `compileSdk`) requires no C/C++ compilation or KGP migration. | Physical compilation and runtime execution during an actual build. |
| **`jni 1.2.1`** | Complete `android/build.gradle` (78 lines); complete `src/CMakeLists.txt` (62 lines); complete C sources (`dartjni.c`, `dart_api_dl.c`, `global_jni_env.c`) and headers; 1 Java file (`JniPlugin.java`) + shared Java files; 0 Kotlin files; NDK 16kB page alignment flag (`-Wl,-z,max-page-size=16384`). | AGP 9.x `externalNativeBuild.cmake` support. | C/Java plugin using standard AGP NDK integration builds under AGP 9.3.1. | Physical NDK/CMake compilation during an actual build. |
| **`jni_flutter 1.1.0`** | Complete `android/build.gradle` (45 lines); complete `JniFlutterPlugin.java` (76 lines); 0 Kotlin files. | Standard Flutter Android embedding Java plugin. | Pure Java plugin using modern AGP DSL (`namespace`, `compileSdk`) builds under AGP 9.3.1. | Physical compilation and runtime execution during an actual build. |
| **`path_provider_android 2.3.1`** | Complete `lib/src/path_provider_android_real.dart` (153 lines); `lib/src/path_provider.g.dart` JNI wrappers; `pubspec.yaml` `dartPluginClass` declaration; resolved `jni: 1.2.1` and `jni_flutter: 1.1.0` in `pubspec.lock`. | Flutter FFI/JNI federated plugin architecture (`dartPluginClass`). | Delegates all native execution to `jni` and `jni_flutter`. AGP compatibility is 100% determined by `jni` and `jni_flutter`. | Physical runtime execution during an actual app run. |

---

## 7. Reassessed Configuration B & Fix Plan

Candidate Configuration B (Flutter Template Default) remains 100% justified:
* **AGP:** `9.3.1`
* **Gradle Wrapper:** `9.5.0`
* **External KGP:** `2.4.20`
* **Properties:** `android.builtInKotlin=false`, `android.newDsl=false`

### Smallest Justified Configuration Fix (2 Files Only)

#### 1. `android/settings.gradle.kts`
```kotlin
// Line 18:
id("com.android.application") version "9.3.1" apply false
// Line 19:
id("org.jetbrains.kotlin.android") version "2.4.20" apply false
```

#### 2. `android/gradle/wrapper/gradle-wrapper.properties`
```properties
# Line 6:
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip
```

*(All other files—including `android/app/build.gradle.kts` and `android/gradle.properties`—remain untouched.)*

---

## Final Verdict

### **READY FOR CONTROLLED FIX**

> **FINAL EVIDENCE VERIFICATION COMPLETE:** All 9 Flutter SDK line references verified, JNI C sources completely read, SQLite AAR transformed binaries directly inspected in Gradle cache, path_provider Dart JNI call chain traced, legacy buildscript classpaths analyzed, and evidence strictly categorized across 4 tiers. Awaiting explicit authorization to apply the 2-file controlled fix in `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`.
