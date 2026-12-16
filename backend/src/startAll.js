import { buildAdminApp, buildUserApp } from './app.js';

const userApp = await buildUserApp({ logger: true });
const adminApp = await buildAdminApp({
  logger: true,
  ...(userApp.env.dbDriver === 'postgres'
    ? {
        dbDriver: 'postgres',
        dbAdapter: userApp.db,
      }
    : {
        dbPath: userApp.env.dbPath,
      }),
  uploadDir: userApp.env.uploadDir,
  seed: false, // Already seeded by userApp against the shared business DB
});

let shuttingDown = false;
async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  userApp.log.info(`Received ${signal}; shutting down Architecture A services...`);
  await Promise.allSettled([userApp.close(), adminApp.close()]);
  process.exit(0);
}

process.on('SIGINT', () => void shutdown('SIGINT'));
process.on('SIGTERM', () => void shutdown('SIGTERM'));

try {
  await userApp.listen({ port: userApp.env.port, host: userApp.env.host });
  await adminApp.listen({ port: adminApp.env.adminPort, host: adminApp.env.host });
  const sharedDbLabel =
    userApp.env.dbDriver === 'postgres' ? 'Supabase PostgreSQL (shared pool)' : userApp.env.dbPath;
  userApp.log.info(
    `Architecture A Active — User Backend: http://${userApp.env.host}:${userApp.env.port} | Independent Admin Backend: http://${adminApp.env.host}:${adminApp.env.adminPort} | Shared DB: ${sharedDbLabel}`,
  );
} catch (err) {
  userApp.log.error(err);
  await Promise.allSettled([userApp.close(), adminApp.close()]);
  process.exit(1);
}
