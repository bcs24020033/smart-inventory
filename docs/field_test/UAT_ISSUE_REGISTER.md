# Smart Inventory — Central UAT & Emulator Defect Register

**Maintained By:** Project Engineering / QA & UAT Coordinator  
**Last Updated:** 2026-12-17  
**Branch:** `feature/streamlit-web-admin-migration`  
**Open Critical / High Defects:** `0`

---

## 1. Severity & Classification Legend

- **Severity:** `Critical` | `High` | `Medium` | `Low` | `Informational`
- **Classification:** `Application defect` | `Backend defect` | `Database defect` | `Emulator configuration issue` | `Network/environment issue` | `Expected limitation`
- **Status:** `OPEN` | `IN PROGRESS` | `FIXED & VERIFIED` | `PENDING OWNER ACTION` | `DOCUMENTED LIMITATION`

---

## 2. Recorded Issues & Resolutions

### Issue `EMU-DEF-001` — Android API 37 Connectivity Callback Fails to Transition UI to Offline Mode on Airplane Mode

| Field | Details |
|---|---|
| **Issue ID** | `EMU-DEF-001` |
| **Date** | 2026-12-17 |
| **Environment** | Android Emulator (`Medium_Phone_API_37.0`, API 37, x86_64, `emulator-5554`) + isolated User Backend (`:4000`) |
| **Module** | Native Android Connectivity Bridge (`android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`) |
| **Classification** | Application defect |
| **Tester Role** | Automated/Guided Emulator QA (`OWNER` test session) |
| **Severity** | **High** (blocked automatic Offline Mode detection and reliable offline-to-online reconnect trigger) |
| **Reproduction Steps** | 1. Launch app on Android API 37 Emulator and sign in (`Online`).<br>2. Enable Airplane Mode (`adb shell cmd connectivity airplane-mode enable`).<br>3. Confirm Android reports `Active default network: none`.<br>4. Observe Flutter Dashboard connectivity badge. |
| **Expected Result** | Connectivity badge immediately transitions from `Online` to `Offline Mode`, routing subsequent mutations cleanly into the offline Drift sync queue without waiting for socket timeouts. |
| **Actual Result** | Dashboard continued displaying `Online` even after Android dropped the active network. |
| **Screenshot / Log Evidence** | Emulator UI state XML captured `Online` badge while `adb shell dumpsys connectivity` showed `Active default network: none`. |
| **Root Cause** | On Android API 37, `ConnectivityManager.NetworkCallback.onLost(network)` fires while `cm.activeNetwork` can still transiently reference the departing `network`. Calling `isNetworkConnected()` without excluding the lost `network` returned `true`, suppressing the `false` event on the `EventChannel`. |
| **Fix** | Updated `MainActivity.kt` to:<br>1. Add `excludingNetwork: Network? = null` to `isNetworkConnected(...)` so `onLost(network)` explicitly ignores the departing network and verifies remaining networks' `NET_CAPABILITY_INTERNET` + `NET_CAPABILITY_VALIDATED`.<br>2. Schedule a `300ms` deferred re-check via `Handler(Looper.getMainLooper()).postDelayed(...)` to settle transient handoffs.<br>3. Implement `onUnavailable()` to emit `false`. |
| **Changed Files** | `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt` |
| **Regression Test** | Rebuilt fresh `app-debug.apk` (`SHA-256: 9B86753A8BE8C0086041A70D4560A2F683BE036B62084A51252F33813F0721C9`) + full Flutter suite (`117/117 PASS`) + live Emulator Airplane Mode toggle/cold-restart/reconnect read-after-sync verification. |
| **Retest Result** | **PASS** — Enabling Airplane Mode transitioned UI immediately to `Offline Mode`; queued `Stock In (+1 EA)` persisted across cold restart (`am force-stop`); disabling Airplane Mode automatically restored `Online`, synced the mutation (`Sync Queue: 0, 1 ACK'd`), and server read-after-sync confirmed `on_hand: 120000000 -> 121000000`. Zero `logcat` errors. |
| **Final Status** | **FIXED & VERIFIED** |

---

### Issue `EMU-ENV-001` — Emulator Software Renderer Crash on Windows Host with Discrete RTX GPU

| Field | Details |
|---|---|
| **Issue ID** | `EMU-ENV-001` |
| **Date** | 2026-12-17 |
| **Environment** | Windows Host (`NVIDIA GeForce RTX 5050 Laptop GPU`) + Android Emulator `37.3.10.0` (`Medium_Phone_API_37.0`) |
| **Module** | Emulator Host Configuration (not application code) |
| **Classification** | Emulator configuration issue |
| **Tester Role** | Emulator QA Engineer |
| **Severity** | Informational |
| **Reproduction Steps** | Launch AVD with `-gpu swiftshader_indirect` on Windows host. |
| **Expected Result** | Emulator stays online throughout interactive testing. |
| **Actual Result** | Emulator exited unexpectedly after ~3 minutes under software rendering. |
| **Screenshot / Log Evidence** | Shell session `shell-18` termination vs. `shell-29` clean boot (`Boot completed in 26886 ms`) using `-gpu host -no-snapshot-load`. |
| **Root Cause** | Software OpenGL fallback (`swiftshader_indirect`) instability on API 37 AVD when host Vulkan/OpenGL hardware GPU is available. |
| **Fix** | Launch Emulator with `-gpu host -no-snapshot-load` (uses RTX 5050 Vulkan/OpenGL ES host translation). |
| **Changed Files** | None (runtime launch flag only). |
| **Regression Test** | Full multi-step Emulator QA session (Login, Dark Mode, GPS, Camera, Gallery, Airplane Mode, Cold Restart, Auto-Sync) ran continuously with zero crashes. |
| **Retest Result** | **PASS** |
| **Final Status** | **FIXED & VERIFIED** (Environment Procedure Documented) |

---

### Issue `SEC-ST-001` through `SEC-ST-007` — Phase 1 & 2 Streamlit Security Findings (Cross-Reference)

| ID | Summary | Classification | Severity | Final Status |
|---|---|---|---|---|
| `SEC-ST-001` | Stored XSS via unescaped HTML interpolation in Streamlit cards/tables | Application defect (`streamlit_admin/app.py`) | **High** | **FIXED & VERIFIED** (`29/29` pytest PASS) |
| `SEC-ST-002` | Cross-workspace FK / BOLA gaps on write queries | Application defect (`catalog_service.py`, `admin_service.py`, `inventory_service.py`) | **High** | **FIXED & VERIFIED** (`29/29` pytest PASS) |
| `SEC-ST-003` | `postgres` role cannot `SET LOCAL ROLE smart_inventory_app` without explicit `GRANT` | Database governance proposal (`docs/final_security/proposed_004_grant_app_role.sql`) | **Medium** | **PENDING OWNER ACTION** (Do NOT auto-execute without owner approval) |
| `SEC-ST-004` | Unbounded password length passed to scrypt KDF | Application defect (`utils/crypto.py`, `services/auth_service.py`) | **Medium** | **FIXED & VERIFIED** (`MAX_PASSWORD_LENGTH = 128`) |
| `SEC-ST-005` | Unbounded rate-limiter map & username-enumeration timing delta | Application defect (`auth/rbac.py`, `services/auth_service.py`) | **Medium** | **FIXED & VERIFIED** (LRU-bounded limiter + dummy scrypt equalization) |
| `SEC-ST-006` | GoTrue client cleanup & live DB session revocation detection | Application defect (`services/auth_service.py`, `app.py`) | **Low** | **FIXED & VERIFIED** (Atomic cleanup + `verify_live_session()`) |
| `SEC-ST-007` | In-memory rate limiter resets on container restart (single-instance Streamlit Cloud limitation) | Expected limitation | **Informational** | **DOCUMENTED LIMITATION** |

---

## 3. Human Multi-Department UAT Issue Intake Template

*(Human testers add new entries starting from `UAT-DEF-001` during live UAT execution. Zero fabricated entries are included.)*

```markdown
### Issue `UAT-DEF-001` — <Short Title>

| Field | Details |
|---|---|
| **Issue ID** | `UAT-DEF-001` |
| **Date** | YYYY-MM-DD |
| **Environment** | Android Emulator API 37 / Streamlit Web Admin (Browser & OS) |
| **Module** | Auth / Dashboard / Inventory / Warehouse / Sync / Notifications / Admin |
| **Classification** | Application defect / Backend defect / Database defect / Emulator configuration issue / Network/environment issue / Expected limitation |
| **Tester Role** | Warehouse / Inventory / Management-Admin / General Staff / Independent Tester |
| **Severity** | Critical / High / Medium / Low / Informational |
| **Reproduction Steps** | 1. ...<br>2. ...<br>3. ... |
| **Expected Result** | ... |
| **Actual Result** | ... |
| **Screenshot / Log Evidence** | Link or filename |
| **Root Cause** | TBD |
| **Fix** | TBD |
| **Changed Files** | TBD |
| **Regression Test** | TBD |
| **Retest Result** | PENDING |
| **Final Status** | OPEN |
```
