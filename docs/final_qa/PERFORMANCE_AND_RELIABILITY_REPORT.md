# Smart Inventory — Performance, Stress & Reliability Report

**Audit Date:** 2026-12-16  
**Benchmark Environments:**
1. Isolated **PostgreSQL 17 (`PGlite`)** Dual-Backend Harness (`qa_comprehensive_suite.mjs`, TCP `:4100` & `:4101`, migrations 001–003)
2. Isolated **SQLite** Dual-Backend Live Emulator Harness (`:4000` & `:4001` -> `emulator-5554`)
3. **Actual Supabase Cloud** Frankfurt EU Central Session Pooler (Read-Only latency probe)
4. **Drift SQLite** Local Storage Corruption & Recovery Suite (`test/drift_database_gate4_test.dart`)

---

## 1. Measured Performance & Stress Results

| Benchmark ID | Workload Description | Sample Size | Total Time | Per-Op / Max Latency | Integrity Verification | Result |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| `QA-PERF-01A` | Bulk SKU Creation (`POST /api/v1/products` on PG 17) | 120 SKUs | `357.8 ms` | `~2.98 ms/SKU` | 120/120 HTTP `201`, 0 dropped rows | **PASS** |
| `QA-PERF-01B` | Concurrent Dual-Backend Reads (`:4100` + `:4101` in parallel via `Promise.all`) | 40 concurrent requests | `236.6 ms` | `maxReq = 233.48 ms` | 40/40 HTTP `200`, 0 pool timeouts / deadlocks | **PASS** |
| `QA-PERF-02` | Sync Mutation Burst + Exact Duplicate Replay Idempotency (`POST /sync/push`) | 25 mutations + 25 replays (50 calls) | `169.2 ms` | `~3.38 ms/req` | Exact scaled balance `67,000,000` (zero double-counting) | **PASS** |
| `EMU-LAT-01` | Live Emulator Admin Login (`POST /auth/login` + Argon2/scrypt verify) | 2 logins (`403` + `200`) | — | `43.2 ms – 45.7 ms` | Clean JWT issuance & RBAC check | **PASS** |
| `EMU-LAT-02` | Live Emulator Admin Console Parallel Hydration (11 endpoints on `:4001`) | 11 GET endpoints | — | `0.6 ms – 1.8 ms` each | 11/11 HTTP `200 OK` | **PASS** |
| `EMU-LAT-03` | Live Emulator Cold Restart Auth Re-Validation (`GET /auth/me` on `:4000`) | 1 cold restart | — | `0.6 ms` | Instant dashboard hydration | **PASS** |
| `CLOUD-LAT-01` | Actual Supabase Cloud Frankfurt Session Pooler Cold Connect + Read-Only Catalog Query | 1 connection (`PG_POOL_MAX=5`) | `2932 ms` (cross-region EU Central RTT + TLS handshake) | — | 26 tables, 21 RLS policies read cleanly | **PASS (Read-Only)** |

---

## 2. Reliability & Fault-Recovery Verification

| Recovery Scenario | Verification Method | Result |
| :--- | :--- | :---: |
| **Corrupted Local SQLite Database File** | `test/drift_database_gate4_test.dart` Test #5 writes corrupt bytes to SQLite file -> `DatabaseService` catches `SqliteException(26)`, quarantines corrupt file, and rebuilds clean Drift schema automatically | **PASS** |
| **Cold Restart After Process Kill (`am force-stop`)** | Executed `adb shell am force-stop` on `emulator-5554` -> `am start` restored authenticated STAFF session & Drift workspace seamlessly | **PASS** |
| **Offline Queue Durability Across Restart** | `test/live_backend_e2e_test.dart` queues offline `STOCK_IN`, simulates cold restart, reconnects, receives sync ACK, and verifies Admin Backend visibility | **PASS** |
| **Expired Access Token Without Refresh Token** | `test/remediation_auth_ui_parity_test.dart` confirms safe session clear with zero infinite refresh loops | **PASS** |
| **Offline Network Unavailable on Cold Start** | `test/remediation_auth_ui_parity_test.dart` confirms persisted session remains usable offline without wiping local disk tokens | **PASS** |
| **Concurrent Native Hardware MethodChannel Invocations** | `QA-DEF-003` added `BUSY` guards in `MainActivity.kt` so overlapping location/camera/gallery calls cannot orphan pending callbacks | **PASS** |

---

## 3. Performance & Reliability Limitations

- **High-Concurrency Cloud Load Testing:** Stress tests (`QA-PERF-01`/`02`) ran exclusively against isolated local PG 17 (`PGlite`) to prevent polluting or saturating the shared free-tier Supabase Cloud instance (`PG_POOL_MAX=5`). Production cloud soak testing under 100+ real mobile clients was **NOT EXECUTED**.
- **Battery / Thermal Profiling:** Not measurable without a physical Android device (**NOT TESTED**).
