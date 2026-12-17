import { cloneRow, cloneRows, openDatabase } from './connection.js';
import {
  createSupabasePool,
  mapPostgresError,
  translatePlaceholdersToPg,
} from './postgresConnection.js';

// PostgreSQL OIDs for numeric types (INT8=20, INT2=21, INT4=23, FLOAT4=700, FLOAT8=701, NUMERIC=1700).
// Using column OIDs rather than column-name regexes guarantees TEXT columns (like schema_migrations.version='001'
// or numeric barcodes) are NEVER coerced into numbers, while BIGINT/COUNT/SUM results become JS Numbers.
const PG_NUMERIC_OIDS = new Set([20, 21, 23, 700, 701, 1700]);

function normalizePgRow(row, fields = null) {
  if (!row || typeof row !== 'object') return null;
  let numericCols = null;
  if (Array.isArray(fields) && fields.length > 0) {
    numericCols = new Set();
    for (const f of fields) {
      if (f && PG_NUMERIC_OIDS.has(Number(f.dataTypeID))) {
        numericCols.add(f.name);
      }
    }
  }
  const out = {};
  for (const [k, v] of Object.entries(row)) {
    if (v instanceof Date) {
      out[k] = v.toISOString();
    } else if (typeof v === 'bigint') {
      out[k] = Number(v);
    } else if (
      typeof v === 'string' &&
      numericCols !== null &&
      numericCols.has(k) &&
      /^-?\d+(\.\d+)?$/.test(v)
    ) {
      const n = Number(v);
      out[k] = Number.isFinite(n) && (v.includes('.') || Number.isSafeInteger(n)) ? n : v;
    } else {
      out[k] = v;
    }
  }
  return out;
}

function translateSqlForPostgres(sql) {
  let normalized = sql;
  if (/^\s*INSERT\s+OR\s+IGNORE\s+INTO\b/i.test(normalized)) {
    normalized = normalized.replace(
      /^\s*INSERT\s+OR\s+IGNORE\s+INTO\b/i,
      'INSERT INTO',
    );
    if (!/\bON\s+CONFLICT\b/i.test(normalized)) {
      normalized = `${normalized.replace(/;\s*$/, '')} ON CONFLICT DO NOTHING`;
    }
  }
  return translatePlaceholdersToPg(normalized);
}

/**
 * Unified Dual-Driver Async Database Adapter (Gate 3 & Phase 3).
 * Supports:
 * 1. Supabase PostgreSQL (`pg.Pool`) — Primary cloud business database
 * 2. Embedded PostgreSQL 17 (`PGlite`) — Deterministic real-PG local verification
 * 3. SQLite WAL (`node:sqlite`) — Local offline/dev & unit-test compatibility
 */
export class SqliteDatabaseAdapter {
  constructor(sqliteDb) {
    this.dialect = 'sqlite';
    this.raw = sqliteDb;
    this._txDepth = 0;
    this._txTail = Promise.resolve();
  }

  /** Legacy direct handle delegation for SQLite-specific trigger/pragma tests. */
  prepare(sql) {
    return this.raw.prepare(sql);
  }

  exec(sql) {
    return this.raw.exec(sql);
  }

  async queryOne(sql, params = []) {
    const row = this.raw.prepare(sql).get(...params);
    return cloneRow(row);
  }

  async queryAll(sql, params = []) {
    const rows = this.raw.prepare(sql).all(...params);
    return cloneRows(rows);
  }

  async execute(sql, params = []) {
    const res = this.raw.prepare(sql).run(...params);
    return { rowCount: Number(res?.changes ?? 0) };
  }

  async execRaw(sql) {
    this.raw.exec(sql);
  }

  async transaction(fn) {
    // Nested transaction inside an already active SQLite transaction -> SAVEPOINT
    if (this._txDepth > 0) {
      const sp = `sp_${++this._txDepth}`;
      this.raw.exec(`SAVEPOINT ${sp}`);
      try {
        const res = await fn(this);
        this.raw.exec(`RELEASE SAVEPOINT ${sp}`);
        return res;
      } catch (err) {
        try {
          this.raw.exec(`ROLLBACK TO SAVEPOINT ${sp}`);
          this.raw.exec(`RELEASE SAVEPOINT ${sp}`);
        } catch {
          // ignore savepoint rollback error
        }
        throw err;
      } finally {
        this._txDepth--;
      }
    }

    // Serialize top-level async transactions cleanly on single SQLite connection
    const runTx = async () => {
      this._txDepth = 1;
      this.raw.exec('BEGIN IMMEDIATE');
      try {
        const res = await fn(this);
        this.raw.exec('COMMIT');
        return res;
      } catch (err) {
        try {
          this.raw.exec('ROLLBACK');
        } catch {
          // ignore rollback error
        }
        throw err;
      } finally {
        this._txDepth = 0;
      }
    };

    const next = this._txTail.then(runTx, runTx);
    this._txTail = next.then(
      () => {},
      () => {},
    );
    return next;
  }

  async withWorkspaceContext(_ctx, fn) {
    return this.transaction(fn);
  }

  async healthCheck() {
    const row = await this.queryOne('SELECT 1 AS ok');
    return {
      ok: Number(row?.ok) === 1,
      dialect: 'sqlite',
      engine: 'node:sqlite (WAL)',
    };
  }

  async close() {
    this.raw.close();
  }
}

export class PostgresDatabaseAdapter {
  /**
   * @param {object} pgExecutor Either a `pg.Pool` / `pg.Client` or a `PGlite` instance.
   */
  constructor(pgExecutor, { isPglite = false, inTx = false, txDepth = 0 } = {}) {
    this.dialect = 'postgres';
    this.raw = pgExecutor;
    this.isPglite = isPglite;
    this._inTx = inTx;
    this._txDepth = txDepth;
  }

  async _runQuery(executor, sql, params = []) {
    const pgSql = translateSqlForPostgres(sql);
    try {
      return await executor.query(pgSql, params);
    } catch (err) {
      throw mapPostgresError(err);
    }
  }

  async queryOne(sql, params = []) {
    const res = await this._runQuery(this.raw, sql, params);
    return res.rows?.[0] ? normalizePgRow(res.rows[0], res.fields) : null;
  }

  async queryAll(sql, params = []) {
    const res = await this._runQuery(this.raw, sql, params);
    return Array.isArray(res.rows)
      ? res.rows.map((row) => normalizePgRow(row, res.fields))
      : [];
  }

  async execute(sql, params = []) {
    const res = await this._runQuery(this.raw, sql, params);
    return { rowCount: Number(res?.rowCount ?? res?.affectedRows ?? 0) };
  }

  async execRaw(sql) {
    try {
      if (typeof this.raw.exec === 'function') {
        await this.raw.exec(sql);
      } else {
        await this.raw.query(sql);
      }
    } catch (err) {
      throw mapPostgresError(err);
    }
  }

  async transaction(fn) {
    // Nested transaction on an already-acquired transaction client -> SAVEPOINT
    if (this._inTx) {
      const nextDepth = this._txDepth + 1;
      const sp = `sp_${nextDepth}`;
      await this.raw.query(`SAVEPOINT ${sp}`);
      try {
        const nested = new PostgresDatabaseAdapter(this.raw, {
          isPglite: this.isPglite,
          inTx: true,
          txDepth: nextDepth,
        });
        const res = await fn(nested);
        await this.raw.query(`RELEASE SAVEPOINT ${sp}`);
        return res;
      } catch (err) {
        try {
          await this.raw.query(`ROLLBACK TO SAVEPOINT ${sp}`);
          await this.raw.query(`RELEASE SAVEPOINT ${sp}`);
        } catch {
          // ignore savepoint rollback error
        }
        throw mapPostgresError(err);
      }
    }

    if (this.isPglite && typeof this.raw.transaction === 'function') {
      try {
        return await this.raw.transaction(async (tx) => {
          const scoped = new PostgresDatabaseAdapter(tx, {
            isPglite: true,
            inTx: true,
            txDepth: 1,
          });
          return await fn(scoped);
        });
      } catch (err) {
        throw mapPostgresError(err);
      }
    }

    const client =
      typeof this.raw.connect === 'function' ? await this.raw.connect() : this.raw;
    const shouldRelease = typeof this.raw.connect === 'function';
    let releaseErr = null;
    try {
      await client.query('BEGIN');
      const scoped = new PostgresDatabaseAdapter(client, {
        isPglite: false,
        inTx: true,
        txDepth: 1,
      });
      const result = await fn(scoped);
      await client.query('COMMIT');
      return result;
    } catch (err) {
      try {
        await client.query('ROLLBACK');
      } catch (rbErr) {
        // Signal pg.Pool to destroy the connection if ROLLBACK itself fails,
        // preventing any dirty transaction state or role from leaking back into the pool.
        releaseErr = rbErr;
      }
      throw mapPostgresError(err);
    } finally {
      if (shouldRelease && typeof client.release === 'function') {
        client.release(releaseErr || undefined);
      }
    }
  }

  /**
   * Executes a transaction with PostgreSQL RLS tenant session variables set via
   * `SET LOCAL` / `set_config(..., true)`, compatible with Supavisor Transaction Mode
   * & Session Mode. Automatically resets role and context upon COMMIT or ROLLBACK.
   */
  async withWorkspaceContext({ workspaceId, userId, asAppRole = false }, fn) {
    return this.transaction(async (tx) => {
      if (asAppRole) {
        await tx.execute('SET LOCAL ROLE smart_inventory_app');
      }
      // Always set both transaction-local GUCs (empty string normalizes to NULL in
      // app_current_workspace_id() / app_current_user_id() so missing context fails closed).
      await tx.queryOne(
        "SELECT set_config('app.current_workspace_id', ?, true)",
        [workspaceId ? String(workspaceId) : ''],
      );
      await tx.queryOne(
        "SELECT set_config('app.current_user_id', ?, true)",
        [userId ? String(userId) : ''],
      );
      return await fn(tx);
    });
  }

  async healthCheck() {
    const row = await this.queryOne(
      'SELECT 1 AS ok, current_database() AS db_name, version() AS server_version',
    );
    return {
      ok: Number(row?.ok) === 1,
      dialect: 'postgres',
      database: row?.db_name || 'postgres',
      serverVersion: row?.server_version || 'PostgreSQL',
    };
  }

  async close() {
    if (typeof this.raw.end === 'function') {
      await this.raw.end();
    } else if (typeof this.raw.close === 'function') {
      await this.raw.close();
    }
  }
}

export function createDatabaseAdapter(env) {
  if (env.dbAdapter) {
    return env.dbAdapter;
  }
  if (env.dbDriver === 'postgres') {
    const pool = createSupabasePool({
      databaseUrl: env.databaseUrl,
      sslMode: env.supabaseDbSsl,
      caCertPath: env.supabaseCaCertPath,
      poolMax: env.pgPoolMax,
      statementTimeoutMs: env.pgStatementTimeoutMs,
      applicationName: `smart-inventory-${env.serviceRole || 'backend'}`,
    });
    return new PostgresDatabaseAdapter(pool);
  }
  const sqliteDb = openDatabase(env.dbPath);
  return new SqliteDatabaseAdapter(sqliteDb);
}
