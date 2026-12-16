import { loadEnv } from '../config/env.js';
import { createDatabaseAdapter } from './databaseAdapter.js';
import { runPostgresMigrations } from './migrationRunner.js';
import { initSchema } from './schema.js';

async function main() {
  const mode = process.argv[2] || 'migrate';
  const env = loadEnv();

  if (env.dbDriver === 'postgres') {
    if (!env.databaseUrl) {
      console.error(
        'Missing DATABASE_URL / SUPABASE_DB_URL. Copy backend/.env.example to backend/.env and configure your Supabase PostgreSQL connection string.',
      );
      process.exit(1);
    }
    const adapter = createDatabaseAdapter(env);
    try {
      const health = await adapter.healthCheck();
      console.log('Connected to PostgreSQL:', health);
      if (mode === 'status') {
        const rows = await adapter.queryAll(
          'SELECT version, name, applied_at FROM schema_migrations ORDER BY version ASC',
        );
        console.table(rows);
      } else {
        const result = await runPostgresMigrations(adapter);
        console.log('PostgreSQL migrations complete:', result);
      }
    } finally {
      await adapter.close();
    }
  } else {
    const adapter = createDatabaseAdapter(env);
    try {
      initSchema(adapter.raw);
      const rows = await adapter.queryAll(
        'SELECT version, name, applied_at FROM schema_migrations ORDER BY version ASC',
      );
      console.log('SQLite schema initialized & aligned at:', env.dbPath);
      console.table(rows);
    } finally {
      await adapter.close();
    }
  }
}

main().catch((err) => {
  console.error('Migration failed:', err?.message || err);
  process.exit(1);
});
