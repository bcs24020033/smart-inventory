import {
  cloneRow,
  cloneRows,
  openDatabase,
  withTransaction,
} from './connection.js';
import {
  createSupabasePool,
  mapPostgresError,
  translatePlaceholdersToPg,
} from './postgresConnection.js';

/**
 * Unified Dual-Driver Async Database Adapter (Gate 3 & Phase 5).
 * Supports:
 * 1. Supabase PostgreSQL (`pg.Pool`) — Primary cloud business database
 * 2. Embedded PostgreSQL 17 (`PGlite`) — Deterministic real-PG local verification
 * 3. SQLite WAL (`node:sqlite`) — Local offline/dev & unit-test compatibility
 */
export class SqliteDatabaseAdapter {
  constructor(sqliteDb) {
    this.dialect = 'sqlite';
    this.raw = sqliteDb;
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
    return withTransaction(this.raw, () => fn(this));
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
  constructor(pgExecutor, { isPglite = false } = {}) {
    this.dialect = 'postgres';
    this.raw = pgExecutor;
    this.isPglite = isPglite;
  }

  async _runQuery(executor, sql, params = []) {
    const pgSql = translatePlaceholdersToPg(sql);
    try {
      return await executor.query(pgSql, params);
    } catch (err) {
      throw mapPostgresError(err);
    }
  }

  async queryOne(sql, params = []) {
    const res = await this._runQuery(this.raw, sql, params);
    return res.rows?.[0] ? { ...res.rows[0] } : null;
  }

  async queryAll(sql, params = []) {
    const res = await this._runQuery(this.raw, sql, params);
    return Array.isArray(res.rows) ? res.rows.map((r) => ({ ...r })) : [];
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
    if (this.isPglite && typeof this.raw.transaction === 'function') {
      try {
        return await this.raw.transaction(async (tx) => {
          const scoped = new PostgresDatabaseAdapter(tx, { isPglite: true });
          return await fn(scoped);
        });
      } catch (err) {
        throw mapPostgresError(err);
      }
    }

    const client =
      typeof this.raw.connect === 'function' ? await this.raw.connect() : this.raw;
    const shouldRelease = typeof this.raw.connect === 'function';
    try {
      await client.query('BEGIN');
      const scoped = new PostgresDatabaseAdapter(client, { isPglite: false });
      const result = await fn(scoped);
      await client.query('COMMIT');
      return result;
    } catch (err) {
      try {
        await client.query('ROLLBACK');
      } catch {
        // ignore rollback failure
      }
      throw mapPostgresError(err);
    } finally {
      if (shouldRelease && typeof client.release === 'function') {
        client.release();
      }
    }
  }

  /**
   * Executes a transaction with PostgreSQL RLS tenant session variables set via
   * `SET LOCAL`, compatible with Supavisor Transaction Mode & Session Mode.
   */
  async withWorkspaceContext({ workspaceId, userId, asAppRole = false }, fn) {
    return this.transaction(async (tx) => {
      if (asAppRole) {
        await tx.execute('SET LOCAL ROLE smart_inventory_app');
      }
      if (workspaceId) {
        await tx.queryOne(
          "SELECT set_config('app.current_workspace_id', ?, true)",
          [String(workspaceId)],
        );
      }
      if (userId) {
        await tx.queryOne(
          "SELECT set_config('app.current_user_id', ?, true)",
          [String(userId)],
        );
      }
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
  if (env.dbDriver === 'postgres') {
    const pool = createSupabasePool({
      databaseUrl: env.databaseUrl,
      sslMode: env.supabaseDbSsl,
      poolMax: env.pgPoolMax,
      statementTimeoutMs: env.pgStatementTimeoutMs,
      applicationName: `smart-inventory-${env.serviceRole || 'backend'}`,
    });
    return new PostgresDatabaseAdapter(pool);
  }
  const sqliteDb = openDatabase(env.dbPath);
  return new SqliteDatabaseAdapter(sqliteDb);
}
