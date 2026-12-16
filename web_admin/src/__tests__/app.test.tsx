import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { BarChartSvg, GlassCard, StatusChip, formatScaled } from '../components/GlassUI';
import { ApiError, SmartInventoryApiClient, apiClient } from '../api/client';
import { LoginPage } from '../pages/LoginPage';
import { DashboardPage } from '../pages/DashboardPage';

(globalThis as Record<string, unknown>).IS_REACT_ACT_ENVIRONMENT = true;

function setNativeInputValue(input: HTMLInputElement, value: string) {
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')?.set;
  setter?.call(input, value);
  input.dispatchEvent(new Event('input', { bubbles: true }));
  input.dispatchEvent(new Event('change', { bubbles: true }));
}

describe('Liquid Glass Web Admin Utilities, API Client & Core Components', () => {
  const originalFetch = globalThis.fetch;

  beforeEach(() => {
    vi.restoreAllMocks();
  });

  afterEach(() => {
    globalThis.fetch = originalFetch;
  });

  it('formats 1,000,000-scaled quantities with up to 6 decimal places (D21 / FAUD-MED-08)', () => {
    expect(formatScaled(120_000_000, 'EA')).toBe('120 EA');
    expect(formatScaled(42_500_000, 'L')).toBe('42.5 L');
    expect(formatScaled(1_250_000, 'KG')).toBe('1.25 KG');
    expect(formatScaled(1_123_456, 'ML')).toBe('1.123456 ML');
    expect(formatScaled(500, 'G')).toBe('0.0005 G');
    expect(formatScaled(0)).toBe('0');
  });

  it('SmartInventoryApiClient injects auth/workspace headers and automatically retries 401 after token refresh', async () => {
    const fetchMock = vi
      .fn()
      // 1st call: 401 expired access token
      .mockResolvedValueOnce(
        new Response(JSON.stringify({ error: 'UNAUTHORIZED', message: 'Expired' }), { status: 401 }),
      )
      // 2nd call: /auth/refresh succeeds
      .mockResolvedValueOnce(
        new Response(
          JSON.stringify({ accessToken: 'fresh-access', refreshToken: 'fresh-refresh' }),
          { status: 200 },
        ),
      )
      // 3rd call: retried original request succeeds
      .mockResolvedValueOnce(new Response(JSON.stringify({ products: [{ id: 'p1' }] }), { status: 200 }));
    globalThis.fetch = fetchMock as unknown as typeof fetch;

    const onTokensUpdated = vi.fn();
    const onUnauthorized = vi.fn();
    const client = new SmartInventoryApiClient();
    client.configure({
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
      workspaceId: 'ws_apex',
      onTokensUpdated,
      onUnauthorized,
    });

    const data = await client.request<{ products: Array<{ id: string }> }>('GET', '/products');
    expect(data.products).toEqual([{ id: 'p1' }]);
    expect(onTokensUpdated).toHaveBeenCalledWith('fresh-access', 'fresh-refresh');
    expect(onUnauthorized).not.toHaveBeenCalled();

    // Verify 3rd request carried fresh Bearer token and X-Workspace-Id
    const [, retryInit] = fetchMock.mock.calls[2];
    const retryHeaders = retryInit.headers as Record<string, string>;
    expect(retryHeaders.Authorization).toBe('Bearer fresh-access');
    expect(retryHeaders['X-Workspace-Id']).toBe('ws_apex');
  });

  it('SmartInventoryApiClient invokes onUnauthorized and throws ApiError when refresh fails', async () => {
    const fetchMock = vi
      .fn()
      .mockResolvedValueOnce(new Response(JSON.stringify({ error: 'UNAUTHORIZED', message: 'Bad token' }), { status: 401 }))
      .mockResolvedValueOnce(new Response(JSON.stringify({ error: 'INVALID_REFRESH', message: 'Revoked' }), { status: 401 }));
    globalThis.fetch = fetchMock as unknown as typeof fetch;

    const onUnauthorized = vi.fn();
    const client = new SmartInventoryApiClient();
    client.configure({
      accessToken: 'expired',
      refreshToken: 'revoked',
      workspaceId: 'ws_apex',
      onUnauthorized,
    });

    await expect(client.request('GET', '/products')).rejects.toBeInstanceOf(ApiError);
    expect(onUnauthorized).toHaveBeenCalledTimes(1);
  });

  it('LoginPage submits credentials, handles ApiError, and toggles theme', async () => {
    const container = document.createElement('div');
    document.body.appendChild(container);
    const onToggleTheme = vi.fn();
    const onLoggedIn = vi.fn();
    const loginSpy = vi
      .spyOn(apiClient, 'login')
      .mockRejectedValueOnce(new ApiError(401, 'INVALID_CREDENTIALS', 'Invalid email or password.'))
      .mockResolvedValueOnce({
        user: { id: 'u1', email: 'owner@smartinventory.app', displayName: 'Alex Chen' },
        accessToken: 'tok',
        refreshToken: 'ref',
        workspaces: [],
      });

    const root = createRoot(container);
    await act(async () => {
      root.render(<LoginPage theme="light" onToggleTheme={onToggleTheme} onLoggedIn={onLoggedIn} />);
    });

    const emailInput = container.querySelector('input[type="email"]') as HTMLInputElement;
    const pwInput = container.querySelector('input[type="password"]') as HTMLInputElement;
    const form = container.querySelector('form') as HTMLFormElement;
    expect(pwInput.value).toBe('');

    await act(async () => {
      setNativeInputValue(emailInput, 'owner@smartinventory.app');
      setNativeInputValue(pwInput, 'WrongPass');
    });
    await act(async () => {
      form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(container.textContent).toContain('INVALID_CREDENTIALS');
    expect(onLoggedIn).not.toHaveBeenCalled();

    await act(async () => {
      setNativeInputValue(pwInput, 'SmartInv2026!');
    });
    await act(async () => {
      form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(loginSpy).toHaveBeenCalledTimes(2);
    expect(onLoggedIn).toHaveBeenCalledTimes(1);

    const themeBtn = Array.from(container.querySelectorAll('button')).find((b) =>
      b.textContent?.includes('Dark Mode'),
    );
    await act(async () => {
      themeBtn?.click();
    });
    expect(onToggleTheme).toHaveBeenCalledTimes(1);

    await act(async () => root.unmount());
    container.remove();
  });

  it('renders DashboardPage KPIs, SVG bar charts, and GlassUI components', async () => {
    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);
    await act(async () => {
      root.render(
        <div>
          <GlassCard title="Test Glass">
            <StatusChip label="ACTIVE" tone="success" />
            <BarChartSvg data={[{ label: 'Cold-Chain', value: 120 }]} />
          </GlassCard>
          <DashboardPage
            loading={false}
            onRefresh={vi.fn()}
            report={{
              kpis: {
                totalProducts: 3,
                totalWarehouses: 2,
                totalLocations: 3,
                totalMembers: 4,
                totalOnHandScaled: 239_500_000,
                totalReservedScaled: 10_000_000,
                lowStockCount: 1,
                expiringBatchCount: 1,
                quarantinedBatchCount: 1,
                pendingDisposals: 1,
                activeTransfers: 1,
              },
              lowStockItems: [
                {
                  id: 'prod_gloves',
                  sku: 'SKU-GLV-003',
                  name: 'Nitrile Exam Gloves',
                  total_on_hand_scaled: 35_000_000,
                  low_stock_threshold_scaled: 50_000_000,
                  unit_code: 'EA',
                },
              ],
              expiringBatches: [],
              quarantinedBatches: [],
              movementBreakdown: [{ transaction_type: 'STOCK_IN', count: 2, total_quantity_scaled: 162_500_000 }],
              categoryStock: [{ category_name: 'Cold-Chain Reagents', on_hand_scaled: 162_000_000 }],
            }}
          />
        </div>,
      );
    });
    expect(container.textContent).toContain('Nitrile Exam Gloves');
    expect(container.textContent).toContain('239.5');
    expect(container.querySelectorAll('svg').length).toBeGreaterThanOrEqual(2);
    await act(async () => root.unmount());
    container.remove();
  });
});
