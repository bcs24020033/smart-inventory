import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { apiClient, ApiError } from '../api/client';
import { LoginPage } from '../pages/LoginPage';
import { App } from '../App';

(globalThis as Record<string, unknown>).IS_REACT_ACT_ENVIRONMENT = true;

function setNativeValue(el: HTMLInputElement, value: string) {
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')?.set;
  setter?.call(el, value);
  el.dispatchEvent(new Event('input', { bubbles: true }));
  el.dispatchEvent(new Event('change', { bubbles: true }));
}

function findButton(container: HTMLElement, text: string): HTMLButtonElement | undefined {
  return Array.from(container.querySelectorAll('button')).find(
    (b) => b.textContent?.trim() === text || b.textContent?.includes(text),
  );
}

afterEach(() => {
  vi.restoreAllMocks();
  try {
    sessionStorage?.clear?.();
  } catch {
    // ignore
  }
  document.body.innerHTML = '';
});

describe('Web Admin Authentication: Registration & Guest Access', () => {
  it('validates registration form locally and calls apiClient.register on valid submission', async () => {
    const onLoggedIn = vi.fn();
    const registerSpy = vi.spyOn(apiClient, 'register').mockResolvedValue({
      user: { id: 'usr_new', email: 'jordan@example.com', displayName: 'Jordan Lee', isGuest: false },
      accessToken: 'jwt_new',
      refreshToken: 'rft_new',
      workspaces: [
        {
          id: 'ws_new',
          name: "Jordan Lee's Workspace",
          description: 'Personal workspace',
          status: 'ACTIVE',
          version: 1,
          role: 'OWNER',
        },
      ],
    });

    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    await act(async () => {
      root.render(<LoginPage theme="light" onToggleTheme={() => {}} onLoggedIn={onLoggedIn} />);
    });

    // Switch to Create Account tab
    const createTab = findButton(container, 'Create Account');
    expect(createTab).toBeTruthy();
    await act(async () => {
      createTab!.click();
    });

    const inputs = Array.from(container.querySelectorAll('input'));
    expect(inputs.length).toBe(4); // Full Name, Email, Password, Confirm Password

    // Mismatched passwords show inline validation error without calling API
    await act(async () => {
      setNativeValue(inputs[0], 'Jordan Lee');
      setNativeValue(inputs[1], 'jordan@example.com');
      setNativeValue(inputs[2], 'Password123!');
      setNativeValue(inputs[3], 'Different123!');
    });

    const form = container.querySelector('form')!;
    await act(async () => {
      form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(container.textContent).toContain('do not match');
    expect(registerSpy).not.toHaveBeenCalled();

    // Matching passwords call register API
    await act(async () => {
      setNativeValue(inputs[3], 'Password123!');
    });
    await act(async () => {
      form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });

    expect(registerSpy).toHaveBeenCalledWith('Jordan Lee', 'jordan@example.com', 'Password123!', 'Password123!');
    expect(onLoggedIn).toHaveBeenCalledTimes(1);

    await act(async () => {
      root.unmount();
    });
  });

  it('surfaces duplicate email 409 error cleanly on registration failure', async () => {
    vi.spyOn(apiClient, 'register').mockRejectedValue(
      new ApiError(409, 'EMAIL_EXISTS', 'An account with this email address already exists.'),
    );

    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    await act(async () => {
      root.render(<LoginPage theme="light" onToggleTheme={() => {}} onLoggedIn={() => {}} />);
    });

    await act(async () => {
      findButton(container, 'Create Account')!.click();
    });
    const inputs = Array.from(container.querySelectorAll('input'));
    await act(async () => {
      setNativeValue(inputs[0], 'Elena');
      setNativeValue(inputs[1], 'owner@smartinventory.app');
      setNativeValue(inputs[2], 'Password123!');
      setNativeValue(inputs[3], 'Password123!');
    });
    await act(async () => {
      container.querySelector('form')!.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });

    expect(container.textContent).toContain('EMAIL_EXISTS');

    await act(async () => {
      root.unmount();
    });
  });

  it('launches isolated read-only Guest Demo Mode via Continue as Guest button', async () => {
    const guestSession = {
      user: { id: 'usr_guest_demo', email: 'guest@demo.smartinventory.app', displayName: 'Guest Explorer', isGuest: true },
      accessToken: 'jwt_guest',
      refreshToken: 'rft_guest',
      workspaces: [
        {
          id: 'ws_guest_demo',
          name: 'Demo Logistics Sandbox',
          description: 'Isolated read-only public demo workspace',
          status: 'ACTIVE' as const,
          version: 1,
          role: 'STAFF' as const,
        },
      ],
      guestMode: { readOnly: true, demoWorkspaceId: 'ws_guest_demo' },
    };

    const guestSpy = vi.spyOn(apiClient, 'continueAsGuest').mockResolvedValue(guestSession);
    vi.spyOn(apiClient, 'request').mockImplementation(async (_method, path) => {
      if (path === '/workspaces') return { workspaces: guestSession.workspaces };
      if (path === '/reports/dashboard') {
        return {
          kpis: {
            totalProducts: 3,
            totalWarehouses: 2,
            totalLocations: 3,
            totalMembers: 1,
            totalOnHandScaled: 143_750_000,
            totalReservedScaled: 0,
            lowStockCount: 1,
            expiringBatchCount: 1,
            quarantinedBatchCount: 0,
            pendingDisposals: 0,
            activeTransfers: 1,
          },
          lowStockItems: [],
          expiringBatches: [],
          quarantinedBatches: [],
          categoryStock: [],
          movementBreakdown: [],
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
      if (path === '/notifications') return { notifications: [] };
      throw new ApiError(403, 'GUEST_READ_ONLY', 'Forbidden');
    });

    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    await act(async () => {
      root.render(<App />);
    });

    const guestBtn = findButton(container, 'Continue as Guest');
    expect(guestBtn).toBeTruthy();
    await act(async () => {
      guestBtn!.click();
    });

    expect(guestSpy).toHaveBeenCalledTimes(1);
    expect(container.textContent).toContain('Guest Demo Mode (Read-Only)');
    expect(container.textContent).toContain('Demo Logistics Sandbox');
    expect(container.textContent).toContain('Exit Guest Demo');
    expect(container.textContent).not.toContain('Change Password');

    await act(async () => {
      root.unmount();
    });
  });
});
