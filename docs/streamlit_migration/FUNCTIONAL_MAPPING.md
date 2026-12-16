# Smart Inventory — Functional Mapping (React + Fastify Admin -> Python Streamlit)

Every operational feature previously served by `web_admin/` + `backend/src/adminServer.js` (`:4001`) has been mapped 1:1 to `streamlit_admin/`.

---

## 1. Authentication, Session & Governance Mapping

| Legacy React / Fastify Admin Endpoint | Streamlit Module / Page | Behavior & Security Parity |
|---|---|---|
| `POST /auth/login` (Admin realm) | `auth_service.py#authenticate_admin` / `app.py` | Verifies `scrypt` password hash (or optional per-session GoTrue SDK bridge); rejects `GUEST`, disabled users, and `STAFF`-only accounts; sliding-window rate limiting |
| `POST /auth/logout` | `auth_service.py#logout` / `auth/session.py` | Clears `st.session_state` session & signs out optional per-session Supabase Auth client |
| `POST /auth/change-password` | `auth_service.py#change_password` / `pages/workspaces.py` | Updates `scrypt` hash and revokes active `refresh_tokens` |
| `GET /workspaces` | `auth_service.py#list_user_admin_workspaces` / Sidebar switcher | Lists admin-eligible workspaces; supports instant workspace switching |
| `POST /workspaces` | `admin_service.py#create_workspace` / `pages/workspaces.py` | Creates workspace + `OWNER` membership + `WORKSPACE_CREATED` audit entry |
| `PATCH /workspaces/:id/status` | `admin_service.py#update_workspace_status` / `pages/workspaces.py` | `OWNER`-only (`RBAC-01`); explicit workspace-name confirmation before `ARCHIVED`/`DELETED` |
| `GET /admin/overview` | `admin_service.py#get_admin_overview` / `pages/workspaces.py` | Requires `audit:read` (`OWNER`/`ADMIN`); role counts, pending disposals/variances, recent audit logs |
| `GET/POST/PATCH /workspaces/:id/members` | `admin_service.py#list_members`, `invite_or_add_member`, `update_member` / `pages/users.py` | `member:manage` RBAC; `OWNER`-only for `OWNER` assignment; sole-owner guard (`OPEN-WS-08`) |
| `GET/POST /workspaces/:id/roles` | `admin_service.py#list_custom_roles`, `create_custom_role` / `pages/users.py` | `OWNER`-only (`role:manage`, `OPEN-WS-07`) with `VALID_CUSTOM_PERMISSIONS` allowlist |
| `GET /audit-logs` | `admin_service.py#list_audit_logs` / `pages/audit_logs.py` | Requires `audit:read`; filter by search, entity type, limit; paginated |
| `GET/POST /notifications` | `admin_service.py#list_notifications`, `mark_notification_read` / `pages/dashboard.py` | Per-user `notification_reads` tracking (`D03`) |

---

## 2. Catalog, Facilities & Batch Mapping

| Legacy React / Fastify Admin Endpoint | Streamlit Module / Page | Behavior & Domain Parity |
|---|---|---|
| `GET /units` & `/unit-conversions` | `catalog_service.py#list_units`, `list_unit_conversions` | Reads global UOMs and exact rational physical conversion ratios (`D12`–`D14`) |
| `GET/POST/PATCH /warehouses` | `catalog_service.py` / `pages/warehouses.py` | Create, edit, archive/restore warehouses with audit logging |
| `GET/POST/PATCH /locations` | `catalog_service.py` / `pages/warehouses.py` | GPS-enabled storage locations (lat/lng range validation `-90..90`, `-180..180`) |
| `GET/POST/PATCH /categories` | `catalog_service.py` / `pages/categories.py` | Create, edit, archive/restore categories with product counts |
| `GET/POST/PATCH /products` | `catalog_service.py` / `pages/products.py` | Search/filter, optimistic locking (`expected_version`), `POLICY-GAP-INV-01` batch-tracking lock after activity, archive confirmation |
| `GET/POST /products/:id/packaging` | `catalog_service.py#list_packaging_configs`, `upsert_packaging_config` / `pages/products.py` | Versioned packaging conversion configs (`OPEN-UOM-06`), deactivating prior active version |
| `GET/POST /batches` & `PATCH /batches/:id/quarantine` | `catalog_service.py` / `pages/expiration.py` | Physical batch registration + `D05` quarantine/release with mandatory reason & confirmation |

---

## 3. Inventory Ledger, Approvals, Reservations, Transfers & Reports Mapping

| Legacy React / Fastify Admin Endpoint | Streamlit Module / Page | Behavior & Domain Parity |
|---|---|---|
| `GET /inventory/balances` | `inventory_service.py#list_balances` / `pages/inventory.py` | Search, warehouse/category/low-stock/quarantine filters, pagination, scaled-integer display |
| `GET /inventory/transactions` | `inventory_service.py#list_transactions` / `pages/stock_movements.py` | Type, status, search filters over immutable append-only ledger (`D07`) |
| `POST /inventory/movements` | `inventory_service.py#record_movement` / `pages/stock_movements.py` | `STOCK_IN`, `STOCK_OUT`, `ADJUSTMENT`, `DISPOSAL`; `D05` quarantine guard, exact unit conversion + `transaction_unit_snapshots` (`D11`), fractional policy (`D15`), low-stock notification |
| `POST /inventory/disposals/:id/approve` & `/reject` | `inventory_service.py#review_disposal` / `pages/stock_movements.py` | `disposal:approve` RBAC + strict `RBAC-02` self-approval prohibition |
| `POST /inventory/transactions/:id/reverse` | `inventory_service.py#reverse_transaction` / `pages/stock_movements.py` | `reversal:post` RBAC + `OPEN-REV-04` chained-reversal & transfer-reversal blocks + remaining-qty guard |
| `GET/POST/DELETE /inventory/reservations` | `inventory_service.py` / `pages/inventory.py` | Soft reservation leases (`D06`), automatic expiry sweep (`GREATEST`/`MAX`), manual release |
| `GET/POST /transfers`, `/ship`, `/receive`, `/approve-variance` | `inventory_service.py` / `pages/stock_movements.py` | Multi-event partial ship/receive lifecycle + `D20` compensating `TRANSFER_VARIANCE` ledger row |
| `GET /reports/dashboard` & `/reports/expiring` | `report_service.py` / `pages/dashboard.py`, `pages/expiration.py`, `pages/reports.py` | KPI cards, Plotly category & movement charts, FEFO expiry buckets (`EXPIRED`, `CRITICAL_7D`, `WARNING_30D`, `HEALTHY`, `QUARANTINED`) |
| `GET /reports/export?dataset=...` | `report_service.py#export_csv` / `pages/reports.py` | Formula-injection-safe CSV exports (`balances`, `transactions`, `expiration`, `audit` with `audit:read` guard) |
