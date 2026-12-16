# Smart Inventory — Defect Register

**Audit Date:** 2026-12-16  
**Baseline Commit:** `e769e96` (`feat/cloud-supabase-drift-gate1-5`)  
**Total Defects Logged:** 4 (0 Critical, 2 High, 2 Medium, 0 Low)  
**Open Critical / High Defects:** **0**

---

## 1. Defect Summary Matrix

| ID | Severity | Area | Root Cause | Resolution | Regression Evidence | Status |
| :--- | :---: | :--- | :--- | :--- | :--- | :---: |
| `QA-DEF-001` | **HIGH** | Mobile Admin Console ViewModel | REST path & payload contract drift vs. `backend/src/routes/catalogRoutes.js` & `inventoryRoutes.js` | Updated endpoints & payload fields in `lib/viewmodels/admin_portal_viewmodel.dart` | New loopback HTTP test in `test/mobile_dual_login_admin_test.dart` + Live `:4001` emulator run (11/11 HTTP `200 OK`) | **CLOSED (VERIFIED)** |
| `QA-DEF-002` | **HIGH** | Mobile Admin Console UI | JSON property name mismatch vs. backend snake_case / dashboard response shapes | Updated field extractors & added Low Stock KPI in `lib/features/admin/mobile_admin_console_view.dart` | Live `:4001` emulator run: `Avail: 110.00 EA`, `Avail: 42.50 L`, `3 Products`, `1 Low Stock`, `1 Expiring Soon`, `FEFO (4)` | **CLOSED (VERIFIED)** |
| `QA-DEF-003` | **MEDIUM** | Native Android Kotlin Bridge | Missing `REQ_NOTIF` handler in `onRequestPermissionsResult` dropped first alert on Android 13+; concurrent `MethodChannel.Result` overwrite risk | Cached `pendingNotifTitle`/`pendingNotifBody`, auto-dispatched on grant, added `BUSY` guards in `MainActivity.kt` | Fresh Debug APK on Android 17 emulator: tapped `Test Alert` -> tapped `Allow` -> `dumpsys notification` confirmed immediate delivery (`channel=smart_inventory_alerts`, `importance=3`) | **CLOSED (VERIFIED)** |
| `QA-DEF-004` | **MEDIUM** | React Web Admin Login UX | `LoginPage.tsx` exposed Register & Guest UI while Independent Admin Backend (`:4001`) rejects both with HTTP `403` (`ADMIN_REGISTER_FORBIDDEN` / `ADMIN_GUEST_FORBIDDEN`) | Updated inline policy banner to explicitly notify admins that Register/Guest are disabled on `:4001` (preserving existing `auth_and_guest.test.tsx` test contract) | `web_admin`: `21/21` Vitest PASS, `tsc --noEmit` 0 errors, Vite production build PASS | **CLOSED (MITIGATED)** |

---

## 2. Detailed Defect Records

### `QA-DEF-001` — Mobile Admin Console Wrong REST Endpoints & Product Create Payload
- **Severity:** HIGH (Functional Blocker on live Admin Backend `:4001`)
- **Discovery Phase:** Phase 2 Deep Contract & Traceability Audit
- **Affected File:** `lib/viewmodels/admin_portal_viewmodel.dart`
- **Observed Defect Before Fix:**
  - `refreshAll()` requested `GET /inventory/batches`, `GET /catalog/products`, `GET /catalog/warehouses`, and `GET /catalog/uoms`, all of which return **HTTP 404** on `backend/src/routes/catalogRoutes.js` and `inventoryRoutes.js` (actual routes: `/batches`, `/products`, `/warehouses`, `/units`, `/categories`).
  - Parsed `uomsRes['uoms']` instead of `uomsRes['units']` and did not filter `PACKAGING` units out of base unit choices.
  - `createProduct()` omitted required `categoryId` and sent `isExpirable` instead of `batchTrackingEnabled`, causing HTTP `400` validation failures on `POST /api/v1/products`.
- **Fix Applied:**
  - Switched `refreshAll()` to `/batches`, `/products`, `/warehouses`, `/units`, and `/categories`.
  - Filtered `PACKAGING` dimension units from base unit selections.
  - Added automatic `'General'` category fallback creation if workspace has no category yet, and sent `categoryId` + `batchTrackingEnabled` on `POST /products`.
- **Verification:**
  - Automated regression test added in `test/mobile_dual_login_admin_test.dart` (`QA-DEF-001 Regression`) — **PASS**.
  - Live Android 17 Emulator against real Node.js Admin Backend (`10.0.2.2:4001`): server access log verified **HTTP `200 OK`** on all 11 Admin Console endpoints (`0` HTTP 404s).

---

### `QA-DEF-002` — Mobile Admin Console JSON Field Mapping Mismatch
- **Severity:** HIGH (Data Integrity / Misleading `0.00` KPIs & Stock Display)
- **Discovery Phase:** Phase 2 Deep Contract Audit
- **Affected File:** `lib/features/admin/mobile_admin_console_view.dart`
- **Observed Defect Before Fix:**
  - Overview KPIs read non-existent `dashboard['expiringSoonBatches']` and `dashboard['expiredBatches']` instead of deriving counts from `dashboard['expiringBatches']` and `kpis['lowStockCount']`.
  - Stock Balance cards read `b['available_scaled']` (always `null` -> rendered `0.00`) instead of `b['available_quantity_scaled']`, and omitted `base_unit_code`.
  - FEFO batch cards read `lot_number` instead of `batch_number`.
  - Catalog cards read `is_expirable` instead of `batch_tracking_enabled`.
- **Fix Applied:**
  - Mapped exact backend keys (`available_quantity_scaled`, `base_unit_code`, `batch_number`, `batch_tracking_enabled`, `kpis['lowStockCount']`, and `expiringBatches` date-partitioned into Expired vs. Expiring Soon).
- **Verification:**
  - Live Android 17 Emulator UI dump confirmed: `3 Products (SKUs)`, `2 Warehouses`, `1 Low Stock`, `1 Expiring Soon`, `0 Expired Batches`, `4 Active Members`, `1 Audit Events`, `Stock (5)`, `FEFO (4)`, `Catalog (3)`, `Sites (2)`, `Avail: 110.00 EA`, `Avail: 42.50 L`.

---

### `QA-DEF-003` — Android 13+ First-Run Notification Dropped & Unprotected Concurrent MethodChannel Callbacks
- **Severity:** MEDIUM (Platform Integration Reliability)
- **Discovery Phase:** Phase 2 Native Kotlin Bridge Audit
- **Affected File:** `android/app/src/main/kotlin/com/smartinventory/smart_inventory/MainActivity.kt`
- **Observed Defect Before Fix:**
  - On Android 13+ (API 33+, including API 37 emulator), `showLocalNotification()` called `requestPermissions(POST_NOTIFICATIONS, REQ_NOTIF)` and immediately returned `false` without saving the pending notification payload or handling `REQ_NOTIF` in `onRequestPermissionsResult`. After the user tapped **Allow**, no notification appeared until they manually retried.
  - `pendingLocationResult`, `pendingCameraResult`, and `pendingGalleryResult` could overwrite an active pending `MethodChannel.Result` if invoked twice rapidly.
- **Fix Applied:**
  - Added `pendingNotifTitle` / `pendingNotifBody` fields and handled `REQ_NOTIF` in `onRequestPermissionsResult` so granting permission immediately dispatches the queued notification.
  - Added `BUSY` guards for `pendingLocationResult`, `pendingCameraResult`, and `pendingGalleryResult`.
- **Verification:**
  - Fresh Debug APK on Android 17 (`emulator-5554`): cleared app data, tapped `Test Alert`, tapped **Allow** on Android system permission prompt, and immediately ran `adb shell dumpsys notification --noredact`: verified `NotificationRecord` for `com.smartinventory.smart_inventory` (`channel=smart_inventory_alerts`, `title=Smart Inventory Alert`, `text=Apex BioLogistics Hub: 3 unread operational alert(s).`).

---

### `QA-DEF-004` — Web Admin Login UI Exposes Register/Guest Controls Rejected by Admin Backend (`:4001`)
- **Severity:** MEDIUM (UX Clarity / Policy Alignment)
- **Discovery Phase:** Phase 2 Web Admin Contract Audit
- **Affected File:** `web_admin/src/pages/LoginPage.tsx`
- **Observed Defect Before Fix:**
  - When connected to the Independent Admin Backend (`:4001`), self-registration returns `403 ADMIN_REGISTER_FORBIDDEN` and guest login returns `403 ADMIN_GUEST_FORBIDDEN`, yet the Web Admin login card displayed generic messaging without warning admins of the `:4001` restriction.
- **Fix Applied:**
  - Updated the login guidance banner in `LoginPage.tsx` to explicitly document that Admin Backend `:4001` requires an OWNER/ADMIN/MANAGER account and rejects self-registration/guest access with HTTP `403`, while preserving compatibility with the existing `web_admin/src/__tests__/auth_and_guest.test.tsx` test suite.
- **Verification:** `web_admin`: `21/21` Vitest PASS, `tsc --noEmit` 0 errors, Vite build PASS. (Optional post-assignment UX improvement: remove Register/Guest buttons completely when `VITE_API_BASE_URL` targets `:4001` and update `auth_and_guest.test.tsx` accordingly.)
