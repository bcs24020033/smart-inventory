# Smart Inventory — REST API Specification (v1)

**Base URL (Local Dev):** `http://localhost:4000/api/v1` (Android Emulator: `http://10.0.2.2:4000/api/v1`)  
**Implementation:** `backend/src/app.js` + `backend/src/routes/*.js` (Fastify 5 + Node.js built-in `node:sqlite`)  
**Total Verified Endpoints:** 50 REST routes across 8 domains

---

## 1. Authentication, Tenant Isolation & Standard Headers (D24 / D26)

| Header | Required On | Format / Purpose |
|---|---|---|
| `Authorization` | All authenticated routes | `Bearer <HMAC-SHA256 JWT>` |
| `X-Workspace-Id` | All workspace-scoped routes | Workspace ID (e.g. `ws_apex`, `ws_legacy`). Server strictly validates active membership (D08 / RBAC-01). |
| `Idempotency-Key` | `POST /api/v1/sync/mutations` | Globally unique client mutation UUID (D24). Replays with same key + same `X-Payload-Hash` return cached ACK without double-applying. |
| `X-Payload-Hash` | `POST /api/v1/sync/mutations` | Lowercase hex SHA-256 of canonical sorted JSON payload. Reusing an `Idempotency-Key` with a different hash fails with `409 IDEMPOTENCY_CONFLICT` (D27). |
| `If-Match` | Optional optimistic concurrency | Expected entity version / ETag (D24). No `X-Fencing-Token` is used in v1. |
| `Content-Type` | JSON requests / multipart uploads | `application/json` or `multipart/form-data` |

**Security Headers Returned on All Responses:**
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY`
- `Referrer-Policy: strict-origin-when-cross-origin`

**Scaled Integer Quantity Convention (D19–D21):**
- All stock quantities are transmitted and stored as exact integers scaled by `1,000,000` (`10^6`).
- Example: `5.000000` units = `5000000`; `2.5` kg = `2500000`. Floating-point rounding errors are structurally impossible.

---

## 2. HTTP Status & Error Taxonomy (D27)

All error responses return JSON:
```json
{ "error": "ERROR_CODE", "message": "Human-readable explanation" }
```

| HTTP Status | Meaning | Sync Client Disposition |
|---|---|---|
| `200` / `201` | Success / Created / Idempotent Replay ACK | Mark operation `ACKNOWLEDGED` with embedded ACK (D26) |
| `400` | Malformed request / missing required fields | Mark `FAILED` (terminal validation error) |
| `401` | Expired/invalid JWT or invalid credentials | Attempt refresh via `/auth/refresh`; retry once, else prompt re-login |
| `403` | Insufficient RBAC permission, revoked membership, or cross-workspace access | Mark `FAILED` (`FORBIDDEN`) |
| `404` | Entity not found in scoped workspace | Mark `FAILED` (`NOT_FOUND`) |
| `409` | Optimistic version conflict, duplicate SKU/key, `IDEMPOTENCY_CONFLICT`, or insufficient available stock (D06) | Mark `CONFLICT` for operator resolution |
| `422` | Business rule violation (D05 quarantine, D04/D21 fractional policy, batch-tracking policy, UoM mismatch) | Mark `FAILED` (`DOMAIN_RULE_VIOLATION`) |
| `423` | Workspace is `ARCHIVED` — read-only lock enforced (D08) | Pause workspace queue; show read-only notice |
| `429` / `503` / `5xx` | Rate limit or transient server error | Keep `PENDING` with exponential backoff (`Retry-After` respected) |

---

## 3. Complete Endpoint Reference

### 3.1 System Health (1 route)
| Method | Path | Auth | Description |
|---|---|---|---|
| `GET` | `/api/v1/health` | Public | Returns service status, UTC timestamp, confirmed policy constants (`D01..D30`), and provisional Tier-2 governance flag. |

### 3.2 Authentication (4 routes — `authRoutes.js`)
| Method | Path | Auth | Description |
|---|---|---|---|
| `POST` | `/api/v1/auth/login` | Public | Authenticates `{ email, password }` using per-user salted `crypto.scrypt` (`timingSafeEqual`). Returns `{ accessToken, refreshToken, user, workspaces }`. |
| `POST` | `/api/v1/auth/refresh` | Public | Rotates `{ refreshToken }` (revokes old token hash in `refresh_tokens`, issues fresh access + refresh pair). |
| `POST` | `/api/v1/auth/logout` | Optional | Revokes `{ refreshToken }` in SQLite. |
| `GET` | `/api/v1/auth/me` | Bearer | Returns authenticated user profile and active/archived workspace memberships. |

### 3.3 Workspaces, RBAC, Audit & Notifications (11 routes — `workspaceRoutes.js`)
| Method | Path | Permission | Description |
|---|---|---|---|
| `GET` | `/api/v1/workspaces` | Bearer | Lists workspaces the current user belongs to (with role & status). |
| `POST` | `/api/v1/workspaces` | Bearer | Creates a new workspace and assigns creator as `OWNER`. |
| `PATCH` | `/api/v1/workspaces/:workspaceId/status` | `workspace:manage` | Archives or reactivates a workspace (D08). Archived workspaces reject all writes with `423`. |
| `GET` | `/api/v1/workspaces/:workspaceId/members` | `members:read` | Lists workspace memberships, base role, custom role, and status. |
| `POST` | `/api/v1/workspaces/:workspaceId/members` | `members:manage` | Invites/adds a user (creating user account if new) with base role + optional custom role (OPEN-WS-03). |
| `PATCH` | `/api/v1/workspaces/:workspaceId/members/:memberId` | `members:manage` | Updates role or revokes/reactivates membership (protects last active `OWNER`). |
| `GET` | `/api/v1/workspaces/:workspaceId/custom-roles` | `members:read` | Lists workspace-scoped custom roles. |
| `POST` | `/api/v1/workspaces/:workspaceId/custom-roles` | `members:manage` | Creates a custom role with explicit permission codes. |
| `GET` | `/api/v1/audit-logs` | `audit:read` | Lists immutable audit trail entries (`limit` query param). |
| `GET` | `/api/v1/notifications` | Member | Lists workspace alerts with per-user read status (`notification_reads`). |
| `POST` | `/api/v1/notifications/:notificationId/read` | Member | Marks a notification as read for the authenticated user only. |

### 3.4 Catalog, Units, Packaging, Warehouses & Batches (15 routes — `catalogRoutes.js`)
| Method | Path | Permission | Description |
|---|---|---|---|
| `GET` | `/api/v1/units` | Member | Lists global Units of Measure and rational conversion factors (D19). |
| `POST` | `/api/v1/unit-conversions` | `catalog:write` | Adds a rational `numerator/denominator` conversion within same `UnitDimension`. |
| `GET` | `/api/v1/warehouses` | Member | Lists warehouses and nested `storage_locations` (including GPS `latitude`, `longitude`). |
| `POST` | `/api/v1/warehouses` | `catalog:write` | Creates a warehouse in the active workspace. |
| `POST` | `/api/v1/locations` | `catalog:write` | Creates a storage location/bin (optional GPS coordinates). |
| `GET` | `/api/v1/categories` | Member | Lists product categories. |
| `POST` | `/api/v1/categories` | `catalog:write` | Creates a category. |
| `PATCH` | `/api/v1/categories/:categoryId` | `catalog:write` | Updates category name/status. |
| `GET` | `/api/v1/products` | Member | Lists products with nested `packagingConfigs` (OPEN-UOM-06). |
| `POST` | `/api/v1/products` | `catalog:write` | Creates a product (`batchTrackingEnabled`, `allowFractional`, `maxDecimalPlaces`, `baseUnitId`, `imageUrl`). |
| `PATCH` | `/api/v1/products/:productId` | `catalog:write` | Updates product metadata (locks `batchTrackingEnabled` if stock history exists — D04). |
| `POST` | `/api/v1/products/:productId/packaging` | `catalog:write` | Adds a product-scoped `ProductPackagingConfiguration` (`unitId`, `unitsPerBaseNumerator`, `unitsPerBaseDenominator`). |
| `GET` | `/api/v1/batches` | Member | Lists `physical_batches` with expiry date and quarantine status. |
| `POST` | `/api/v1/batches` | `catalog:write` | Creates a physical batch (enforces product has `batch_tracking_enabled = 1`). |
| `PATCH` | `/api/v1/batches/:batchId/quarantine` | `inventory:move` | Toggles batch quarantine flag (D05: blocks `STOCK_OUT`, allows `DISPOSAL`). |

### 3.5 Inventory Movements, Reservations, Disposals, Reversals & Transfers (13 routes — `inventoryRoutes.js`)
| Method | Path | Permission | Description |
|---|---|---|---|
| `GET` | `/api/v1/inventory/balances` | Member | Lists unified `inventory_balances` (OPEN-INV-05/06) with `available_quantity_scaled = on_hand - reserved`. Auto-sweeps expired reservations (D06). |
| `GET` | `/api/v1/inventory/transactions` | Member | Lists immutable `stock_transactions` ledger with cumulative `reversed_quantity_scaled`. |
| `POST` | `/api/v1/inventory/movements` | `inventory:move` | Posts `STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, or `DISPOSAL`. Staff `DISPOSAL` creates `PENDING_APPROVAL` (RBAC-02) without deducting stock until approved. |
| `POST` | `/api/v1/inventory/disposals/:transactionId/decision` | `disposal:approve` | Owner/Admin/Manager approves (`POSTED` + stock deduction) or rejects (`REJECTED`) a pending disposal. |
| `POST` | `/api/v1/inventory/reversals` | `reversal:post` | Posts a D07 compensating `REVERSAL` transaction (`originalTransactionId`, `reversalQuantityScaled`, `reason`). Enforces cumulative `SUM <= original` and blocks chained reversals. |
| `GET` | `/api/v1/inventory/reservations` | Member | Lists active/released/expired reservations (D06). |
| `POST` | `/api/v1/inventory/reservations` | `inventory:reserve` | Reserves unreserved available stock (`quantityScaled`, `expiresAt`, `reference`). |
| `POST` | `/api/v1/inventory/reservations/:reservationId/release` | `inventory:reserve` | Releases an active reservation and restores `available_quantity_scaled`. |
| `GET` | `/api/v1/transfers` | Member | Lists multi-stage transfers (`DRAFT -> IN_TRANSIT -> COMPLETED/VARIANCE_REVIEW`). |
| `POST` | `/api/v1/transfers` | `transfer:manage` | Creates a transfer header + line items (D12). |
| `POST` | `/api/v1/transfers/:transferId/ship` | `transfer:manage` | Ships transfer, creating `TRANSFER_OUT` ledger entries and `transfer_shipments` record. |
| `POST` | `/api/v1/transfers/:transferId/receive` | `transfer:manage` | Receives transfer (`transfer_receipts`), creating `TRANSFER_IN` entries and flagging variance if received != shipped. |
| `POST` | `/api/v1/transfers/:transferId/approve-variance` | `disposal:approve` | Approves transfer variance with compensating `TRANSFER_VARIANCE` ledger entry (D13). |

### 3.6 Offline-First Synchronization Engine (2 routes — `syncRoutes.js`)
| Method | Path | Headers / Auth | Description |
|---|---|---|---|
| `GET` | `/api/v1/sync/pull` | Bearer + `X-Workspace-Id` | Returns authoritative workspace snapshot (`workspace`, `warehouses`, `locations`, `units`, `unitConversions`, `categories`, `products`, `packagingConfigs`, `batches`, `balances`, `reservations`, `transactions`, `transfers`, `members`, `customRoles`, `auditLogs`, `notifications`, `serverTime`). |
| `POST` | `/api/v1/sync/mutations` | Bearer + `X-Workspace-Id` + `Idempotency-Key` + `X-Payload-Hash` | Processes queued offline mutation (`STOCK_MOVEMENT`, `DISPOSAL_DECISION`, `REVERSAL`, `CREATE_PRODUCT`, `UPDATE_PRODUCT`, `CREATE_CATEGORY`, `CREATE_WAREHOUSE`, `CREATE_LOCATION`, `CREATE_BATCH`, `QUARANTINE_BATCH`, `CREATE_RESERVATION`, `RELEASE_RESERVATION`, `TRANSFER_*`). Returns embedded ACK (D26) and stores idempotency record in `sync_idempotency_keys`. |

### 3.7 Reports & File Uploads (3 routes — `reportRoutes.js`, `uploadRoutes.js`)
| Method | Path | Permission | Description |
|---|---|---|---|
| `GET` | `/api/v1/reports/dashboard` | `reports:read` | Returns workspace KPIs (products, warehouses, on-hand/reserved totals, low stock, expiring/quarantined batches, pending disposals, active transfers, movement breakdown, category stock distribution). |
| `POST` | `/api/v1/uploads/images` | `catalog:write` | Accepts multipart image (`<= 5 MB`, PNG/JPEG/WebP verified by magic bytes), stores safely with UUID filename, returns `{ fileId, url }`. |
| `GET` | `/api/v1/uploads/:fileId` | Public | Serves uploaded product image with strict filename sanitization and `Content-Type`. |
