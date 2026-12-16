# 05 — Security & Stability Regression Report

- **Date:** 2026-12-15
- **Phase:** Phase E — Security & Stability Regression Verification

---

## 1. Security Invariant Regression Matrix

Every critical and high security control remediated in Phase 1 was independently re-verified in Phase 2 (plus the additional Dashboard self-approval guard parity fix):

| Security Control | Audit Reference | Phase 2 Verification Evidence | Status |
| :--- | :--- | :--- | :---: |
| **No Offline Auth OWNER Bypass** | `FAUD-CRIT-01` | `AuthServiceImpl` defaults `allowLocalFallback: false`; `buildSmartInventoryProviders` enforces `false` whenever `useLiveHttpTransport` or `HttpRestApiService` is active (`test/final_remediation_test.dart`). | **PASS** |
| **Cross-Workspace Tenant Isolation (BOLA)** | `FAUD-CRIT-02` | Live Scenario 6 & `security_and_remediation.test.js`: `400 WORKSPACE_MISMATCH` on header/param/query disagreement; workspace-scoped `customRoleId` & sync `categoryId` validated. | **PASS** |
| **OWNER-Only Governance (`RBAC-01` / `OPEN-WS-07`)** | `FAUD-HIGH-02` | Live Scenario 7, Backend tests, Flutter tests, and Web Admin `workflows.test.tsx`: `ADMIN` blocked (`403`) from workspace archive/reactivate and custom role creation; UI buttons hidden for non-`OWNER`. | **PASS** |
| **Custom Role Permission Allowlist** | `FAUD-MED-06` | Live Scenario 7 & Backend tests: wildcard `*` and OWNER-only codes rejected (`422`); Flutter & Web Admin expose identical colon-notation allowlist. | **PASS** |
| **Token Refresh Rotation & Revoked Member Live Block** | `D01` / `D02` | Live Scenario 1 & `backend/test/api.test.js`: rotating refresh tokens validated in SQLite; revoked workspace memberships blocked immediately even with an unexpired access JWT. | **PASS** |
| **Sync Payload Integrity & Idempotency Conflict** | `FAUD-MED-04` / `D24` | Live Phase E suite: missing `X-Payload-Hash` -> `400 MISSING_PAYLOAD_HASH`; mismatched payload under reused `Idempotency-Key` -> `409 IDEMPOTENCY_PAYLOAD_MISMATCH`; duplicate identical replay -> cached ACK without double-crediting. | **PASS** |
| **Cold-Restart Offline Durability** | `FAUD-HIGH-01` | Live Scenario 5 (`live_backend_e2e_test.dart`) & `final_remediation_test.dart`: `LocalFileInventoryRepository` persists lossless JSON state atomically (`.tmp` + rename) in durable app documents storage and survives offline cold restart before syncing to SQLite. | **PASS** |
| **D20 Ledger Conservation & Immutability Triggers** | `FAUD-HIGH-03` / `D07` | Live Scenario 3 & `backend/test/api.test.js`: `TRANSFER_OUT + TRANSFER_IN + TRANSFER_VARIANCE == 0`; SQLite triggers reject `UPDATE`/`DELETE` on `audit_logs` and `POSTED` `stock_transactions`. | **PASS** |
| **Disposal Self-Approval Prevention (Maker-Checker)** | `FAUD-MED-01` | Live Scenario 8 (promoted `STAFF` -> `MANAGER` still blocked `403 SELF_APPROVAL_FORBIDDEN` on own pending disposal) + Phase 2 fix forwarding `approverUserId` on Flutter `DashboardView`. | **PASS** |
| **Quarantined Batch Enforcement (D05)** | `FAUD-MED-02` | `security_and_remediation.test.js` & `final_remediation_test.dart`: blocks `STOCK_IN`, `STOCK_OUT`, upward `ADJUSTMENT`, and transfer shipment on quarantined batches. | **PASS** |
| **Production Secrets, CORS & No Prod Demo Seeding** | `FAUD-HIGH-04` | Live Phase E `loadEnv()` check & `security_and_remediation.test.js`: `NODE_ENV=production` throws on default/weak `JWT_SECRET` (<32 chars) or `CORS_ORIGIN="*"`; demo seeding off by default in production; random onboarding secrets for invited users. | **PASS** |
| **Demo Account Exposure Gating** | `FAUD-LOW-03` | `web_admin/src/pages/LoginPage.tsx` hides demo hints in production builds unless `VITE_SHOW_DEMO_HINTS === 'true'`; Flutter `LoginView` has zero prefilled credentials. | **PASS** |
| **File Upload Magic-Byte & HMAC Signed URL** | `FAUD-LOW-02` | Live Scenario 8 & `security_and_remediation.test.js`: validates magic bytes; signed URL returns `200`, unsigned retrieval without auth returns `401`. | **PASS** |
| **Android Backup Hardening** | `FAUD-LOW-04` | `android/app/src/main/AndroidManifest.xml` explicitly sets `android:allowBackup="false"` and restricts cleartext via `network_security_config`. | **PASS** |

---

## 2. Regressions Introduced & Caught During Phase 2

- During Phase C (`GlassCard` shadow enhancement), wrapping `GlassCard` in an outer `Container(decoration: ...)` caused 1 test failure in `test/foundation_fixes_test.dart` (`AUD-MED-02`). Root cause was immediately identified and fixed by switching the outer shadow wrapper to `Padding` + `DecoratedBox`, restoring **67/67** green Flutter tests with zero changes to the regression test.
- Zero security shortcuts or test weakenings were introduced.
