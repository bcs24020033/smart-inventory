import Fastify from 'fastify';
import cors from '@fastify/cors';
import multipart from '@fastify/multipart';
import { loadEnv } from './config/env.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from './config/policy.js';
import { openDatabase } from './db/connection.js';
import { initSchema } from './db/schema.js';
import { seedDatabase } from './db/seed.js';
import { DomainError } from './domain/quantityMath.js';
import { registerAuthRoutes } from './routes/authRoutes.js';
import { registerWorkspaceRoutes } from './routes/workspaceRoutes.js';
import { registerCatalogRoutes } from './routes/catalogRoutes.js';
import { registerInventoryRoutes } from './routes/inventoryRoutes.js';
import { registerSyncRoutes } from './routes/syncRoutes.js';
import { registerReportRoutes } from './routes/reportRoutes.js';
import { registerUploadRoutes } from './routes/uploadRoutes.js';

export async function buildApp(envOverrides = {}) {
  const env = loadEnv(envOverrides);
  const db = openDatabase(env.dbPath);
  initSchema(db);
  if (env.seedDemo) {
    seedDatabase(db);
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
    if (msg.includes('UNIQUE constraint failed')) {
      return reply.code(409).send({
        error: 'DUPLICATE_RECORD',
        message: 'A record with the same unique key already exists in this scope.',
      });
    }
    if (msg.includes('CHECK constraint failed') || msg.includes('FOREIGN KEY constraint failed')) {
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

  app.get('/api/v1/health', async () => ({
    status: 'ok',
    service: 'smart-inventory-backend',
    timestamp: new Date().toISOString(),
    confirmedPolicy: CONFIRMED_POLICY,
    provisionalTier2Governance: PROVISIONAL_TIER2_POLICY.GOVERNANCE_STATUS,
  }));

  const deps = { db, env };
  registerAuthRoutes(app, deps);
  registerWorkspaceRoutes(app, deps);
  registerCatalogRoutes(app, deps);
  registerInventoryRoutes(app, deps);
  registerSyncRoutes(app, deps);
  registerReportRoutes(app, deps);
  registerUploadRoutes(app, deps);

  app.addHook('onClose', async () => {
    try {
      db.close();
    } catch {
      // already closed
    }
  });

  app.decorate('db', db);
  app.decorate('env', env);
  return app;
}
