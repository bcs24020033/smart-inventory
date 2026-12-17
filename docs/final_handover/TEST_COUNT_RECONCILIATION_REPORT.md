# Smart Inventory — Automated Test Count Reconciliation Report (`212` vs `228`)

**Reconciliation Date:** `2026-12-17`  
**Verified Git Branch / HEAD:** `feature/streamlit-web-admin-migration` @ `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`  
**Status:** **RESOLVED (Definitive Source-Verified Reconciliation)**

---

## 1. Root Cause of the `212` vs `228` Discrepancy

A naive sum of the five lines reported in prior summaries produces **`228`**:

`42 (Node.js Backend) + 16 (PostgreSQL 17 RLS) + 33 (Streamlit Admin) + 116 (Flutter) + 21 (Legacy React Web Admin) = 228`

Direct inspection of every test file, test runner declaration, and test execution log confirms that **`228` is invalid** because it commits both **double-counting** and **unit mixing**:

1. **Unit Mixing:** The `42`, `33`, `116`, and `21` figures are **automated runner test cases** (`node:test`, `pytest`, `flutter test`, `vitest`). The `16` figure is **NOT** `16` separate test cases—it is a **16-row security requirement scenario checklist** (documented in `docs/final_security/SEC_ST_003_COMPLETE_REMEDIATION_REPORT.md`, Section 7).
2. **Double-Counting Overlap:** All `16` PostgreSQL 17 RLS security scenarios are executed **inside** existing test cases that are already counted in the Node.js Backend (`42`) and Streamlit Admin (`33`) suites:
   - `backend/test/rls_runtime_security.test.js`: **`4` `node:test` cases** (already inside the `42` Backend cases)
   - `backend/test/rls_complete_remediation.test.js`: **`3` `node:test` cases** (already inside the `42` Backend cases)
   - `streamlit_admin/tests/test_rls_runtime_security.py`: **`4` `pytest` cases** (Scenario #9; already inside the `33` Streamlit cases)

Therefore, **`212` passed (`0` failed, `1` skipped; `213` declared)** is the exact, non-overlapping total across all repository test suites (active + superseded legacy), and **`191` passed (`0` failed, `1` skipped; `192` declared)** is the exact total for the **active submission stack** (Flutter + Node.js Backend + Streamlit Web Admin).

---

## 2. Canonical Non-Overlapping Test Count Table

### 2.1 Runner-Level Automated Test Cases (Additive, Zero Overlap)

| # | Component | Runner | Test Files | Declared Cases | Passed | Failed | Skipped | Stack Status | Execution Environment |
|---|---|---|---:|---:|---:|---:|---:|---|---|
| 1 | **Flutter Mobile App** (`test/*_test.dart`) | `flutter test --no-pub --no-version-check` | 22 | 117 | **116** | 0 | **1** | Active | Local Dart/Flutter VM + in-memory/temp SQLite Drift |
| 2 | **Node.js Dual Backend** (`backend/test/*.test.js`) | `npm.cmd test` (`node --test`) | 10 | 42 | **42** | 0 | 0 | Active | Local Node.js + temp SQLite + isolated embedded PG17 (`@electric-sql/pglite`) |
| 3 | **Streamlit Web Admin** (`streamlit_admin/tests/test_*.py`) | `python -m pytest streamlit_admin/tests -v` | 6 | 33 | **33** | 0 | 0 | Active | Local Python 3.11 + temp SQLite + mock/PG contract harness |
| — | **Subtotal — Active Stack** | — | **38** | **192** | **191** | **0** | **1** | **Active Submission Stack** | Local / Isolated |
| 4 | **Legacy React Web Admin** (`web_admin/src/__tests__/*.test.tsx`) | `npm.cmd test` (`vitest run`) | 5 | 21 | **21** | 0 | 0 | Superseded Legacy | Local Node.js + jsdom |
| — | **Grand Total — All Repo Test Suites** | — | **43** | **213** | **212** | **0** | **1** | **All Automated Suites** | Local / Isolated |

### 2.2 Non-Additive Verification Overlays & Static Checks (Do NOT Add to Test Case Total)

| Verification Layer | Counting Unit | Result | Relationship to Table 2.1 |
|---|---|---|---|
| **Isolated PG17 RLS Security Regression** | `16` mandatory security scenarios (run via `7` Backend `node:test` cases + `4` Streamlit `pytest` cases) | **16 / 16 scenarios PASS** (`7/7` standalone PG17 `node:test` cases PASS in `19.03s`) | **Subset of Rows 2 & 3** (already counted in `42` Backend & `33` Streamlit cases) |
| **Backend PG17 Schema/Migration/E2E Tests** | `6` `node:test` cases (`postgres_supabase_db.test.js`) | **6 / 6 PASS** | **Subset of Row 2** (already counted in `42` Backend cases) |
| **Flutter Static Analysis** | `flutter analyze --no-pub` | **0 errors, 0 warnings** (`42` info notices) | Static analysis (not a unit test count) |
| **Streamlit Bytecode Compilation** | `python -m compileall -q streamlit_admin` | **0 syntax/compile errors** | Static check |
| **Legacy `web_admin` TypeScript Check** | `npx.cmd tsc --noEmit` | **0 TypeScript errors** | Static check |

---

## 3. Per-File Test Case Inventory (Source-Verified)

### 3.1 Node.js Backend (`backend/test/` — `10` files, `42` `node:test` cases)

| File | Cases | Execution Engine |
|---|---:|---|
| `api.test.js` | 4 | Local SQLite |
| `architecture_a.test.js` | 7 | Local SQLite |
| `auth_register_guest.test.js` | 2 | Local SQLite |
| `continuation.test.js` | 3 | Local SQLite |
| `domain_edge_cases.test.js` | 3 | Local SQLite |
| `postgres_supabase_db.test.js` | 6 | Isolated PG17 (`pglite`) + config unit check |
| `rls_complete_remediation.test.js` | 3 | Isolated PG17 (`pglite`) — *covers SEC-ST-003 scenarios* |
| `rls_runtime_security.test.js` | 4 | Isolated PG17 (`pglite`) — *covers SEC-ST-003 scenarios* |
| `security_and_remediation.test.js` | 5 | Local SQLite |
| `targeted_remediation.test.js` | 5 | Local SQLite |
| **Total** | **42** | **42 passed, 0 failed, 0 skipped** |

### 3.2 Streamlit Web Admin (`streamlit_admin/tests/` — `6` files, `33` `pytest` cases)

| File | Cases | Focus |
|---|---:|---|
| `test_admin_and_reports.py` | 4 | RBAC-01, OPEN-WS-08, manager restrictions, dashboard/CSV |
| `test_inventory_and_catalog.py` | 6 | Catalog CRUD, optimistic lock, UOM, D05 quarantine, RBAC-02 disposal, reversals, D20 transfers |
| `test_rls_runtime_security.py` | 4 | `DB_USE_APP_ROLE`, `force_app_role=False` bootstrap (`RLS-DEF-001`), pool eviction |
| `test_security_and_auth.py` | 8 | Scrypt cross-compat, admin login gate, rate limit, per-session isolation, password change, CSV sanitization |
| `test_security_remediation.py` | 9 | SEC-ST-001, SEC-ST-002, SEC-ST-004, SEC-ST-005, SEC-ST-006 |
| `test_ui_smoke.py` | 2 | Streamlit AppTest login rejection & page navigation |
| **Total** | **33** | **33 passed, 0 failed, 0 skipped** |

### 3.3 Flutter Mobile Application (`test/` — `22` files, `117` declared / `116` passed / `1` skipped)

| File | Declared Cases | Passed | Skipped | Notes |
|---|---:|---:|---:|---|
| `app_flows_and_theme_test.dart` | 2 | 2 | 0 | Light & Dark full user journeys |
| `auth_register_guest_test.dart` | 3 | 3 | 0 | Registration & Guest Demo |
| `cloud_offline_sync_database_test.dart` | 6 | 6 | 0 | Cloud/offline sync persistence |
| `continuation_enhancements_test.dart` | 4 | 4 | 0 | Filtering, CSV, password change |
| `drift_database_gate4_test.dart` | 6 | 6 | 0 | Drift v2 tables, migration, corrupt-file quarantine |
| `expiration_tracker_ux_test.dart` | 2 | 2 | 0 | FEFO urgency badges |
| `final_remediation_test.dart` | 7 | 7 | 0 | Remediation regression |
| `foundation_fixes_test.dart` | 2 | 2 | 0 | Foundation fixes |
| `glass_components_test.dart` | 3 | 3 | 0 | Liquid Glass UI components |
| `live_backend_e2e_test.dart` | 1 | 0 | **1** | **Env-gated skip:** requires `LIVE_E2E_URL` pointing to a running HTTP backend |
| `mad_essential_features_test.dart` | 4 | 4 | 0 | GPS locator, camera/gallery, notifications |
| `mobile_dual_login_admin_test.dart` | 5 | 5 | 0 | User `:4000` vs Admin `:4001` & Mobile Admin Console |
| `phase2_ui_and_warehouse_test.dart` | 4 | 4 | 0 | `360x640` phone & `1024x768` tablet layouts |
| `quantity_and_lifecycle_test.dart` | 13 | 13 | 0 | Fixed-point `SCALE=1,000,000` math & lifecycle |
| `rbac_and_sync_test.dart` | 9 | 9 | 0 | RBAC policy & FIFO sync scheduler |
| `remediation_and_integration_test.dart` | 9 | 9 | 0 | Integration remediation |
| `remediation_auth_ui_parity_test.dart` | 13 | 13 | 0 | Auth & Guest UI parity |
| `remediation_offline_sync_test.dart` | 6 | 6 | 0 | Offline sync queue & conflict recovery |
| `repository_and_operations_test.dart` | 8 | 8 | 0 | Repository & stock operations |
| `sync_and_api_test.dart` | 5 | 5 | 0 | REST client URI & error handling |
| `theme_viewmodel_test.dart` | 3 | 3 | 0 | Light/Dark theme persistence |
| `widget_test.dart` | 2 | 2 | 0 | Smoke widget checks |
| **Total** | **117** | **116** | **1** | **116 passed, 0 failed, 1 skipped** |

### 3.4 Legacy React Web Admin (`web_admin/src/__tests__/` — `5` files, `21` `vitest` cases)
- `app.test.tsx` (`5`), `auth_and_guest.test.tsx` (`3`), `continuation.test.tsx` (`3`), `targeted_remediation.test.tsx` (`6`), `workflows.test.tsx` (`4`) = **`21` passed, `0` failed, `0` skipped** (superseded by `streamlit_admin/`).

---

## 4. Explanation of Skipped, Excluded, and Unexecuted Tests

1. **Skipped (`1`):** `test/live_backend_e2e_test.dart` skips cleanly when `LIVE_E2E_URL` is unset (`Skip: Set LIVE_E2E_URL (e.g. http://127.0.0.1:4199/api/v1) to run live cross-platform E2E.`).
2. **Not Executed in Current Verification Pass:**
   - Production Supabase live database tests (prohibited without explicit owner approval).
   - Live public HTTPS deployment smoke tests (no public services deployed).
   - Live Android Emulator / physical device hardware tests (no ADB device connected during this pass; physical device testing previously cancelled by owner).
   - Python CVE scan (`pip-audit` not installed locally).
3. **Superseded Legacy Suite (`21` cases):** `web_admin/` is retained in the repository as historical legacy code and passes `21/21` Vitest tests, but is excluded from the **Active Submission Stack** subtotal (`191` passed, `1` skipped) to keep active vs. legacy metrics transparent.
