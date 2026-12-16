import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { App } from '../App';
import { apiClient } from '../api/client';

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
});
