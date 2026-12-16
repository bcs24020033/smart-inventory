# Smart Inventory — Database Migration & Rollback Guide

**Migration Runner:** [migrationRunner.js](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/src/db/migrationRunner.js)  
**Migration CLI:** [migrateCli.js](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/src/db/migrateCli.js)  
**PostgreSQL Migrations:** `backend/supabase/migrations/`  
**SQLite Backup/Restore Script:** [pg_backup_restore.ps1](file:///C:/Users/Ling/StudioProjects/smart_inventory/backend/scripts/pg_backup_restore.ps1)

---

## 1. Migration Registry

| Order | File | Purpose | Checksum Tracked | Idempotent |
|---|---|---|---|---|
| `001` | `backend/supabase/migrations/001_initial_schema.sql` | 26 PostgreSQL 17 tables, CHECK constraints, Group A/B/C partial unique indexes, composite indexes, PL/pgSQL immutability triggers | Yes (`schema_migrations.checksum` SHA-256) | Yes (`IF NOT EXISTS` / `CREATE OR REPLACE`) |
| `002` | `backend/supabase/migrations/002_rls_and_workspace_isolation.sql` | Least-privilege `smart_inventory_app` role, `REVOKE ALL FROM PUBLIC`, transaction-local context functions, `ENABLE` + `FORCE ROW LEVEL SECURITY` policies | Yes (SHA-256) | Yes (`DROP POLICY IF EXISTS` + `CREATE POLICY`) |
| `003` | `backend/supabase/migrations/003_seed_reference_data.sql` | Global UOMs (`EA`, `KG`, `G`, `L`, `ML`, `BOX`, `PACK`) & exact rational conversions (zero secrets/passwords) | Yes (SHA-256) | Yes (`ON CONFLICT DO NOTHING`) |

---

## 2. Running Migrations

### 2.1 Check Current Migration Status
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
npm run db:status
```
- When `DB_DRIVER=sqlite` (default local dev), reports SQLite Gate 3 schema alignment from `schema_migrations`.
- When `DB_DRIVER=postgres` and `DATABASE_URL` is set, connects over TLS (`sslmode=require`) and prints applied vs pending SQL migrations.

### 2.2 Apply Pending Supabase PostgreSQL Migrations
Use a **Direct or Supavisor Session Pooler (`:5432`)** connection string (recommended for DDL migrations rather than Transaction mode `:6543`):
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
$env:DB_DRIVER = "postgres"
$env:DATABASE_URL = "postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require"
$env:SUPABASE_DB_SSL = "require"

npm run db:migrate
npm run db:status
```

### 2.3 Tamper / Drift Protection
`migrationRunner.js` computes the SHA-256 hash of every SQL migration file before executing:
- If a migration version is already recorded in `schema_migrations` with the **same checksum**, it is safely skipped.
- If an already-applied migration file was modified after application (**checksum mismatch**), `migrationRunner.js` **aborts immediately** with an error instead of silently mutating schema history. Always author a new forward migration (`004_...sql`) instead of editing an applied migration.

---

## 3. Flutter Drift Local SQLite Migrations

Drift migrations are governed by `SmartInventoryDatabase.schemaVersion` in [app_database.dart](file:///C:/Users/Ling/StudioProjects/smart_inventory/lib/data/local/app_database.dart):
- **Current Version:** `2` (`v1 -> v2` adds `sync_checkpoints` and `sync_queue_items.conflict_server_payload_json` while preserving 100% of existing rows).
- **Authoring a Future Drift Migration (`v2 -> v3`):**
  1. Update table definitions in `lib/data/local/tables/smart_inventory_tables.dart`.
  2. Increment `schemaVersion => 3` in `app_database.dart`.
  3. Add an `if (from < 3) { ... }` block inside `MigrationStrategy.onUpgrade`.
  4. Regenerate Drift code:
     ```powershell
     dart run build_runner build --delete-conflicting-outputs
     ```
  5. Add a real `PRAGMA user_version = 2` upgrade preservation test to `test/drift_database_gate4_test.dart`.

---

## 4. Backup & Recovery Procedure (Supabase Free Plan)

> **Important Free Plan Limit:** Supabase Free tier does **not** include automatic daily backups or Point-in-Time Recovery (PITR). Always take a manual backup before running production migrations.

### Create a Pre-Migration Backup (PowerShell)
```powershell
$env:DATABASE_URL = "postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-<REGION>.pooler.supabase.com:5432/postgres?sslmode=require"
.\backend\scripts\pg_backup_restore.ps1 -Action Backup
```
Backups are saved as compressed custom-format dumps inside `backend/backups/` (excluded by `.gitignore`) with a printed SHA-256 checksum.

### Restore / Rollback From Backup
```powershell
.\backend\scripts\pg_backup_restore.ps1 -Action Restore -BackupFile ".\backend\backups\smart_inventory_YYYYMMDD_HHMMSS.dump"
```
`pg_restore` runs with `--single-transaction --clean --if-exists --no-owner --no-privileges`, ensuring an atomic rollback if any statement fails.

### Local Mobile SQLite Recovery
If a mobile device experiences an unrecoverable file corruption (e.g., sudden battery pull during flash write):
1. `DatabaseService.initialize()` runs `PRAGMA quick_check`.
2. Corrupt files are automatically renamed to `*.sqlite.corrupt.<timestamp>`.
3. A clean schema v2 SQLite database is rebuilt automatically, and the next authenticated `pullWorkspaceFromServer(..., incremental: false)` rehydrates authoritative workspace data from the cloud.
