import { buildAdminApp } from './app.js';

const app = await buildAdminApp({ logger: true });

try {
  await app.listen({ port: app.env.adminPort, host: app.env.host });
  app.log.info(
    `Smart Inventory Independent Admin Backend (Architecture A) listening on http://${app.env.host}:${app.env.adminPort}`,
  );
} catch (err) {
  app.log.error(err);
  process.exit(1);
}
