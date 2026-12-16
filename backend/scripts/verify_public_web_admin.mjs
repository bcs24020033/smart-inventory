#!/usr/bin/env node
/**
 * Smart Inventory — Public Web Admin & Independent Admin Backend Verification Script
 *
 * Usage:
 *   WEB_ADMIN_URL=https://smart-inventory-web-admin.onrender.com \
 *   ADMIN_API_URL=https://smart-inventory-admin-api.onrender.com \
 *   ADMIN_EMAIL=owner@smartinventory.app \
 *   ADMIN_PASSWORD=<password> \
 *   STAFF_EMAIL=staff@smartinventory.app \
 *   STAFF_PASSWORD=<password> \
 *   node backend/scripts/verify_public_web_admin.mjs
 *
 * Never prints passwords, JWT tokens, or DATABASE_URL.
 */

const webAdminUrl = (process.env.WEB_ADMIN_URL || '').replace(/\/+$/, '');
const adminApiUrl = (process.env.ADMIN_API_URL || '').replace(/\/+$/, '');
const adminEmail = process.env.ADMIN_EMAIL || '';
const adminPassword = process.env.ADMIN_PASSWORD || '';
const staffEmail = process.env.STAFF_EMAIL || '';
const staffPassword = process.env.STAFF_PASSWORD || '';

if (!webAdminUrl || !adminApiUrl) {
  console.error('Usage: set WEB_ADMIN_URL and ADMIN_API_URL environment variables.');
  process.exit(2);
}

const results = [];
function record(id, name, pass, detail) {
  results.push({ id, name, status: pass ? 'PASS' : 'FAIL', detail });
  console.log(`[${pass ? 'PASS' : 'FAIL'}] ${id} ${name} — ${detail}`);
}

async function run() {
  // 1. Web Admin loads publicly over HTTPS
  try {
    const res = await fetch(webAdminUrl, { redirect: 'follow' });
    const html = await res.text();
    const hasRoot = html.includes('id="root"') || html.includes("id='root'");
    const leakedSecret = /SUPABASE_SERVICE_ROLE|ADMIN_JWT_SECRET|postgresql:\/\//i.test(html);
    record(
      'PUB-01',
      'Web Admin Public HTTPS Load',
      res.ok && hasRoot && !leakedSecret,
      `HTTP ${res.status}, hasRoot=${hasRoot}, leakedSecret=${leakedSecret}`,
    );
  } catch (err) {
    record('PUB-01', 'Web Admin Public HTTPS Load', false, String(err.message));
  }

  // 2. Admin Backend API health & Supabase Postgres mode
  try {
    const res = await fetch(`${adminApiUrl}/api/v1/health`);
    const body = await res.json();
    const ok =
      res.status === 200 &&
      body.status === 'ok' &&
      body.architectureRole === 'ADMIN_BACKEND' &&
      body.authAudience === 'smart-inventory-admin' &&
      body.dbDriver === 'postgres';
    record(
      'PUB-02',
      'Admin Backend Health & Supabase Postgres Mode',
      ok,
      `HTTP ${res.status}, role=${body.architectureRole}, audience=${body.authAudience}, dbDriver=${body.dbDriver}`,
    );
  } catch (err) {
    record('PUB-02', 'Admin Backend Health & Supabase Postgres Mode', false, String(err.message));
  }

  // 3. Explicit CORS configuration check (non-wildcard)
  try {
    const res = await fetch(`${adminApiUrl}/api/v1/auth/login`, {
      method: 'OPTIONS',
      headers: {
        Origin: webAdminUrl,
        'Access-Control-Request-Method': 'POST',
        'Access-Control-Request-Headers': 'Content-Type,Authorization,X-Workspace-Id',
      },
    });
    const allowOrigin = res.headers.get('access-control-allow-origin') || '';
    const ok = (res.status === 204 || res.status === 200) && allowOrigin === webAdminUrl;
    record(
      'PUB-03',
      'Explicit Non-Wildcard CORS Preflight',
      ok,
      `HTTP ${res.status}, Access-Control-Allow-Origin=${allowOrigin || '(none)'}`,
    );
  } catch (err) {
    record('PUB-03', 'Explicit Non-Wildcard CORS Preflight', false, String(err.message));
  }

  // 4. Unauthorized & Guest / Register / Sync isolation
  try {
    const unauth = await fetch(`${adminApiUrl}/api/v1/admin/overview`);
    const guest = await fetch(`${adminApiUrl}/api/v1/auth/guest`, { method: 'POST' });
    const reg = await fetch(`${adminApiUrl}/api/v1/auth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: 'probe@example.com',
        password: 'ProbePassword2026!',
        displayName: 'Probe',
      }),
    });
    const sync = await fetch(`${adminApiUrl}/api/v1/sync/pull`);
    const ok =
      unauth.status === 401 &&
      guest.status === 403 &&
      reg.status === 403 &&
      sync.status === 404;
    record(
      'PUB-04',
      'Unauthenticated / Guest / Register / Sync Lockdown',
      ok,
      `unauth=${unauth.status}, guest=${guest.status}, register=${reg.status}, syncPull=${sync.status}`,
    );
  } catch (err) {
    record('PUB-04', 'Unauthenticated / Guest / Register / Sync Lockdown', false, String(err.message));
  }

  // 5. Optional STAFF rejection check
  if (staffEmail && staffPassword) {
    try {
      const res = await fetch(`${adminApiUrl}/api/v1/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: staffEmail, password: staffPassword }),
      });
      record(
        'PUB-05',
        'Normal STAFF Rejected on Admin Backend',
        res.status === 403,
        `HTTP ${res.status}`,
      );
    } catch (err) {
      record('PUB-05', 'Normal STAFF Rejected on Admin Backend', false, String(err.message));
    }
  } else {
    console.log('[SKIP] PUB-05 Provide STAFF_EMAIL & STAFF_PASSWORD to verify STAFF HTTP 403.');
  }

  // 6. Optional OWNER/ADMIN login & read-only Admin functions
  if (adminEmail && adminPassword) {
    try {
      const loginRes = await fetch(`${adminApiUrl}/api/v1/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: adminEmail, password: adminPassword }),
      });
      const loginData = await loginRes.json();
      const token = loginData.accessToken;
      const wsId = loginData.workspaces?.[0]?.id;
      if (loginRes.status !== 200 || !token || !wsId) {
        record(
          'PUB-06',
          'Admin Login & Essential Admin Endpoints',
          false,
          `Login HTTP ${loginRes.status}, workspaces=${loginData.workspaces?.length ?? 0}`,
        );
      } else {
        const headers = {
          Authorization: `Bearer ${token}`,
          'X-Workspace-Id': wsId,
        };
        const [dash, bal, ov] = await Promise.all([
          fetch(`${adminApiUrl}/api/v1/reports/dashboard`, { headers }),
          fetch(`${adminApiUrl}/api/v1/inventory/balances`, { headers }),
          fetch(`${adminApiUrl}/api/v1/admin/overview`, { headers }),
        ]);
        await fetch(`${adminApiUrl}/api/v1/auth/logout`, {
          method: 'POST',
          headers: { Authorization: `Bearer ${token}` },
        });
        const ok = dash.status === 200 && bal.status === 200 && ov.status === 200;
        record(
          'PUB-06',
          'Admin Login & Essential Admin Endpoints',
          ok,
          `login=200, dashboard=${dash.status}, balances=${bal.status}, overview=${ov.status}`,
        );
      }
    } catch (err) {
      record('PUB-06', 'Admin Login & Essential Admin Endpoints', false, String(err.message));
    }
  } else {
    console.log('[SKIP] PUB-06 Provide ADMIN_EMAIL & ADMIN_PASSWORD to verify live Admin Login & KPIs.');
  }

  const failed = results.filter((r) => r.status === 'FAIL').length;
  process.exit(failed > 0 ? 1 : 0);
}

run();
