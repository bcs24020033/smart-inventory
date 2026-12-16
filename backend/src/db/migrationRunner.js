import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
export const DEFAULT_PG_MIGRATIONS_DIR = path.resolve(
  __dirname,
  '..',
  '..',
  'supabase',
  'migrations',
);

export function computeMigrationChecksum(sqlText) {
  return crypto.createHash('sha256').update(sqlText, 'utf8').digest('hex');
}

export function loadMigrationFiles(migrationsDir = DEFAULT_PG_MIGRATIONS_DIR) {
  if (!fs.existsSync(migrationsDir)) {
    return [];
  }
  return fs
    .readdirSync(migrationsDir)
    .filter((f) => f.endsWith('.sql'))
    .sort()
    .map((filename) => {
      const fullPath = path.join(migrationsDir, filename);
      const sql = fs.readFileSync(fullPath, 'utf8');
      const version = filename.split('_')[0] || filename;
      return {
        version,
        name: filename,
        fullPath,
        sql,
        checksum: computeMigrationChecksum(sql),
      };
    });
}

/**
 * Runs idempotent ordered SQL migrations against a PostgreSQL [PostgresDatabaseAdapter].
 * Validates SHA-256 checksums of already-applied migrations to prevent drift.
 */
export async function runPostgresMigrations(
  pgAdapter,
  { migrationsDir = DEFAULT_PG_MIGRATIONS_DIR } = {},
) {
  await pgAdapter.execRaw(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      checksum_sha256 TEXT NOT NULL,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  `);

  const appliedRows = await pgAdapter.queryAll(
    'SELECT version, name, checksum_sha256 FROM schema_migrations ORDER BY version ASC',
  );
  const appliedByVersion = new Map(appliedRows.map((r) => [r.version, r]));

  const files = loadMigrationFiles(migrationsDir);
  const newlyApplied = [];

  for (const file of files) {
    const existing = appliedByVersion.get(file.version);
    if (existing) {
      if (existing.checksum_sha256 !== file.checksum) {
        throw new Error(
          `MIGRATION_CHECKSUM_MISMATCH: Migration ${file.name} was modified after being applied.`,
        );
      }
      continue;
    }

    await pgAdapter.transaction(async (tx) => {
      await tx.execRaw(file.sql);
      await tx.execute(
        `INSERT INTO schema_migrations (version, name, checksum_sha256)
         VALUES (?, ?, ?)
         ON CONFLICT (version) DO NOTHING`,
        [file.version, file.name, file.checksum],
      );
    });
    newlyApplied.push(file.name);
  }

  return {
    totalMigrations: files.length,
    newlyApplied,
    alreadyApplied: files.length - newlyApplied.length,
  };
}

/**
 * Records Gate 3 SQLite schema version inside `schema_migrations` for parity.
 */
export function recordSqliteSchemaMigration(db, version, name, checksumSeed) {
  const checksum = computeMigrationChecksum(checksumSeed);
  db.prepare(
    `INSERT OR IGNORE INTO schema_migrations (version, name, checksum_sha256, applied_at)
     VALUES (?, ?, ?, ?)`,
  ).run(version, name, checksum, new Date().toISOString());
}
