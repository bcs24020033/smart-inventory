import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { SmartInventoryApiClient } from '../api/client';
import { InventoryOperationsPage } from '../pages/InventoryOperationsPage';
import { AdminGovernancePage } from '../pages/AdminGovernancePage';
import type { AuditLog, InventoryBalance, StockTransaction, WorkspaceSummary } from '../api/types';

(globalThis as Record<string, unknown>).IS_REACT_ACT_ENVIRONMENT = true;

function setNativeValue(el: HTMLInputElement | HTMLSelectElement, value: string) {
  const proto = el instanceof HTMLSelectElement ? HTMLSelectElement.prototype : HTMLInputElement.prototype;
  const setter = Object.getOwnPropertyDescriptor(proto, 'value')?.set;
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
  document.body.innerHTML = '';
});

describe('Continuation Web Admin Enhancements (W-01..W-03)', () => {
  it('W-01: deduplicates concurrent 401 refresh calls so single-use rotated refresh tokens do not race', async () => {
    const client = new SmartInventoryApiClient();
    const onTokensUpdated = vi.fn();
    const onUnauthorized = vi.fn();
    client.configure({
      accessToken: 'expired-token',
      refreshToken: 'rft-initial',
      workspaceId: 'ws_apex',
      onTokensUpdated,
      onUnauthorized,
    });

    let refreshCallCount = 0;
    const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = String(input);
      if (url.endsWith('/auth/refresh')) {
        refreshCallCount += 1;
        await new Promise((r) => setTimeout(r, 15));
        return new Response(
          JSON.stringify({ accessToken: 'fresh-token', refreshToken: 'rft-rotated' }),
          { status: 200, headers: { 'content-type': 'application/json' } },
        );
      }
      const auth = (init?.headers as Record<string, string>)?.Authorization;
      if (auth === 'Bearer expired-token') {
        return new Response(JSON.stringify({ error: 'TOKEN_EXPIRED', message: 'Expired' }), { status: 401 });
      }
      return new Response(JSON.stringify({ ok: true, url }), { status: 200 });
    });
    vi.stubGlobal('fetch', fetchMock);

    const [r1, r2, r3] = await Promise.all([
      client.request<{ ok: boolean }>('GET', '/products'),
      client.request<{ ok: boolean }>('GET', '/warehouses'),
      client.request<{ ok: boolean }>('GET', '/batches'),
    ]);

    expect(r1.ok).toBe(true);
    expect(r2.ok).toBe(true);
    expect(r3.ok).toBe(true);
    expect(refreshCallCount).toBe(1);
    expect(onTokensUpdated).toHaveBeenCalledTimes(1);
    expect(onUnauthorized).not.toHaveBeenCalled();
  });

  it('W-01b: downloadCsv sends workspace/auth headers and parses Content-Disposition filename', async () => {
    const client = new SmartInventoryApiClient();
    client.configure({
      accessToken: 'valid-jwt',
      refreshToken: null,
      workspaceId: 'ws_apex',
    });

    const fetchMock = vi.fn(async () =>
      new Response('"SKU","Product"\r\n"SKU-1","Vial"', {
        status: 200,
        headers: {
          'content-type': 'text/csv; charset=utf-8',
          'content-disposition': 'attachment; filename="smart_inventory_ws_apex_balances_2026-12-16.csv"',
        },
      }),
    );
    vi.stubGlobal('fetch', fetchMock);

    const res = await client.downloadCsv('balances');
    expect(res.filename).toBe('smart_inventory_ws_apex_balances_2026-12-16.csv');
    expect(res.csv).toContain('SKU-1');
  });

  it('W-03: filters Balances, Ledger, and Audit Logs client-side and triggers CSV export callbacks', async () => {
    const onExportCsv = vi.fn();
    const balances: InventoryBalance[] = [
      {
        id: 'bal_1',
        product_id: 'p1',
        sku: 'SKU-VIAL-001',
        product_name: 'CryoVax Vial',
        location_id: 'l1',
        location_code: 'COLD-A1',
        location_name: 'Cold Vault',
        physical_batch_id: null,
        batch_number: null,
        expiry_date: null,
        is_quarantined: 0,
        on_hand_quantity_scaled: 10_000_000,
        reserved_quantity_scaled: 0,
        available_quantity_scaled: 10_000_000,
        base_unit_code: 'EA',
      },
      {
        id: 'bal_2',
        product_id: 'p2',
        sku: 'SKU-GLV-003',
        product_name: 'Nitrile Gloves',
        location_id: 'l2',
        location_code: 'DRY-B2',
        location_name: 'Dry Rack',
        physical_batch_id: null,
        batch_number: null,
        expiry_date: null,
        is_quarantined: 0,
        on_hand_quantity_scaled: 35_000_000,
        reserved_quantity_scaled: 0,
        available_quantity_scaled: 35_000_000,
        base_unit_code: 'EA',
      },
    ];
    const txs: StockTransaction[] = [
      {
        id: 'tx_1',
        transaction_type: 'STOCK_IN',
        status: 'POSTED',
        location_id: 'l1',
        product_id: 'p1',
        physical_batch_id: null,
        sku: 'SKU-VIAL-001',
        product_name: 'CryoVax Vial',
        location_code: 'COLD-A1',
        batch_number: null,
        quantity_delta_scaled: 10_000_000,
        original_quantity_scaled: 10_000_000,
        reversed_quantity_scaled: 0,
        unit_code: 'EA',
        reason_code: 'RECEIPT',
        notes: 'Initial receipt',
        created_by_name: 'Elena',
        approved_by_name: null,
        created_at: new Date().toISOString(),
      },
    ];

    const invContainer = document.createElement('div');
    document.body.appendChild(invContainer);
    const invRoot = createRoot(invContainer);

    await act(async () => {
      invRoot.render(
        <InventoryOperationsPage
          balances={balances}
          batches={[]}
          transactions={txs}
          reservations={[]}
          transfers={[]}
          products={[]}
          locations={[]}
          role="OWNER"
          onReload={async () => {}}
          onNotify={() => {}}
          onExportCsv={onExportCsv}
        />,
      );
    });

    const filterInput = invContainer.querySelector<HTMLInputElement>('input[aria-label="Filter balances"]');
    expect(filterInput).toBeTruthy();

    await act(async () => {
      setNativeValue(filterInput!, 'Nitrile');
    });

    expect(invContainer.textContent).toContain('Nitrile Gloves');
    expect(invContainer.textContent).not.toContain('CryoVax Vial');

    const exportBalBtn = findButton(invContainer, 'Export CSV');
    expect(exportBalBtn).toBeTruthy();
    await act(async () => {
      exportBalBtn!.click();
    });
    expect(onExportCsv).toHaveBeenCalledWith('balances');

    await act(async () => {
      invRoot.unmount();
    });

    const ws: WorkspaceSummary = {
      id: 'ws_apex',
      name: 'Apex Hub',
      description: '',
      status: 'ACTIVE',
      version: 1,
      role: 'OWNER',
      custom_role_id: null,
    };
    const logs: AuditLog[] = [
      {
        id: 'aud_1',
        action: 'PRODUCT_CREATED',
        entity_type: 'product',
        entity_id: 'p1',
        actor_role: 'OWNER',
        actor_email: 'owner@smartinventory.app',
        actor_name: 'Elena',
        summary: 'Created CryoVax Vial',
        created_at: new Date().toISOString(),
      },
      {
        id: 'aud_2',
        action: 'BATCH_QUARANTINED',
        entity_type: 'batch',
        entity_id: 'b1',
        actor_role: 'ADMIN',
        actor_email: 'admin@smartinventory.app',
        actor_name: 'Marcus',
        summary: 'Quarantined expired batch',
        created_at: new Date().toISOString(),
      },
    ];
    const onExportAuditCsv = vi.fn();

    const adminContainer = document.createElement('div');
    document.body.appendChild(adminContainer);
    const adminRoot = createRoot(adminContainer);

    await act(async () => {
      adminRoot.render(
        <AdminGovernancePage
          workspace={ws}
          members={[]}
          customRoles={[]}
          auditLogs={logs}
          notifications={[]}
          onReload={async () => {}}
          onNotify={() => {}}
          onExportAuditCsv={onExportAuditCsv}
        />,
      );
    });

    const auditFilter = adminContainer.querySelector<HTMLInputElement>('input[aria-label="Filter audit logs"]');
    expect(auditFilter).toBeTruthy();
    await act(async () => {
      setNativeValue(auditFilter!, 'QUARANTINED');
    });

    expect(adminContainer.textContent).toContain('BATCH_QUARANTINED');
    expect(adminContainer.textContent).not.toContain('PRODUCT_CREATED');

    const exportAuditBtn = findButton(adminContainer, 'Export Audit CSV');
    expect(exportAuditBtn).toBeTruthy();
    await act(async () => {
      exportAuditBtn!.click();
    });
    expect(onExportAuditCsv).toHaveBeenCalledTimes(1);

    await act(async () => {
      adminRoot.unmount();
    });
  });
});
