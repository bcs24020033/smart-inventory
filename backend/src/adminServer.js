import { buildAdminApp } from './app.js';

// Honor explicit ADMIN_PORT first, then PaaS-injected PORT (e.g. Render), falling back to 4001.
const listenPort = Number(process.env.ADMIN_PORT || process.env.PORT || 4001);
const app = await buildAdminApp({ logger: true, adminPort: listenPort });

try {
  await app.listen({ port: app.env.adminPort, host: app.env.host });
  app.log.info(
    `Smart Inventory Independent Admin Backend (Architecture A) listening on http://${app.env.host}:${app.env.adminPort}`,
  );
} catch (err) {
  app.log.error(err);
  process.exit(1);
}
