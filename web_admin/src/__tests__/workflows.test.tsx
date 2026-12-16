import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { apiClient } from '../api/client';
import type {
  Category,
  CustomRole,
  InventoryBalance,
  PhysicalBatch,
  Product,
  StockTransaction,
  StorageLocation,
  UnitOfMeasure,
  WorkspaceMember,
  WorkspaceSummary,
} from '../api/types';
import { CatalogPage } from '../pages/CatalogPage';
import { InventoryOperationsPage } from '../pages/InventoryOperationsPage';
import { AdminGovernancePage } from '../pages/AdminGovernancePage';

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

const sampleCategories: Category[] = [
  { id: 'cat_cold', name: 'Cold-Chain Reagents', description: '2-8C', status: 'ACTIVE', version: 1 },
];

const sampleUnits: UnitOfMeasure[] = [
  { id: 'uom_ea', code: 'EA', name: 'Each', dimension: 'COUNT' },
  { id: 'uom_box', code: 'BOX', name: 'Box', dimension: 'PACKAGING' },
];

const sampleProducts: Product[] = [
  {
    id: 'prod_vial',
    category_id: 'cat_cold',
    sku: 'SKU-VIAL-001',
    name: 'Cryo Reagent Vial',
    description: '',
    barcode: '123456',
    base_unit_id: 'uom_ea',
    allow_fractional: 1,
    max_decimal_places: 4,
    batch_tracking_enabled: 1,
    low_stock_threshold_scaled: 20_000_000,
    image_url: null,
    status: 'ACTIVE',
    version: 3,
  },
];

const sampleLocations: StorageLocation[] = [
  { id: 'loc_a1', warehouse_id: 'wh_1', code: 'A1', name: 'Cold Room A1', zone: 'COLD', latitude: null, longitude: null, status: 'ACTIVE' },
  { id: 'loc_b1', warehouse_id: 'wh_1', code: 'B1', name: 'Dispatch B1', zone: 'OUT', latitude: null, longitude: null, status: 'ACTIVE' },
];

const sampleBatches: PhysicalBatch[] = [
  { id: 'batch_1', product_id: 'prod_vial', batch_number: 'LOT-2026-01', manufactured_date: null, expiry_date: '2027-01-01', is_quarantined: 0, quarantine_reason: null },
];

const sampleBalances: InventoryBalance[] = [
  {
    id: 'bal_1',
    location_id: 'loc_a1',
    product_id: 'prod_vial',
    physical_batch_id: 'batch_1',
    on_hand_quantity_scaled: 50_000_000,
    reserved_quantity_scaled: 5_000_000,
    available_quantity_scaled: 45_000_000,
    sku: 'SKU-VIAL-001',
    product_name: 'Cryo Reagent Vial',
    base_unit_code: 'EA',
    location_code: 'A1',
    location_name: 'Cold Room A1',
    batch_number: 'LOT-2026-01',
    expiry_date: '2027-01-01',
    is_quarantined: 0,
  },
];

const sampleTransactions: StockTransaction[] = [
  {
    id: 'tx_in_1',
    transaction_type: 'STOCK_IN',
    status: 'POSTED',
    location_id: 'loc_a1',
    product_id: 'prod_vial',
    physical_batch_id: 'batch_1',
    quantity_delta_scaled: 20_000_000,
    original_quantity_scaled: 20_000_000,
    reversed_quantity_scaled: 0,
    sku: 'SKU-VIAL-001',
    product_name: 'Cryo Reagent Vial',
    location_code: 'A1',
    batch_number: 'LOT-2026-01',
    unit_code: 'EA',
    reason_code: 'STOCK_IN',
    notes: 'Receipt',
    created_by_name: 'Alex Chen',
    approved_by_name: null,
    created_at: '2026-05-01T10:00:00Z',
  },
  {
    id: 'tx_disp_1',
    transaction_type: 'DISPOSAL',
    status: 'PENDING_APPROVAL',
    location_id: 'loc_a1',
    product_id: 'prod_vial',
    physical_batch_id: 'batch_1',
    quantity_delta_scaled: -3_000_000,
    original_quantity_scaled: 3_000_000,
    reversed_quantity_scaled: 0,
    sku: 'SKU-VIAL-001',
    product_name: 'Cryo Reagent Vial',
    location_code: 'A1',
    batch_number: 'LOT-2026-01',
    unit_code: 'EA',
    reason_code: 'DISPOSAL',
    notes: 'Damaged vials',
    created_by_name: 'Staff One',
    approved_by_name: null,
    created_at: '2026-05-01T11:00:00Z',
  },
];

const sampleMembers: WorkspaceMember[] = [
  { id: 'mem_owner', user_id: 'u_owner', email: 'owner@smartinventory.app', display_name: 'Alex Chen', role: 'OWNER', custom_role_id: null, status: 'ACTIVE' },
  { id: 'mem_staff', user_id: 'u_staff', email: 'staff@smartinventory.app', display_name: 'Sam Staff', role: 'STAFF', custom_role_id: null, status: 'ACTIVE' },
];

const sampleCustomRoles: CustomRole[] = [
  { id: 'cr_1', name: 'Auditor', description: 'Read-only auditor', permissions: ['catalog:read', 'audit:read'] },
];

describe('Web Admin Workflow & Security Integration Tests (FAUD-HIGH-02 / FAUD-HIGH-05 / FAUD-HIGH-06)', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('CatalogPage supports Product Edit Modal (with If-Match), Batch Creation Modal, and Archive confirmation', async () => {
    const reqSpy = vi.spyOn(apiClient, 'request').mockResolvedValue({});
    const onReload = vi.fn().mockResolvedValue(undefined);
    const onNotify = vi.fn();

    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <CatalogPage
          products={sampleProducts}
          categories={sampleCategories}
          units={sampleUnits}
          conversions={[]}
          packaging={[]}
          warehouses={[]}
          locations={sampleLocations}
          canWrite
          onReload={onReload}
          onNotify={onNotify}
        />,
      );
    });

    // Open Edit modal and submit PATCH with If-Match: '3'
    const editBtn = findButton(container, 'Edit');
    expect(editBtn).toBeTruthy();
    await act(async () => editBtn!.click());

    const dialog = container.querySelector('[role="dialog"]') as HTMLElement;
    expect(dialog.textContent).toContain('Edit Product — SKU-VIAL-001');
    const nameInput = dialog.querySelector('input[type="text"], input:not([type])') as HTMLInputElement;
    await act(async () => setNativeValue(nameInput, 'Cryo Reagent Vial Pro'));
    const saveForm = dialog.querySelector('form') as HTMLFormElement;
    await act(async () => {
      saveForm.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });

    expect(reqSpy).toHaveBeenCalledWith(
      'PATCH',
      '/products/prod_vial',
      expect.objectContaining({ name: 'Cryo Reagent Vial Pro' }),
      { 'If-Match': '3' },
    );

    // Open + New Batch modal and submit POST /batches
    const batchBtn = findButton(container, '+ New Batch');
    expect(batchBtn).toBeTruthy();
    await act(async () => batchBtn!.click());
    const batchDialog = container.querySelector('[role="dialog"]') as HTMLElement;
    const lotInput = batchDialog.querySelector('input[placeholder*="LOT-"]') as HTMLInputElement;
    await act(async () => setNativeValue(lotInput, 'LOT-2026-999'));
    await act(async () => {
      batchDialog.querySelector('form')!.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(reqSpy).toHaveBeenCalledWith(
      'POST',
      '/batches',
      expect.objectContaining({ productId: 'prod_vial', batchNumber: 'LOT-2026-999' }),
    );

    // Archive requires confirmation dialog (FAUD-MED-07)
    const archiveBtn = findButton(container, 'Archive');
    await act(async () => archiveBtn!.click());
    expect(container.textContent).toContain('Archive Product?');
    expect(reqSpy).toHaveBeenCalledTimes(2); // Not called yet until confirmed!
    const confirmArchiveBtn = findButton(container, 'Archive Product');
    await act(async () => confirmArchiveBtn!.click());
    expect(reqSpy).toHaveBeenCalledWith('PATCH', '/products/prod_vial', { status: 'ARCHIVED' }, { 'If-Match': '3' });

    await act(async () => root.unmount());
    container.remove();
  });

  it('InventoryOperationsPage enforces D08 archived write-lock, STAFF RBAC-03 restrictions, and Partial Reversal modal', async () => {
    const reqSpy = vi.spyOn(apiClient, 'request').mockResolvedValue({});
    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    // 1. Archived workspace locks ALL write buttons (D08)
    await act(async () => {
      root.render(
        <InventoryOperationsPage
          balances={sampleBalances}
          batches={sampleBatches}
          transactions={sampleTransactions}
          reservations={[]}
          transfers={[]}
          products={sampleProducts}
          locations={sampleLocations}
          role="OWNER"
          isArchived
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    expect(findButton(container, '+ Stock Movement')).toBeUndefined();
    expect(findButton(container, '+ Transfer')).toBeUndefined();
    expect(findButton(container, '+ Reserve (D06)')).toBeUndefined();

    // 2. Active workspace as STAFF: cannot Approve, Reject, or Reverse
    await act(async () => {
      root.render(
        <InventoryOperationsPage
          balances={sampleBalances}
          batches={sampleBatches}
          transactions={sampleTransactions}
          reservations={[]}
          transfers={[]}
          products={sampleProducts}
          locations={sampleLocations}
          role="STAFF"
          isArchived={false}
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    expect(findButton(container, '+ Stock Movement')).toBeTruthy();
    await act(async () => findButton(container, 'LEDGER')!.click());
    expect(findButton(container, 'Approve')).toBeUndefined();
    expect(findButton(container, 'Reverse')).toBeUndefined();

    // 3. Active workspace as MANAGER: Partial Reversal modal submits custom quantity + Disposal approval confirms first
    await act(async () => {
      root.render(
        <InventoryOperationsPage
          balances={sampleBalances}
          batches={sampleBatches}
          transactions={sampleTransactions}
          reservations={[]}
          transfers={[]}
          products={sampleProducts}
          locations={sampleLocations}
          role="MANAGER"
          isArchived={false}
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    const revBtn = findButton(container, 'Reverse');
    expect(revBtn).toBeTruthy();
    await act(async () => revBtn!.click());
    const revDialog = container.querySelector('[role="dialog"]') as HTMLElement;
    expect(revDialog.textContent).toContain('Partial / Full Compensating Reversal');
    const qtyInput = revDialog.querySelector('input[type="number"]') as HTMLInputElement;
    await act(async () => setNativeValue(qtyInput, '7.5'));
    await act(async () => {
      revDialog.querySelector('form')!.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(reqSpy).toHaveBeenCalledWith(
      'POST',
      '/inventory/reversals',
      expect.objectContaining({
        originalTransactionId: 'tx_in_1',
        reversalQuantityScaled: 7_500_000,
      }),
    );

    // Disposal approval requires GlassConfirmModal
    const approveBtn = findButton(container, 'Approve');
    await act(async () => approveBtn!.click());
    expect(container.textContent).toContain('Approve Disposal Request?');
    await act(async () => findButton(container, 'Approve & Deduct')!.click());
    expect(reqSpy).toHaveBeenCalledWith('POST', '/inventory/disposals/tx_disp_1/decision', { approve: true });

    await act(async () => root.unmount());
    container.remove();
  });

  it('AdminGovernancePage enforces OWNER-only RBAC-01 & OPEN-WS-07, Member Role Edit Modal, allowlist checkboxes, and revoke confirmation', async () => {
    const reqSpy = vi.spyOn(apiClient, 'request').mockResolvedValue({});
    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    const adminWs: WorkspaceSummary = {
      id: 'ws_apex',
      name: 'Apex BioLabs',
      description: '',
      status: 'ACTIVE',
      version: 1,
      role: 'ADMIN',
    };

    // 1. ADMIN must NOT see Archive Workspace or + Custom Role
    await act(async () => {
      root.render(
        <AdminGovernancePage
          workspace={adminWs}
          members={sampleMembers}
          customRoles={sampleCustomRoles}
          auditLogs={[]}
          notifications={[]}
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    expect(findButton(container, 'Archive Workspace (RBAC-01)')).toBeUndefined();
    expect(findButton(container, '+ Custom Role')).toBeUndefined();
    expect(findButton(container, '+ Invite')).toBeTruthy();

    // 2. OWNER sees Archive Workspace & + Custom Role with allowlist checkboxes (no '*' or 'role:manage')
    const ownerWs: WorkspaceSummary = { ...adminWs, role: 'OWNER' };
    await act(async () => {
      root.render(
        <AdminGovernancePage
          workspace={ownerWs}
          members={sampleMembers}
          customRoles={sampleCustomRoles}
          auditLogs={[]}
          notifications={[]}
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    expect(findButton(container, 'Archive Workspace (RBAC-01)')).toBeTruthy();
    const customRoleBtn = findButton(container, '+ Custom Role');
    expect(customRoleBtn).toBeTruthy();
    await act(async () => customRoleBtn!.click());
    const roleDialog = container.querySelector('[role="dialog"]') as HTMLElement;
    expect(roleDialog.textContent).toContain('inventory:move');
    expect(roleDialog.textContent).not.toContain('role:manage');
    expect(roleDialog.textContent).not.toContain('workspace:archive');
    await act(async () => findButton(roleDialog, 'Close')!.click());

    // 3. Edit Member Role modal sends PATCH /workspaces/ws_apex/members/:id
    const editRoleBtns = Array.from(container.querySelectorAll('button')).filter(
      (b) => b.textContent?.trim() === 'Edit Role',
    );
    expect(editRoleBtns.length).toBeGreaterThan(0);
    await act(async () => editRoleBtns[1].click()); // Staff member
    const editDialog = container.querySelector('[role="dialog"]') as HTMLElement;
    const roleSelect = editDialog.querySelector('select') as HTMLSelectElement;
    await act(async () => setNativeValue(roleSelect, 'MANAGER'));
    await act(async () => {
      editDialog.querySelector('form')!.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
    });
    expect(reqSpy).toHaveBeenCalledWith('PATCH', '/workspaces/ws_apex/members/mem_staff', {
      role: 'MANAGER',
      customRoleId: null,
    });

    // 4. Revoke opens confirmation modal before PATCH
    const revokeBtns = Array.from(container.querySelectorAll('button')).filter(
      (b) => b.textContent?.trim() === 'Revoke',
    );
    await act(async () => revokeBtns[1].click());
    expect(container.textContent).toContain('Revoke Workspace Membership?');
    await act(async () => findButton(container, 'Revoke Membership')!.click());
    expect(reqSpy).toHaveBeenCalledWith('PATCH', '/workspaces/ws_apex/members/mem_staff', { status: 'REVOKED' });

    await act(async () => root.unmount());
    container.remove();
  });

  it('Renders polished empty states across InventoryOperationsPage and AdminGovernancePage when lists are empty', async () => {
    const container = document.createElement('div');
    document.body.appendChild(container);
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <InventoryOperationsPage
          balances={[]}
          batches={[]}
          transactions={[]}
          reservations={[]}
          transfers={[]}
          products={sampleProducts}
          locations={sampleLocations}
          role="OWNER"
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    expect(container.querySelector('.empty-state')?.textContent).toContain('No inventory balances recorded');

    await act(async () => findButton(container, 'TRANSFERS')!.click());
    expect(container.querySelector('.empty-state')?.textContent).toContain('No stock transfers created');

    await act(async () => findButton(container, 'RESERVATIONS')!.click());
    expect(container.querySelector('.empty-state')?.textContent).toContain('No active or historical reservations');

    const ownerWs: WorkspaceSummary = {
      id: 'ws_apex',
      name: 'Apex Cold-Chain',
      description: 'Primary warehouse',
      status: 'ACTIVE',
      version: 1,
      role: 'OWNER',
      custom_role_id: null,
    };
    await act(async () => {
      root.render(
        <AdminGovernancePage
          workspace={ownerWs}
          members={sampleMembers}
          customRoles={[]}
          auditLogs={[]}
          notifications={[]}
          onReload={vi.fn().mockResolvedValue(undefined)}
          onNotify={vi.fn()}
        />,
      );
    });
    const emptyEls = container.querySelectorAll('.empty-state');
    expect(emptyEls.length).toBeGreaterThanOrEqual(2);

    await act(async () => root.unmount());
    container.remove();
  });
});
