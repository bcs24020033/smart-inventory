# Smart Inventory — Autonomous Continuation Development Backlog

**Date:** 2026-12-16  
**Baseline Git Tag:** `hold-baseline-20261216` (`16a735d`)  
**Scope Rule:** Only technically independent, non-blocked engineering enhancements that preserve all 5 unapproved Owner Governance Gates and all 3 protected files.

---

## 1. Completed Non-Blocked Backlog Items

| ID | Platform | Priority | Description | Status | Verification |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **B-01** | Backend | High | Add RBAC-protected CSV export endpoint `GET /api/v1/reports/export?type=balances\|transactions\|audit` with RFC 4180 escaping and spreadsheet formula-injection neutralization (`^[=+\-@\t\r]` prefixed with `'`). | **DONE** | `backend/test/continuation.test.js` (`15/15` PASS) |
| **B-02** | Backend | High | Add authenticated `POST /api/v1/auth/change-password` endpoint verifying `currentPassword`, enforcing `>= 8` char strength, rotating `password_hash`, revoking all active `refresh_tokens`, and issuing fresh tokens (zero schema change). | **DONE** | `backend/test/continuation.test.js` (`15/15` PASS) |
| **B-03** | Backend | Medium | Add optional server-side query filters (`?type=`, `?status=`, `?q=`) on `GET /api/v1/inventory/transactions` and (`?action=`, `?q=`) on `GET /api/v1/audit-logs`. | **DONE** | `backend/test/continuation.test.js` (`15/15` PASS) |
| **W-01** | Web Admin | Critical | Fix concurrent 401 refresh-token race in `SmartInventoryApiClient` using a single-flight `refreshInFlight` promise mutex so `Promise.all` workspace reloads cannot revoke single-use rotated refresh tokens and falsely log users out. | **DONE** | `web_admin/src/__tests__/continuation.test.tsx` (`12/12` PASS) |
| **W-02** | Web Admin | High | Add `sessionStorage` session persistence (`smart_inventory_session_v1`, cleared on logout/401), `lastSyncedAt` header telemetry, `Alt+R` refresh shortcut, graceful `custom-roles` fetch guard, and authenticated `downloadCsv()` client helper. | **DONE** | `web_admin/src/__tests__/continuation.test.tsx`, `tsc --noEmit` (`0` errors), Vite build PASS |
| **W-03** | Web Admin | Medium | Add live client-side search/type filters on Balances, Ledger, and Audit Trail, CSV export buttons on Dashboard/Inventory/Admin Governance pages, and modal default-ID synchronization (`openMoveModal`, `openTransferModal`, `openReserveModal`). | **DONE** | `web_admin/src/__tests__/continuation.test.tsx` (`12/12` PASS) |
| **F-01** | Flutter | High | Persist custom REST API base URL via `ISecureStorageService` in `SyncViewModel`, restore automatically on app startup, wire `secureStorage` in `lib/main.dart`, and expose a **Configure Server URL** bottom sheet (with Save & Reset Default) directly on `LoginView` before sign-in. | **DONE** | `test/continuation_enhancements_test.dart` (`71/71` PASS) + Android 17 emulator live verification |
| **F-02** | Flutter | Medium | Add `textInputAction` and `onSubmitted` props to `GlassTextField` and wire keyboard `Next` -> `Done` sign-in submission on `LoginView` and API URL sheet. | **DONE** | `test/continuation_enhancements_test.dart` + Android 17 emulator live `KEYCODE_ENTER` login |
| **F-03** | Flutter | Medium | Add `lastSyncedAt` telemetry and `retryAllBlockedOperations()` batch-retry action to `SyncViewModel` and `SyncMonitorView` (with Light/Dark zero-overflow verification). | **DONE** | `test/continuation_enhancements_test.dart` + Android 17 emulator live `Pull Latest` verification |
| **F-04** | Flutter | Low | Eliminate all 18 `prefer_initializing_formals` `dart analyze` info lints across 7 Dart source files without modifying any protected file. | **DONE** | `dart analyze lib/ test/` (`0` errors, `0` warnings, `0` `prefer_initializing_formals`) |
| **F-05** | DX / Scripts | Low | Add zero-secret local demo stack launcher `scripts/start_local_demo.ps1` for starting Backend (port `4000`) and Web Admin (port `5173`) cleanly with health checks and teardown. | **DONE** | Script authored, secret-hygiene verified |
| **F-06** | Flutter Tests | High | Add comprehensive automated unit and widget tests (`test/continuation_enhancements_test.dart`) covering F-01, F-02, F-03, and Light/Dark layout safety. | **DONE** | `flutter test` (`71/71` PASS, `1` gated F2.2 Drift test skipped) |

---

## 2. Intentionally Deferred / Governance-Blocked Backlog

The following items remain strictly deferred and **MUST NOT** be executed until the respective Owner Governance Gate is formally ratified (see `BLOCKED_ITEMS.md`):

- **G-01:** F2.1 Database Design Revision 6 Gate 1 sign-off.
- **G-02:** Tier-2 Policy Ratification (43 OPEN items currently using provisional defaults).
- **G-03:** Backend SQLite Schema Normalization Alignment (`backend/src/db/schema.js` frozen).
- **G-04:** F2.2 Drift Database Implementation (`lib/services/database_service.dart`, `pubspec.yaml`, `android/settings.gradle.kts` frozen; `0` `.g.dart`/`.drift` files).
- **G-05:** Production Hosting, Persistent Database/Media Storage, TLS/Domain Provisioning, and Android Release Keystore Signing.
- **G-06:** Physical Android Device Hardware QA (USB/LAN real hardware verification — separate from emulator validation).
