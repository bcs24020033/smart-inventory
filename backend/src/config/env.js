import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.resolve(__dirname, '..', '..');

export const DEFAULT_DEV_JWT_SECRET =
  'smart-inventory-local-dev-secret-change-in-production-2026';

export function loadEnv(overrides = {}) {
  const nodeEnv = overrides.nodeEnv ?? process.env.NODE_ENV ?? 'development';
  const port = Number(overrides.port ?? process.env.PORT ?? 4000);
  const host = overrides.host ?? process.env.HOST ?? '0.0.0.0';
  const dbPath =
    overrides.dbPath ??
    process.env.DB_PATH ??
    path.join(backendRoot, 'data', 'smart_inventory.db');
  const uploadDir =
    overrides.uploadDir ??
    process.env.UPLOAD_DIR ??
    path.join(backendRoot, 'uploads');
  const jwtSecret =
    overrides.jwtSecret ??
    process.env.JWT_SECRET ??
    DEFAULT_DEV_JWT_SECRET;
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
  const corsOrigin = overrides.corsOrigin ?? process.env.CORS_ORIGIN ?? '*';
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
    if (!jwtSecret || jwtSecret === DEFAULT_DEV_JWT_SECRET || jwtSecret.length < 32) {
      throw new Error(
        'SECURITY_CONFIG_ERROR: Production requires an explicit JWT_SECRET (min 32 chars, non-default).',
      );
    }
    if (!corsOrigin || corsOrigin.trim() === '*') {
      throw new Error(
        'SECURITY_CONFIG_ERROR: Production forbids wildcard CORS_ORIGIN="*". Configure explicit allowed origins.',
      );
    }
  }

  return {
    port,
    host,
    dbPath,
    uploadDir,
    jwtSecret,
    accessTokenTtlSeconds,
    refreshTokenTtlSeconds,
    corsOrigin,
    nodeEnv,
    seedDemo,
    enableGuestDemo,
  };
}
