import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { App } from '../App';
import { API_BASE_URL, apiClient } from '../api/client';
import { AdminGovernancePage } from '../pages/AdminGovernancePage';
import { DashboardPage } from '../pages/DashboardPage';

describe('SEC-02 Web Admin In-Memory Token Storage Hardening', () => {
  let container: HTMLDivElement;

  beforeEach(() => {
    container = document.createElement('div');
    document.body.appendChild(container);
    try {
      sessionStorage?.clear?.();
    } catch {
      // ignore
    }
  });

  afterEach(() => {
    vi.restoreAllMocks();
    try {
      sessionStorage?.clear?.();
    } catch {
      // ignore
    }
    document.body.innerHTML = '';
  });

  it('purges any legacy sessionStorage token entry on mount and never restores credentials from Web Storage', async () => {
    sessionStorage.setItem(
      'smart_inventory_session_v1',
      JSON.stringify({
        session: {
          user: { id: 'usr_stale', email: 'stale@example.com', displayName: 'Stale User', isGuest: false },
          accessToken: 'stale-access-token',
          refreshToken: 'stale-refresh-token',
          workspaces: [],
        },
        workspaceId: 'ws_stale',
      }),
    );

    const root = createRoot(container);
    await act(async () => {
      root.render(<App />);
    });

    // Legacy entry must be removed and user must stay on Sign In screen
    expect(sessionStorage.getItem('smart_inventory_session_v1')).toBeNull();
    expect(container.textContent).toContain('Smart Inventory');
    expect(container.textContent).toContain('Sign In');
    await act(async () => {
      root.unmount();
    });
  });

  it('keeps accessToken and refreshToken strictly in memory after login and writes zero tokens to Web Storage', async () => {
    const loginSession = {
      user: { id: 'usr_owner_01', email: 'owner@smartinventory.app', displayName: 'Alex Chen', isGuest: false },
      accessToken: 'mem-only-access-token',
      refreshToken: 'mem-only-refresh-token',
      workspaces: [
        {
          id: 'ws_apex',
          name: 'Apex Distribution Hub',
          description: 'Primary Hub',
          status: 'ACTIVE' as const,
          role: 'OWNER' as const,
          version: 1,
        },
      ],
    };

    vi.spyOn(apiClient, 'continueAsGuest').mockResolvedValue({
      ...loginSession,
      user: { ...loginSession.user, isGuest: true },
      guestMode: { readOnly: true, demoWorkspaceId: 'ws_apex' },
    });
    vi.spyOn(apiClient, 'request').mockImplementation(async (_method, path) => {
      if (path === '/workspaces') return { workspaces: loginSession.workspaces };
      if (path === '/reports/dashboard') {
        return {
          kpis: {
            totalProducts: 1,
            totalWarehouses: 1,
            totalLocations: 1,
            totalMembers: 1,
            totalOnHandScaled: 1000000,
            totalReservedScaled: 0,
            lowStockCount: 0,
            expiringBatchCount: 0,
            quarantinedBatchCount: 0,
            pendingDisposals: 0,
            activeTransfers: 0,
          },
          lowStockItems: [],
          expiringBatches: [],
          quarantinedBatches: [],
          movementBreakdown: [],
          categoryStock: [],
        };
      }
      if (path === '/products') return { products: [], packaging: [] };
      if (path === '/categories') return { categories: [] };
      if (path === '/units') return { units: [], conversions: [] };
      if (path === '/warehouses') return { warehouses: [], locations: [] };
      if (path === '/batches') return { batches: [] };
      if (path === '/inventory/balances') return { balances: [] };
      if (path === '/inventory/transactions') return { transactions: [] };
      if (path === '/inventory/reservations') return { reservations: [] };
      if (path === '/transfers') return { transfers: [] };
      if (path.includes('/members')) return { members: [] };
      if (path.includes('/custom-roles')) return { customRoles: [] };
      if (path === '/audit-logs') return { auditLogs: [] };
      if (path === '/notifications') return { notifications: [] };
      return {};
    });

    const root = createRoot(container);
    await act(async () => {
      root.render(<App />);
    });

    const guestBtn = Array.from(container.querySelectorAll('button')).find((b) =>
      b.textContent?.includes('Continue as Guest'),
    );
    expect(guestBtn).toBeTruthy();

    await act(async () => {
      guestBtn!.click();
    });

    // Session is active in UI, but zero credentials exist in sessionStorage or localStorage
    expect(container.textContent).toContain('Apex Distribution Hub');
    expect(sessionStorage.length).toBe(0);
    if (typeof localStorage !== 'undefined' && typeof localStorage.key === 'function') {
      for (let i = 0; i < localStorage.length; i += 1) {
        const k = localStorage.key(i)!;
        const v = localStorage.getItem(k) || '';
        expect(v).not.toContain('mem-only-access-token');
        expect(v).not.toContain('mem-only-refresh-token');
      }
    }

    await act(async () => {
      root.unmount();
    });
  });

  it('AdminGovernancePage hides Mark Read and renders GUEST (READ-ONLY) role in Guest Mode', async () => {
    const root = createRoot(container);
    await act(async () => {
      root.render(
        <AdminGovernancePage
          workspace={{
            id: 'ws_guest_demo',
            name: 'Demo Logistics Sandbox',
            description: 'Isolated read-only public demo workspace',
            status: 'ACTIVE',
            role: 'STAFF',
            version: 1,
          }}
          members={[]}
          customRoles={[]}
          auditLogs={[]}
          notifications={[
            {
              id: 'ntf_guest_1',
              type: 'SYSTEM',
              title: 'Demo Alert',
              body: 'Read-only guest notification',
              severity: 'WARNING',
              isRead: false,
              created_at: '2026-12-16T00:00:00.000Z',
            },
          ]}
          isArchived
          isGuest
          onReload={async () => {}}
          onNotify={() => {}}
        />,
      );
    });

    expect(container.textContent).toContain('Your Role: GUEST (READ-ONLY)');
    expect(container.textContent).not.toContain('Mark Read');

    await act(async () => {
      root.unmount();
    });
  });

  it('apiClient.logout invokes /auth/logout with Bearer token even when refreshToken is null', async () => {
    const fetchSpy = vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(JSON.stringify({ ok: true }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }),
    );

    apiClient.configure({
      accessToken: 'bearer-only-token',
      refreshToken: null,
      workspaceId: 'ws_apex',
    });

    await apiClient.logout();

    expect(fetchSpy).toHaveBeenCalledTimes(1);
    const [url, init] = fetchSpy.mock.calls[0]!;
    expect(String(url)).toContain('/auth/logout');
    expect((init?.headers as Record<string, string>)?.Authorization).toBe('Bearer bearer-only-token');

    apiClient.configure({ accessToken: null, refreshToken: null, workspaceId: null });
  });

  it('Architecture A: Web Admin defaults to Independent Admin Backend on port 4001', () => {
    expect(API_BASE_URL).toBe('http://localhost:4001/api/v1');
  });

  it('DashboardPage distinguishes EXPIRED vs EXPIRING IN Xd urgency badges', async () => {
    const todayMs = Date.parse(`${new Date().toISOString().slice(0, 10)}T00:00:00Z`);
    const expiredDate = new Date(todayMs - 5 * 86_400_000).toISOString().slice(0, 10);
    const soonDate = new Date(todayMs + 4 * 86_400_000).toISOString().slice(0, 10);

    const root = createRoot(container);
    await act(async () => {
      root.render(
        <DashboardPage
          loading={false}
          onRefresh={() => {}}
          report={{
            kpis: {
              totalProducts: 2,
              totalWarehouses: 1,
              totalLocations: 1,
              totalMembers: 2,
              totalOnHandScaled: 20_000_000,
              totalReservedScaled: 0,
              lowStockCount: 0,
              expiringBatchCount: 2,
              quarantinedBatchCount: 0,
              pendingDisposals: 0,
              activeTransfers: 0,
            },
            lowStockItems: [],
            quarantinedBatches: [],
            expiringBatches: [
              {
                id: 'b_exp',
                batch_number: 'LOT-OLD',
                expiry_date: expiredDate,
                product_name: 'Cold Vial',
              },
              {
                id: 'b_soon',
                batch_number: 'LOT-SOON',
                expiry_date: soonDate,
                product_name: 'Cold Vial',
              },
            ],
            movementBreakdown: [],
            categoryStock: [],
          }}
        />,
      );
    });

    expect(container.textContent).toContain('EXPIRED (5d overdue)');
    expect(container.textContent).toContain('EXPIRING IN 4d');

    await act(async () => {
      root.unmount();
    });
  });
});
