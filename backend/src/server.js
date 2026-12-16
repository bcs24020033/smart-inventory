import { buildApp } from './app.js';

const app = await buildApp({ logger: true });

try {
  await app.listen({ port: app.env.port, host: app.env.host });
  app.log.info(`Smart Inventory API listening on http://${app.env.host}:${app.env.port}`);
} catch (err) {
  app.log.error(err);
  process.exit(1);
}
