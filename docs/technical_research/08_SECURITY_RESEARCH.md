# Smart Inventory — Technical Research
## 08. Security Research & Threat Model (OWASP MASVS v2 & API Top 10:2023)

- **Date:** `2026-12-12`
- **Standards Applied:** OWASP MASVS v2 (`MASVS-AUTH`, `MASVS-STORAGE`, `MASVS-NETWORK`), OWASP API Security Top 10: 2023 (`API1`–`API5`), OWASP Password Storage Cheat Sheet

---

## 1. Threat Matrix & Concrete Controls Implemented

| OWASP Control | Threat | Concrete Implementation in Smart Inventory |
| :--- | :--- | :--- |
| **Password Storage Cheat Sheet** | Offline brute-force of stolen password hashes | Node `node:crypto.scryptSync` (`N=16384..65536`, `r=8`, `p=1`, 64-byte key, unique 16-byte random salt per user, `crypto.timingSafeEqual`). Zero plaintext passwords stored or logged. |
| **API2:2023 Broken Authentication** | Fake local tokens, unsigned JWTs, brute-force logins | Real server-signed HMAC-SHA256 JWT access tokens (`15–60 min` TTL) + revocable DB-stored refresh tokens (`7 day` TTL) with token rotation; login rate limiter (`10` attempts / `15 min` per IP+email); strict `alg: HS256` & `exp` check. |
| **API1:2023 BOLA & `CM-01`** | User in Workspace A accesses/mutates Workspace B resource by ID | Every workspace endpoint extracts `X-Workspace-Id` (or route param), verifies **active** `workspace_membership(workspace_id, user_id, status='ACTIVE')` in DB, and filters/constrains EVERY SQL query and foreign key (`location_id`, `product_id`, `category_id`, `batch_id`) by `workspace_id`. |
| **API5:2023 BFLA & `RBAC-01..03`** | `STAFF` calls `OWNER` archive, `MANAGER` disposal approval, or `ADMIN` audit log endpoints | Centralized deny-by-default server RBAC middleware checking built-in roles (`OWNER`/`ADMIN`/`MANAGER`/`STAFF`) + custom role permissions on every route; never trusts client-supplied role fields. |
| **API3:2023 BOPLA** | Mass assignment (`role: 'OWNER'` injected in request) or password hash leakage | Fastify JSON Schema validation with `additionalProperties: false` on write payloads; explicit column projections excluding `password_hash` and `refresh_token_hash` from all API responses. |
| **MASVS-STORAGE-1/2** | Plaintext tokens or hardcoded credentials in Flutter app | Access/refresh tokens stored in `FlutterSecureStorage` (Android Keystore); pre-filled credentials & QA role simulator removed from production builds (`kDebugMode` + opt-in flag only, default `false`); error logging without swallowing keystore exceptions silently. |
| **Secure File Uploads** | Arbitrary file/script upload, path traversal, DoS | Multipart cap `5 MB`, strict MIME allowlist (`image/jpeg`, `image/png`, `image/webp`), magic-byte header verification, UUID filenames outside web root, authenticated workspace-scoped retrieval. |
| **Audit Immutability (`D02`/`D08`)** | Tampering or loss of audit trails after archive/delete | Append-only `audit_log` table with SQLite `BEFORE UPDATE`/`BEFORE DELETE` immutability triggers, actor role/email snapshots, and non-cascading `workspace_id` retained independently of Workspace operational state. |

---

## 2. Mandatory Security Test Cases (Phase 9 Verification)

1. Unauthenticated request to any protected route → `401`.
2. Expired or tampered JWT signature → `401`.
3. Invalid password login → `401` (never mints session).
4. Cross-workspace resource read/write (`Workspace A` member accessing `Workspace B` product/location/balance) → `403`.
5. Privilege escalation (`STAFF` calling `POST /disposals/:id/approve`, `PATCH /workspaces/:id/state`, `GET /audit-logs`, `POST /members`) → `403`.
6. Revoked member calling any workspace endpoint with still-valid JWT → `403` (verified live against DB membership status!).
7. Archived workspace write attempt → `423`; Deleted workspace access → `410`.
8. Invalid file upload (`.exe`/`.html` disguised as `.png`) → `400`/`415`.
