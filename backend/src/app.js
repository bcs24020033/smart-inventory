import Fastify from 'fastify';
import cors from '@fastify/cors';
import multipart from '@fastify/multipart';
import { loadEnv } from './config/env.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from './config/policy.js';
import { createDatabaseAdapter } from './db/databaseAdapter.js';
import { runPostgresMigrations } from './db/migrationRunner.js';
import { initSchema } from './db/schema.js';
import { seedDatabase } from './db/seed.js';
import { DomainError } from './domain/quantityMath.js';
import { registerAuthRoutes } from './routes/authRoutes.js';
import {
  registerAdminWorkspaceRoutes,
  registerUserWorkspaceRoutes,
  registerWorkspaceRoutes,
} from './routes/workspaceRoutes.js';
import { registerCatalogRoutes } from './routes/catalogRoutes.js';
import { registerInventoryRoutes } from './routes/inventoryRoutes.js';
import { registerSyncRoutes } from './routes/syncRoutes.js';
import { registerReportRoutes } from './routes/reportRoutes.js';
import { registerUploadRoutes } from './routes/uploadRoutes.js';

async function buildServiceApp(serviceRole, envOverrides = {}) {
  const env = loadEnv({ ...envOverrides, serviceRole });
  const db = createDatabaseAdapter(env);
  if (db.dialect === 'sqlite') {
    initSchema(db.raw);
  } else if (db.dialect === 'postgres' && env.autoMigrate) {
    await runPostgresMigrations(db);
  }
  if (env.seedDemo) {
    await seedDatabase(db);
  }

  const app = Fastify({
    logger: envOverrides.logger ?? false,
    bodyLimit: 8 * 1024 * 1024,
  });

  await app.register(cors, {
    origin: env.corsOrigin === '*' ? true : env.corsOrigin.split(',').map((s) => s.trim()),
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: [
      'Content-Type',
      'Authorization',
      'X-Workspace-Id',
      'Idempotency-Key',
      'X-Payload-Hash',
      'If-Match',
    ],
  });

  await app.register(multipart, {
    limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  });

  // Security headers on every response
  app.addHook('onSend', async (_request, reply, payload) => {
    reply.header('X-Content-Type-Options', 'nosniff');
    reply.header('X-Frame-Options', 'DENY');
    reply.header('Referrer-Policy', 'strict-origin-when-cross-origin');
    reply.header('X-Smart-Inventory-Service', serviceRole);
    return payload;
  });

  app.setErrorHandler((err, _request, reply) => {
    if (err instanceof DomainError) {
      return reply.code(err.statusCode).send({
        error: err.code,
        message: err.message,
        ...(err.extra || {}),
      });
    }
    const msg = String(err?.message || '');
    const pgCode = String(err?.code || '');
    if (
      msg.includes('UNIQUE constraint failed') ||
      pgCode === '23505' ||
      msg.includes('duplicate key value violates unique constraint')
    ) {
      return reply.code(409).send({
        error: 'DUPLICATE_RECORD',
        message: 'A record with the same unique key already exists in this scope.',
      });
    }
    if (
      msg.includes('CHECK constraint failed') ||
      msg.includes('FOREIGN KEY constraint failed') ||
      pgCode === '23503' ||
      pgCode === '23514' ||
      pgCode === '22P02'
    ) {
      return reply.code(422).send({
        error: 'CONSTRAINT_VIOLATION',
        message: 'Operation violates a relational or domain integrity constraint.',
      });
    }
    if (err?.statusCode && err.statusCode >= 400 && err.statusCode < 500) {
      return reply.code(err.statusCode).send({
        error: err.code || 'BAD_REQUEST',
        message: err.message,
      });
    }
    return reply.code(500).send({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'An unexpected server error occurred.',
    });
  });

  const serviceName =
    serviceRole === 'admin'
      ? 'smart-inventory-admin-backend'
      : serviceRole === 'user'
        ? 'smart-inventory-user-backend'
        : 'smart-inventory-backend';

  const architectureRole =
    serviceRole === 'admin'
      ? 'ADMIN_BACKEND'
      : serviceRole === 'user'
        ? 'USER_BACKEND'
        : 'COMBINED_TEST_COMPAT';

  app.get('/api/v1/health', async () => ({
    status: 'ok',
    service: serviceName,
    architecture: 'ARCHITECTURE_A',
    architectureRole,
    dbDriver: db.dialect,
    authAudience: env.jwtAudience,
    timestamp: new Date().toISOString(),
    confirmedPolicy: CONFIRMED_POLICY,
    provisionalTier2Governance: PROVISIONAL_TIER2_POLICY.GOVERNANCE_STATUS,
  }));

  const deps = { db, env };
  registerAuthRoutes(app, deps);

  if (serviceRole === 'user') {
    // Architecture A User Backend (Flutter Mobile):
    // Mounts operational, catalog, offline-sync, and user workspace/notification APIs.
    // Explicitly EXCLUDES Admin-only governance REST endpoints (status, members, custom-roles, audit-logs, /admin/*).
    registerUserWorkspaceRoutes(app, deps);
    registerCatalogRoutes(app, deps);
    registerInventoryRoutes(app, deps);
    registerSyncRoutes(app, deps);
    registerReportRoutes(app, deps);
    registerUploadRoutes(app, deps);
  } else if (serviceRole === 'admin') {
    // Architecture A Independent Admin Backend (React Web Admin):
    // Mounts isolated Admin auth/governance endpoints + catalog/inventory/reporting oversight.
    // Explicitly EXCLUDES mobile offline-sync endpoints (/sync/pull, /sync/mutations).
    registerUserWorkspaceRoutes(app, deps);
    registerAdminWorkspaceRoutes(app, deps);
    registerCatalogRoutes(app, deps);
    registerInventoryRoutes(app, deps);
    registerReportRoutes(app, deps);
    registerUploadRoutes(app, deps);
  } else {
    // Backwards-compatible combined instance for legacy unit tests
    registerWorkspaceRoutes(app, deps);
    registerCatalogRoutes(app, deps);
    registerInventoryRoutes(app, deps);
    registerSyncRoutes(app, deps);
    registerReportRoutes(app, deps);
    registerUploadRoutes(app, deps);
  }

  app.addHook('onClose', async () => {
    if (!env.dbAdapter) {
      try {
        await db.close();
      } catch {
        // already closed
      }
    }
  });

  app.decorate('db', db);
  app.decorate('env', env);
  return app;
}

/**
 * Architecture A — User Backend (Flutter Mobile, default port 4000).
 * Excludes Admin-only governance REST APIs and enforces `smart-inventory-user` JWT realm.
 */
export async function buildUserApp(envOverrides = {}) {
  return buildServiceApp('user', envOverrides);
}

/**
 * Architecture A — Independent Admin Backend (React Web Admin, default port 4001).
 * Enforces `smart-inventory-admin` JWT realm, distinct signing secret, Admin login gate,
 * and mounts governance/audit APIs while excluding mobile offline-sync routes.
 */
export async function buildAdminApp(envOverrides = {}) {
  return buildServiceApp('admin', envOverrides);
}

/**
 * Combined test-compatibility builder (retains all routes in one Fastify instance
 * when `serviceRole` is not explicitly specified). Production/local servers use
 * `buildUserApp` (src/server.js) and `buildAdminApp` (src/adminServer.js).
 */
export async function buildApp(envOverrides = {}) {
  const role = envOverrides.serviceRole ?? 'combined';
  return buildServiceApp(role, envOverrides);
}
