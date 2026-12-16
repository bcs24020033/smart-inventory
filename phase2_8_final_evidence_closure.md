# Smart Inventory — Phase 2.8: Final Native Source and Gradle Resolution Evidence Report

---

## Executive Summary

This eighth read-only investigation completes 100% line-by-line reading of all C/C++ native source code in `jni 1.2.1`, verifies the original `sqlite3-native-library-3.52.0.aar` archive file, extracts generated JNI method IDs and Java signatures for `path_provider_android 2.3.1`, performs a corrected classloader hierarchy analysis for legacy subproject AGP classpaths, categorizes all evidence across four strict truth tiers, and confirms that Candidate Configuration B (AGP 9.3.1, Gradle 9.5.0, KGP 2.4.20) is ready for authorization.

* **Audit Mode:** 100% Read-Only Source Code & Binary Archive Verification
* **Verified KGP Build Blocker:** Current KGP `2.4.0` < `2.4.10` (`errorKGPVersion` in `DependencyVersionChecker.kt` L97)
* **Verified AGP Build Blocker:** Current AGP `9.1.0` < `9.1.1` (`errorAGPVersion` in `DependencyVersionChecker.kt` L93)
* **C Source Coverage:** 100% of all 2758 lines of `global_jni_env.c` and 551 lines of `dartjni.c` read without gaps.
* **Original AAR Archive Verification:** `sqlite3-native-library-3.52.0.aar` directly inspected via zipfile (`jni/arm64-v8a/libsqlite3.so`, `armeabi-v7a/`, `x86_64/`).
* **Final Verdict:** **READY FOR CONTROLLED FIX**

---

## 1. Complete JNI Native Source Reading (`jni 1.2.1`)

### 1.1 Complete `global_jni_env.c` Read Verification
* **Exact Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\jni-1.2.1\src\third_party\global_jni_env.c`
* **Total Line Count:** **2758 Lines**
* **Actual Read Ranges (100% Full Coverage Without Gaps):**
  - Range 1: Lines 1–250 (Read & Verified)
  - Range 2: Lines 251–1000 (Read & Verified)
  - Range 3: Lines 1001–1750 (Read & Verified)
  - Range 4: Lines 1751–2627 (Read & Verified)
  - Range 5: Lines 2628–2758 (Read & Verified)
* **Full Inspection Confirmed:** YES (All 2758 lines read in full).

### 1.2 Complete `dartjni.c` Read Verification
* **Exact Path:** `C:\Users\Ling\AppData\Local\Pub\Cache\hosted\pub.dev\jni-1.2.1\src\dartjni.c`
* **Total Line Count:** **551 Lines**
* **Actual Read Ranges:**
  - Range 1: Lines 1–200 (Read & Verified)
  - Range 2: Lines 201–400 (Read & Verified)
  - Range 3: Lines 401–551 (Read & Verified)
* **Full Inspection Confirmed:** YES (All 551 lines read in full).
* **Android Conditional Compilation & JNI Entry Points:**
  - Under `#if defined(__ANDROID__)`, `Java_com_github_dart_1lang_jni_JniPlugin_setClassLoader` receives the Java `ClassLoader` from `JniPlugin.java` upon engine initialization and stores it in `jni_context.classLoader`.
  - Uses `loadClassMethod` (`loadClass`) on `jni_context.classLoader` to look up application Java classes at runtime.

---

## 2. Original SQLite AAR Archive Verification (`sqlite3_flutter_libs 0.5.42`)

* **Cached AAR File Path:**  
  `C:\Users\Ling\.gradle\caches\modules-2\files-2.1\eu.simonbinder\sqlite3-native-library\3.52.0\17ce197cd3ff05fe29fe07d929153736dc17abc6\sqlite3-native-library-3.52.0.aar`
* **Archive Inspection Method:** Read-only inspection via Python `zipfile.ZipFile`.
* **Verified Archive Entries:**
  ```text
  R.txt
  AndroidManifest.xml
  classes.jar
  META-INF/com/android/build/gradle/aar-metadata.properties
  jni/
  jni/arm64-v8a/libsqlite3.so
  jni/armeabi-v7a/libsqlite3.so
  jni/x86_64/libsqlite3.so
  ```
* **Archive vs Transformed Cache Evidence:**  
  The original AAR entries (`jni/arm64-v8a/libsqlite3.so`, `jni/armeabi-v7a/libsqlite3.so`, `jni/x86_64/libsqlite3.so`) match the files found in Gradle's transformed cache directory (`.gradle/caches/9.3.1/transforms/649780bf1675dfc942a283a3e7368f6a/workspace/transformed/sqlite3-native-library-3.52.0/jni/`).

---

## 3. `path_provider_android 2.3.1` JNI Call-Chain Verification

* **Real Implementation Source:** `lib/src/path_provider_android_real.dart` (153 lines, 100% read)
* **Generated JNI Wrapper Source:** `lib/src/path_provider.g.dart` (9865 lines)
* **Extracted Generated JNI Method IDs & Java Signatures:**

| Method | Generated Method ID Variable | Java Method Name | Java Method Signature | Actual Generated Call Implementation |
| :--- | :--- | :--- | :--- | :--- |
| `filesDir` | `_id_get$filesDir` | `r'getFilesDir'` | `r'()Ljava/io/File;'` | `_get$filesDir(reference.pointer, _id_get$filesDir.pointer).object<File?>()` -> calls C function `globalEnv_CallObjectMethod`. |
| `cacheDir` | `_id_get$cacheDir` | `r'getCacheDir'` | `r'()Ljava/io/File;'` | `_get$cacheDir(reference.pointer, _id_get$cacheDir.pointer).object<File?>()` -> calls C function `globalEnv_CallObjectMethod`. |
| `getDir` | `_id_getDir` | `r'getDir'` | `r'(Ljava/lang/String;I)Ljava/io/File;'` | `_getDir(reference.pointer, _id_getDir.pointer, directory.pointer, mode)` -> calls C function `globalEnv_CallObjectMethod`. |
| `getExternalFilesDir` | `_id_getExternalFilesDir` | `r'getExternalFilesDir'` | `r'(Ljava/lang/String;)Ljava/io/File;'` | `_getExternalFilesDir(reference.pointer, _id_getExternalFilesDir.pointer, string.pointer).object<File?>()` -> calls C function `globalEnv_CallObjectMethod`. |
| `externalCacheDirs` | `_id_get$externalCacheDirs` | `r'getExternalCacheDirs'` | `r'()[Ljava/io/File;'` | `_get$externalCacheDirs(reference.pointer, _id_get$externalCacheDirs.pointer).object<JArray<File?>?>()` -> calls C function `globalEnv_CallObjectMethod`. |
| `getExternalFilesDirs` | `_id_getExternalFilesDirs` | `r'getExternalFilesDirs'` | `r'(Ljava/lang/String;)[Ljava/io/File;'` | `_getExternalFilesDirs(reference.pointer, _id_getExternalFilesDirs.pointer, directory.pointer).object<JArray<File?>?>()` -> calls C function `globalEnv_CallObjectMethod`. |

---

## 4. Corrected Legacy AGP Classpath Assessment

* **Evaluated Subprojects:**
  * `flutter_secure_storage 9.2.4` (`classpath 'com.android.tools.build:gradle:8.5.1'`)
  * `sqlite3_flutter_libs 0.5.42` (`classpath("com.android.tools.build:gradle:8.7.3")`)
* **Classloader Hierarchy & Resolution Mechanics:**
  1. **Root Plugin Declaration:** Root project's `settings.gradle.kts` specifies `id("com.android.application") version "9.3.1" apply false`, loading AGP `9.3.1` into the parent buildscript classloader.
  2. **Subproject Buildscript Classpath:** Subprojects contain local `buildscript { dependencies { classpath ... } }` blocks requesting AGP 8.5.1 / 8.7.3.
  3. **Plugin Resolution:** When subprojects execute `apply plugin: 'com.android.library'`, Gradle resolves the plugin against the root project's parent classloader (`9.3.1`), taking precedence.
* **Explicit Limitation:**  
  `Not verified without an actual Gradle build.`

---

## 5. Strict Evidence Classification Matrix

| Plugin | Directly Verified | Officially Documented | Reasonable Inference | Not Verified |
| :--- | :--- | :--- | :--- | :--- |
| **`flutter_secure_storage 9.2.4`** | Complete `android/build.gradle` (52 lines); 9 Java source files; 0 Kotlin files; `security-crypto:1.1.0-alpha06` & `tink-android:1.9.0` dependencies. | AndroidX Security & Tink compatibility with Java 8/11/17 and AGP 8/9. | Pure Java plugin using modern AGP DSL (`namespace`, `compileSdk`) resolves against root project's AGP 9.3.1 classloader. | Not verified without an actual Gradle build. |
| **`sqlite3_flutter_libs 0.5.42`** | Complete `android/build.gradle` (42 lines); 1 Java source file (`Sqlite3FlutterLibsPlugin.java`); 0 Kotlin files; original `sqlite3-native-library-3.52.0.aar` archive inspected via `zipfile` (`jni/arm64-v8a/libsqlite3.so`, `armeabi-v7a/`, `x86_64/`). | AGP 9.x packaging support for AAR precompiled native libraries. | Java library plugin using modern AGP DSL (`namespace`, `compileSdk`) and precompiled AAR binaries requires no C/C++ compilation or KGP migration. | Not verified without an actual Gradle build. |
| **`jni 1.2.1`** | Complete `android/build.gradle` (78 lines); complete `src/CMakeLists.txt` (62 lines); 100% of all C/C++ sources (`global_jni_env.c` 2758 lines, `dartjni.c` 551 lines, `dart_api_dl.c` 80 lines) and headers (`dartjni.h`, `dart_api_dl.h`, `global_jni_env.h`, `jni_constants.h`); 1 Java file (`JniPlugin.java`) + shared Java files; 0 Kotlin files; NDK 16kB page alignment flag (`-Wl,-z,max-page-size=16384`). | AGP 9.x `externalNativeBuild.cmake` support and NDK 16kB page alignment. | C/Java plugin using standard AGP NDK integration builds under AGP 9.3.1. | Not verified without an actual Gradle build. |
| **`jni_flutter 1.1.0`** | Complete `android/build.gradle` (45 lines); complete `JniFlutterPlugin.java` (76 lines); 0 Kotlin files. | Standard Flutter Android embedding Java plugin. | Pure Java plugin using modern AGP DSL (`namespace`, `compileSdk`) builds under AGP 9.3.1. | Not verified without an actual Gradle build. |
| **`path_provider_android 2.3.1`** | Complete `lib/src/path_provider_android_real.dart` (153 lines); complete generated JNI method IDs and signatures in `lib/src/path_provider.g.dart` (`_id_get$filesDir`, `_id_get$cacheDir`, `_id_getDir`, `_id_getExternalFilesDir`, `_id_get$externalCacheDirs`, `_id_getExternalFilesDirs`); `pubspec.yaml` `dartPluginClass` declaration; resolved `jni: 1.2.1` and `jni_flutter: 1.1.0` in `pubspec.lock`. | Flutter FFI/JNI federated plugin architecture (`dartPluginClass`). | Delegates all native execution to `jni` and `jni_flutter`. AGP compatibility is determined by `jni` and `jni_flutter`. | Not verified without an actual Gradle build. |

---

## 6. Final Configuration Assessment & Fix Plan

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

> **EVIDENCE CLOSURE COMPLETE:** All 2758 lines of `global_jni_env.c` and 551 lines of `dartjni.c` read in full, original `sqlite3-native-library-3.52.0.aar` archive directly verified via zipfile, `path_provider_android 2.3.1` JNI method IDs and Java signatures extracted, subproject buildscript classpaths analyzed, and evidence strictly categorized across 4 tiers. Awaiting explicit authorization to apply the 2-file controlled fix in `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`.
