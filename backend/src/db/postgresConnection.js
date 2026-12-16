import fs from 'node:fs';
import { Pool } from 'pg';
import { DomainError } from '../domain/quantityMath.js';

/**
 * Translates SQLite-style `?` positional placeholders into PostgreSQL `$1, $2, ...`
 * while safely skipping string literals.
 */
export function translatePlaceholdersToPg(sql) {
  let out = '';
  let idx = 1;
  let inSingle = false;
  let inDouble = false;
  for (let i = 0; i < sql.length; i++) {
    const ch = sql[i];
    if (ch === "'" && !inDouble) {
      inSingle = !inSingle;
      out += ch;
    } else if (ch === '"' && !inSingle) {
      inDouble = !inDouble;
      out += ch;
    } else if (ch === '?' && !inSingle && !inDouble) {
      out += `$${idx++}`;
    } else {
      out += ch;
    }
  }
  return out;
}

/**
 * Normalizes PostgreSQL error codes into Smart Inventory DomainError HTTP statuses.
 */
export function mapPostgresError(err) {
  if (err instanceof DomainError) return err;
  const code = err?.code;
  const msg = String(err?.message || '');
  if (code === '23505') {
    return new DomainError(
      409,
      'DUPLICATE_RECORD',
      'A record with the same unique key already exists in this scope.',
      { pgCode: code, constraint: err?.constraint || null },
    );
  }
  if (code === '23503' || code === '23514' || code === '23502') {
    return new DomainError(
      422,
      'CONSTRAINT_VIOLATION',
      'Operation violates a relational or domain integrity constraint.',
      { pgCode: code, constraint: err?.constraint || null },
    );
  }
  if (code === 'P0001') {
    return new DomainError(
      422,
      'IMMUTABILITY_VIOLATION',
      msg || 'Immutable ledger or audit record cannot be modified or deleted.',
      { pgCode: code },
    );
  }
  if (code === '42501') {
    return new DomainError(
      403,
      'RLS_POLICY_DENIED',
      'Database row-level security policy denied cross-workspace or unauthorized access.',
      { pgCode: code },
    );
  }
  return err;
}

/**
 * Builds a Supabase PostgreSQL `pg.Pool` tuned for Supabase Free Plan (Nano compute):
 * - Default pool max = 10 (safely within Supavisor default pool size 15 / 60 direct max)
 * - TLS enabled by default for remote Supabase hosts (`rejectUnauthorized` configurable)
 * - Explicit statement_timeout & connectionTimeoutMillis preventing hung workers
 */
export function createSupabasePool(config = {}) {
  const connectionString =
    config.databaseUrl ||
    process.env.DATABASE_URL ||
    process.env.SUPABASE_DB_URL ||
    '';

  if (!connectionString) {
    throw new Error(
      'SUPABASE_CONFIG_MISSING: DATABASE_URL (or SUPABASE_DB_URL) is required when DB_DRIVER=postgres.',
    );
  }

  const isLocalHost =
    connectionString.includes('localhost') ||
    connectionString.includes('127.0.0.1');

  const sslMode = String(
    config.sslMode ??
      process.env.SUPABASE_DB_SSL ??
      (isLocalHost ? 'disable' : 'require'),
  ).toLowerCase();

  let ssl = false;
  if (sslMode === 'verify-full' || sslMode === 'strict') {
    let ca = config.caCert || undefined;
    const caCertPath = config.caCertPath || process.env.SUPABASE_CA_CERT_PATH || '';
    if (!ca && caCertPath) {
      if (!fs.existsSync(caCertPath)) {
        throw new Error(
          `SUPABASE_TLS_CA_MISSING: Configured SUPABASE_CA_CERT_PATH does not exist: ${caCertPath}`,
        );
      }
      ca = fs.readFileSync(caCertPath, 'utf8');
    }
    ssl = {
      rejectUnauthorized: true,
      ...(ca ? { ca } : {}),
    };
  } else if (sslMode !== 'disable' && sslMode !== 'false' && sslMode !== '0') {
    ssl = { rejectUnauthorized: false };
  }

  const maxConnections = Number(
    config.poolMax ?? process.env.PG_POOL_MAX ?? 10,
  );
  const statementTimeoutMs = Number(
    config.statementTimeoutMs ?? process.env.PG_STATEMENT_TIMEOUT_MS ?? 15000,
  );

  // Normalize query `sslmode` out of connectionString so pg-connection-string
  // does not silently override our explicit `ssl` policy (pg v8.23 treats
  // `?sslmode=require` as `verify-full`, breaking self-signed pooler chains
  // when SUPABASE_DB_SSL=require without a custom CA cert).
  let poolConnectionString = connectionString;
  try {
    const parsed = new URL(connectionString);
    if (parsed.searchParams.has('sslmode')) {
      parsed.searchParams.delete('sslmode');
      poolConnectionString = parsed.toString();
    }
  } catch {
    // Keep original connectionString if non-URL format
  }

  return new Pool({
    connectionString: poolConnectionString,
    ssl,
    max: Math.max(1, Math.min(maxConnections, 15)),
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 10_000,
    statement_timeout: statementTimeoutMs,
    application_name: config.applicationName || 'smart-inventory-backend',
  });
}
