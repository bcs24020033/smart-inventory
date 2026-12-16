# Smart Inventory — Streamlit Migration Test & Verification Report

All tests below were executed locally on `feature/streamlit-web-admin-migration` with actual command outputs verified.

---

## 1. Summary of Executed Verification Suites

| Suite | Command | Result | Duration |
|---|---|---|---|
| **Python Bytecode Compile Check** | `python -m compileall -q streamlit_admin` | **PASS (0 errors)** | < 1s |
| **Streamlit Unit, Security, Domain & UI Suite** | `python -m pytest streamlit_admin/tests -v` | **20 / 20 PASS** | 5.17s |
| **Live Supabase PG 17.12 Read-Only Integration** | Read-only verification across 18 service calls against `aws-0-eu-central-1.pooler.supabase.com:5432` | **18 / 18 PASS (0 writes)** | 36.93s (MY <-> Frankfurt) |
| **Node.js Backend Regression Suite** | `backend/: npm.cmd test` | **35 / 35 PASS** | 5.65s |
| **Flutter Static Analysis** | `dart analyze lib/ test/` | **PASS (0 errors, 0 warnings)** | ~8s |
| **Flutter Unit & Widget Regression Suite** | `flutter test` | **116 / 116 PASS** (1 optional live E2E skipped without `LIVE_E2E_URL`) | ~11s |

**Combined Automated Pass Count:** `20 (Streamlit) + 35 (Backend) + 116 (Flutter) = 171 automated tests PASS, 0 FAILED` (plus `18/18` live Supabase read-only checks).

---

## 2. Streamlit Automated Test Coverage Breakdown (`20/20 PASS`)

### `test_security_and_auth.py` (8 tests)
1. `test_node_python_scrypt_cross_compatibility` — Bidirectional hash & verify between `backend/src/security/crypto.js` and `streamlit_admin/utils/crypto.py`.
2. `test_owner_admin_manager_can_login` — `OWNER`, `ADMIN`, and `MANAGER` authenticate into isolated `AdminSession` instances.
3. `test_staff_guest_disabled_and_invalid_credentials_rejected` — `STAFF` (`403 ADMIN_ROLE_REQUIRED`), `GUEST` (`403 GUEST_ADMIN_FORBIDDEN`), disabled account (`403 ACCOUNT_DISABLED`), invalid password (`401`).
4. `test_login_rate_limiting` — Sliding-window throttling triggers `429 RATE_LIMITED` after consecutive failures.
5. `test_per_session_isolation_and_logout_and_idle_timeout` — Two concurrent session dicts remain strictly isolated; logging out A does not affect B; idle timeout expires B cleanly.
6. `test_password_change_updates_hash_and_revokes_old_password` — Password update invalidates old password immediately.
7. `test_csv_formula_injection_sanitization` — Neutralizes `=`, `+`, `-`, `@`, `\t` formula payloads.
8. `test_sql_placeholder_translation_skips_literals` — `?` -> `%s` skips quoted string literals.

### `test_inventory_and_catalog.py` (6 tests)
9. `test_catalog_crud_optimistic_lock_and_policy_gap_inv_01` — Warehouses, GPS locations, categories, products, `VERSION_CONFLICT`, and `BATCH_POLICY_LOCKED`.
10. `test_packaging_conversion_and_physical_unit_conversion` — Versioned packaging configs (`BOX -> EA`) and physical conversions (`1.5 KG -> 1500 G`).
11. `test_d05_quarantine_blocks_in_out_upward_adj_reserve_and_transfer` — Quarantined batch blocks `STOCK_IN`, `STOCK_OUT`, upward `ADJUSTMENT`, reservations, and transfers while permitting downward `ADJUSTMENT`.
12. `test_rbac_02_disposal_self_approval_blocked_and_peer_approval_succeeds` — Self-approval rejected (`SELF_APPROVAL_PROHIBITED`); independent admin approves and deducts balance.
13. `test_reversals_and_open_rev_04_chained_reversal_block` — Reversal posts inverse delta; chained reversal blocked (`CHAINED_REVERSAL_FORBIDDEN`); over-reversal blocked (`REVERSAL_EXCEEDS_ORIGINAL`).
14. `test_reservations_and_multi_event_transfer_with_d20_variance` — Soft reservation lease, availability check, release, partial/variance transfer, and `D20` compensating `TRANSFER_VARIANCE` ledger entry.

### `test_admin_and_reports.py` (4 tests)
15. `test_rbac_01_owner_only_workspace_status_and_custom_roles` — `ADMIN`/`MANAGER` denied workspace status & custom role creation; `OWNER` archives workspace (blocking writes with `WORKSPACE_NOT_ACTIVE`) and restores it.
16. `test_open_ws_08_sole_owner_protection_and_owner_escalation_guard` — Sole active `OWNER` protected against demotion/revocation; `ADMIN` blocked from assigning `OWNER`.
17. `test_manager_denied_audit_logs_and_admin_overview_and_cross_workspace_blocked` — `MANAGER` denied `audit:read` & audit CSV export; cross-workspace query denied (`WORKSPACE_ACCESS_DENIED`).
18. `test_dashboard_expiration_notifications_and_safe_csv_exports` — Dashboard KPIs, `EXPIRED` FEFO bucket, low-stock notification generation + per-user read receipt, and all 4 CSV export datasets.

### `test_ui_smoke.py` (2 end-to-end `streamlit.testing.v1.AppTest` tests)
19. `test_ui_login_rejects_guest_and_staff_then_navigates_all_admin_pages` — Exercises login form rejection for `GUEST` and `STAFF`, logs in `OWNER`, traverses all **11** admin pages with **0 exceptions** and **0 deprecation warnings**, and verifies Sign Out clears `SESSION_KEY` and returns to the login screen.
20. `test_ui_manager_does_not_see_audit_logs_nav` — Verifies `MANAGER` sees 10 pages and does not see `Audit Logs`.
