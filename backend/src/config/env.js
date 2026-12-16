import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.resolve(__dirname, '..', '..');

export const DEFAULT_DEV_JWT_SECRET =
  'smart-inventory-local-dev-secret-change-in-production-2026';

export const DEFAULT_DEV_ADMIN_JWT_SECRET =
  'smart-inventory-local-admin-dev-secret-change-in-production-2026';

export function loadEnv(overrides = {}) {
  const nodeEnv = overrides.nodeEnv ?? process.env.NODE_ENV ?? 'development';
  const serviceRole = String(
    overrides.serviceRole ?? process.env.SERVICE_ROLE ?? 'user',
  ).toLowerCase();
  if (!['user', 'admin', 'combined'].includes(serviceRole)) {
    throw new Error(
      `CONFIG_ERROR: Unsupported serviceRole "${serviceRole}". Expected user, admin, or combined.`,
    );
  }

  const port = Number(overrides.port ?? process.env.PORT ?? 4000);
  const adminPort = Number(
    overrides.adminPort ?? process.env.ADMIN_PORT ?? 4001,
  );
  const host = overrides.host ?? process.env.HOST ?? '0.0.0.0';
  const dbPath =
    overrides.dbPath ??
    process.env.DB_PATH ??
    path.join(backendRoot, 'data', 'smart_inventory.db');
  const uploadDir =
    overrides.uploadDir ??
    process.env.UPLOAD_DIR ??
    path.join(backendRoot, 'uploads');

  const userJwtSecret =
    overrides.userJwtSecret ??
    (serviceRole !== 'admin' ? overrides.jwtSecret : undefined) ??
    process.env.USER_JWT_SECRET ??
    process.env.JWT_SECRET ??
    DEFAULT_DEV_JWT_SECRET;

  const adminJwtSecret =
    overrides.adminJwtSecret ??
    (serviceRole === 'admin' ? overrides.jwtSecret : undefined) ??
    process.env.ADMIN_JWT_SECRET ??
    DEFAULT_DEV_ADMIN_JWT_SECRET;

  const jwtSecret = serviceRole === 'admin' ? adminJwtSecret : userJwtSecret;

  const jwtAudience =
    overrides.jwtAudience ??
    (serviceRole === 'admin'
      ? 'smart-inventory-admin'
      : serviceRole === 'user'
        ? 'smart-inventory-user'
        : 'smart-inventory-combined');

  const sessionPrefix =
    serviceRole === 'admin'
      ? 'rt_a'
      : serviceRole === 'user'
        ? 'rt_u'
        : 'rt';

  const refreshTokenPrefix =
    serviceRole === 'admin'
      ? 'rft_a'
      : serviceRole === 'user'
        ? 'rft_u'
        : 'rft';

  const accessTokenTtlSeconds = Number(
    overrides.accessTokenTtlSeconds ??
      process.env.ACCESS_TOKEN_TTL_SECONDS ??
      3600,
  );
  const refreshTokenTtlSeconds = Number(
    overrides.refreshTokenTtlSeconds ??
      process.env.REFRESH_TOKEN_TTL_SECONDS ??
      60 * 60 * 24 * 7,
  );
  const corsOrigin =
    overrides.corsOrigin ??
    (serviceRole === 'admin'
      ? process.env.ADMIN_CORS_ORIGIN ?? process.env.CORS_ORIGIN
      : process.env.CORS_ORIGIN) ??
    '*';
  const seedDemo =
    overrides.seed !== undefined
      ? Boolean(overrides.seed)
      : process.env.SEED_DEMO !== undefined
        ? process.env.SEED_DEMO === 'true'
        : nodeEnv !== 'production';
  // SEC-03: Disable Guest Demo access & auto-seeding in production unless explicitly enabled
  const enableGuestDemo =
    overrides.enableGuestDemo !== undefined
      ? Boolean(overrides.enableGuestDemo)
      : process.env.ENABLE_GUEST_DEMO !== undefined
        ? process.env.ENABLE_GUEST_DEMO === 'true'
        : nodeEnv !== 'production';

  if (nodeEnv === 'production') {
    if (
      !jwtSecret ||
      jwtSecret === DEFAULT_DEV_JWT_SECRET ||
      jwtSecret === DEFAULT_DEV_ADMIN_JWT_SECRET ||
      jwtSecret.length < 32
    ) {
      throw new Error(
        `SECURITY_CONFIG_ERROR: Production (${serviceRole}) requires an explicit JWT_SECRET (min 32 chars, non-default).`,
      );
    }
    if (serviceRole === 'admin' && adminJwtSecret === userJwtSecret) {
      throw new Error(
        'SECURITY_CONFIG_ERROR: Production requires distinct ADMIN_JWT_SECRET and USER_JWT_SECRET (Architecture A isolation).',
      );
    }
    if (!corsOrigin || corsOrigin.trim() === '*') {
      throw new Error(
        'SECURITY_CONFIG_ERROR: Production forbids wildcard CORS_ORIGIN="*". Configure explicit allowed origins.',
      );
    }
  }

  return {
    serviceRole,
    port,
    adminPort,
    host,
    dbPath,
    uploadDir,
    jwtSecret,
    userJwtSecret,
    adminJwtSecret,
    jwtAudience,
    sessionPrefix,
    refreshTokenPrefix,
    accessTokenTtlSeconds,
    refreshTokenTtlSeconds,
    corsOrigin,
    nodeEnv,
    seedDemo,
    enableGuestDemo,
  };
}
