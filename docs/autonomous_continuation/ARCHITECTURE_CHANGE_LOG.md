# Smart Inventory — Autonomous Continuation Architecture Change Log

**Date:** 2026-12-16  
**Baseline:** `hold-baseline-20261216` (`16a735d`)  
**Architectural Impact Level:** **Additive / Non-Breaking Only** (zero schema changes, zero dependency changes, zero protected-file changes).

---

## 1. Backend API Layer (`backend/`)

- **Additive REST Endpoints (No Schema Change):**
  - `GET /api/v1/reports/export?type=balances|transactions|audit`: Streams workspace-scoped CSV exports enforcing existing RBAC permissions (`reports:read` for balances/transactions, `audit:read` for audit logs) with RFC 4180 quoting and formula-injection sanitization.
  - `POST /api/v1/auth/change-password`: Self-service credential rotation reusing existing `users.password_hash` and `refresh_tokens` tables; revokes all active refresh tokens for the user atomically and issues a fresh access/refresh pair.
- **Additive Query Parameters (Backward Compatible):**
  - `GET /api/v1/inventory/transactions`: Accepts optional `type`, `status`, and `q` filters.
  - `GET /api/v1/audit-logs`: Accepts optional `action` and `q` filters.
- **Unchanged Core:** `backend/src/db/schema.js`, immutability triggers, fixed-point `QUANTITY_SCALE = 1,000,000` math, idempotency headers (D24), and RBAC/tenant isolation guards remain intact.

---

## 2. React Web Admin Client (`web_admin/`)

- **Transport Concurrency Hardening (`web_admin/src/api/client.ts`):**
  - Introduced single-flight promise deduplication (`refreshInFlight`) in `SmartInventoryApiClient.refreshAccessToken()`. Concurrent `401` responses from parallel workspace fetches (`Promise.all`) now share one refresh call instead of racing single-use rotated refresh tokens.
  - Added `downloadCsv(type)` reusing bearer auth, workspace context headers, and 401 refresh recovery.
- **Session & UX State (`web_admin/src/App.tsx`, Pages):**
  - Persisted active session metadata in browser `sessionStorage` (`smart_inventory_session_v1`) so tab refreshes preserve workspace session while clearing cleanly on sign-out, 401 expiry, or browser tab close.
  - Added client-side search/type filters and CSV export triggers across Dashboard, Inventory Operations, and Admin Governance pages.

---

## 3. Flutter Mobile Client (`lib/`)

- **Persisted Endpoint Configuration (`lib/viewmodels/sync_viewmodel.dart`, `lib/main.dart`, `lib/features/auth/login_view.dart`, `lib/features/sync/sync_monitor_view.dart`):**
  - Added optional `ISecureStorageService?` injection into `SyncViewModel` (defaulting to `null` for test backward compatibility; wired in `buildSmartInventoryProviders()` in `lib/main.dart`).
  - Stored custom REST API base URLs under `smart_inventory_api_base_url_v1` so custom LAN/dev URLs survive cold restarts and can be edited or reset before sign-in via shared `showApiUrlConfigSheet()`.
- **Sync Observability & Recovery:**
  - Added `SyncViewModel.lastSyncedAt` timestamp telemetry and `retryAllBlockedOperations()` batch re-queue helper surfaced in `SyncMonitorView`.
- **UI Input Ergonomics (`lib/views/components/glass_ui_kit.dart`):**
  - Extended `GlassTextField` with optional `textInputAction` and `onSubmitted` callbacks without breaking existing callers.
- **Persistence & Dependencies Unchanged:**
  - `LocalFileInventoryRepository` remains the active local persistence layer.
  - `lib/services/database_service.dart`, `pubspec.yaml`, and `android/settings.gradle.kts` remain byte-for-byte unchanged (`0` Drift/build_runner additions).
