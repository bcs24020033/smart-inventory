# Smart Inventory — Technical Research
## 06. Backend REST API Architecture (`/api/v1`)

- **Date:** `2026-12-12`
- **Selected Stack:** Node.js `v26.13.0` + **Fastify 5** + `@fastify/cors` + `@fastify/multipart` + built-in **`node:sqlite`** + built-in **`node:crypto`**

---

## 1. Layered Backend Structure (`backend/`)

```text
backend/
├── package.json
├── src/
│   ├── server.js                 # Fastify bootstrap & CLI entrypoint
│   ├── app.js                    # buildApp() factory (enables fastify.inject() tests)
│   ├── config/
│   │   ├── env.js                # Environment variables (PORT, JWT_SECRET, DB_PATH, UPLOAD_DIR)
│   │   └── policy.js             # Confirmed D01-D30 constants + labeled provisional Tier-2 policies
│   ├── db/
│   │   ├── connection.js         # node:sqlite DatabaseSync (WAL, FK=ON, busy timeout, tx helper)
│   │   ├── schema.js             # Versioned DDL migrations + constraints + partial unique indexes
│   │   └── seed.js               # Idempotent realistic demo dataset (4 role accounts, 2 workspaces)
│   ├── security/
│   │   ├── crypto.js             # OWASP scrypt password hashing, HMAC-SHA256 JWT, canonical SHA-256
│   │   └── rbac.js               # Server-authoritative RBAC-01..03, Custom Roles, Workspace guard
│   ├── domain/
│   │   └── quantityMath.js       # Exact 1,000,000-scale BigInt/integer arithmetic (D12-D17, D21)
│   └── routes/
│       ├── authRoutes.js         # /api/v1/auth (login, refresh, logout, me)
│       ├── workspaceRoutes.js    # /api/v1/workspaces (list, state, members, custom roles, audit, notifications)
│       ├── catalogRoutes.js      # /api/v1/catalog (units, categories, products, conversions, packaging, warehouses, locations, batches)
│       ├── inventoryRoutes.js    # /api/v1/inventory (balances, movements, disposals, reversals, reservations, transfers)
│       ├── syncRoutes.js         # /api/v1/sync (pull snapshot/delta, idempotent push mutation w/ D24/D26/D27)
│       ├── reportRoutes.js       # /api/v1/reports (dashboard KPIs, valuation/low-stock/expiry/movement reports)
│       └── uploadRoutes.js       # /api/v1/uploads (validated image multipart upload + authenticated download)
└── test/
    └── api.test.js               # Node native node:test + fastify.inject() full API, RBAC & security suite
```

---

## 2. API Design Standards

- **API Versioning:** All routes prefixed `/api/v1/...` plus `/health` liveness check.
- **Standard Error Envelope:**
  ```json
  { "code": "ERROR_CODE", "message": "Human readable explanation", "requestId": "req_..." }
  ```
- **HTTP Status Semantics (`D27` & OWASP API Top 10):**
  - `200`/`201`: Success (with embedded `syncAck` on sync mutations per `D26`).
  - `400`/`422`: Validation failure or `Idempotency-Key` reused with mismatched `X-Payload-Hash`.
  - `401`: Missing, invalid, or expired JWT (never silently accepted).
  - `403`: RBAC denial, revoked membership, or cross-workspace BOLA attempt (`API1`/`API5`).
  - `409`: Optimistic version conflict (`If-Match`), duplicate SKU/barcode/batch, or in-flight idempotency collision.
  - `410`: Workspace `DELETED` (`D08` / `D27`).
  - `423`: Workspace `ARCHIVED` write attempted (`D08` / `D27`).
- **File Upload Security:** Strictly allowlist `image/jpeg`, `image/png`, `image/webp`; verify magic bytes (`FF D8 FF`, `89 50 4E 47`, `52 49 46 46`); cap size at `5 MB`; generate UUID filenames (never trust client filename to prevent path traversal).

---

## 3. Shared Multi-Client Consistency

Both the **Flutter Android App** and the **React Web Admin** call the exact same `/api/v1` endpoints against the same central database. Any product created, stock moved, transfer shipped/received, disposal approved, reservation leased, or member updated on one platform is immediately visible on the other.
