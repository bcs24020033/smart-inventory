import React, { useState } from 'react';
import { apiClient } from '../api/client';
import type {
  InventoryBalance,
  InventoryReservation,
  PhysicalBatch,
  Product,
  StockTransaction,
  StockTransfer,
  StorageLocation,
} from '../api/types';
import {
  GlassCard,
  GlassConfirmModal,
  GlassDialog,
  StatusChip,
  formatScaled,
} from '../components/GlassUI';

interface ConfirmState {
  title: string;
  message: string;
  confirmLabel: string;
  isDestructive?: boolean;
  onConfirm: () => Promise<void>;
}

export function InventoryOperationsPage({
  balances,
  batches,
  transactions,
  reservations,
  transfers,
  products,
  locations,
  role,
  isArchived = false,
  onReload,
  onNotify,
  onExportCsv,
}: {
  balances: InventoryBalance[];
  batches: PhysicalBatch[];
  transactions: StockTransaction[];
  reservations: InventoryReservation[];
  transfers: StockTransfer[];
  products: Product[];
  locations: StorageLocation[];
  role: string;
  isArchived?: boolean;
  onReload: () => Promise<void>;
  onNotify: (msg: string, isError?: boolean) => void;
  onExportCsv?: (type: 'balances' | 'transactions' | 'audit') => void | Promise<void>;
}) {
  const [subTab, setSubTab] = useState<'balances' | 'ledger' | 'transfers' | 'reservations' | 'batches'>('balances');
  const [balanceSearch, setBalanceSearch] = useState('');
  const [ledgerSearch, setLedgerSearch] = useState('');
  const [ledgerTypeFilter, setLedgerTypeFilter] = useState<string>('ALL');
  const [showMoveModal, setShowMoveModal] = useState(false);
  const [showTransferModal, setShowTransferModal] = useState(false);
  const [showReserveModal, setShowReserveModal] = useState(false);
  const [showBatchModal, setShowBatchModal] = useState(false);
  const [confirmState, setConfirmState] = useState<ConfirmState | null>(null);

  // Partial Reversal Modal state (FAUD-HIGH-05 / D07)
  const [reversalTarget, setReversalTarget] = useState<StockTransaction | null>(null);
  const [reversalQty, setReversalQty] = useState('');
  const [reversalReason, setReversalReason] = useState('Admin ledger reversal');

  // RBAC-02 / RBAC-03 / D08 enforcement (FAUD-HIGH-02 & FAUD-HIGH-05)
  const canOperate = !isArchived;
  const canApprove = !isArchived && ['OWNER', 'ADMIN', 'MANAGER'].includes(role);

  // Movement form
  const [mvType, setMvType] = useState<'STOCK_IN' | 'STOCK_OUT' | 'ADJUSTMENT' | 'DISPOSAL'>('STOCK_IN');
  const [mvProdId, setMvProdId] = useState(products[0]?.id || '');
  const [mvLocId, setMvLocId] = useState(locations[0]?.id || '');
  const [mvBatchId, setMvBatchId] = useState('');
  const [mvQty, setMvQty] = useState('5');
  const [mvNotes, setMvNotes] = useState('');

  // Transfer form
  const [trProdId, setTrProdId] = useState(products[0]?.id || '');
  const [trSrcId, setTrSrcId] = useState(locations[0]?.id || '');
  const [trDstId, setTrDstId] = useState(locations[1]?.id || locations[0]?.id || '');
  const [trBatchId, setTrBatchId] = useState('');
  const [trQty, setTrQty] = useState('5');

  // Reservation form
  const [resProdId, setResProdId] = useState(products[0]?.id || '');
  const [resLocId, setResLocId] = useState(locations[0]?.id || '');
  const [resBatchId, setResBatchId] = useState('');
  const [resQty, setResQty] = useState('2');
  const [resReason, setResReason] = useState('Order staging');

  // Batch creation form
  const batchedProducts = products.filter((p) => p.batch_tracking_enabled === 1 && p.status === 'ACTIVE');
  const [newBatchProdId, setNewBatchProdId] = useState(batchedProducts[0]?.id || '');
  const [newBatchNumber, setNewBatchNumber] = useState('');
  const [newBatchExpiry, setNewBatchExpiry] = useState('');

  function firstBatchFor(productId: string): string {
    return batches.find((b) => b.product_id === productId)?.id || '';
  }

  async function handlePostMovement(e: React.FormEvent) {
    e.preventDefault();
    if (!canOperate) return;
    try {
      const pid = mvProdId || products[0]?.id;
      const prod = products.find((p) => p.id === pid);
      await apiClient.request('POST', '/inventory/movements', {
        transactionType: mvType,
        productId: pid,
        locationId: mvLocId || locations[0]?.id,
        physicalBatchId: prod?.batch_tracking_enabled ? (mvBatchId || firstBatchFor(pid)) : null,
        quantityScaled: Math.round(Number(mvQty) * 1_000_000),
        reasonCode: mvType,
        notes: mvNotes,
      });
      setShowMoveModal(false);
      await onReload();
      onNotify(`Posted ${mvType} movement.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleDisposalDecision(txId: string, approve: boolean) {
    try {
      await apiClient.request('POST', `/inventory/disposals/${txId}/decision`, { approve });
      await onReload();
      onNotify(approve ? 'Disposal approved and posted.' : 'Disposal rejected.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  function openPartialReversalModal(tx: StockTransaction) {
    const remaining = tx.original_quantity_scaled - (tx.reversed_quantity_scaled || 0);
    setReversalTarget(tx);
    setReversalQty(formatScaled(remaining));
    setReversalReason('Admin ledger reversal');
  }

  async function handleSubmitReversal(e: React.FormEvent) {
    e.preventDefault();
    if (!reversalTarget) return;
    const remaining = reversalTarget.original_quantity_scaled - (reversalTarget.reversed_quantity_scaled || 0);
    const requestedScaled = Math.round(Number(reversalQty) * 1_000_000);
    if (!Number.isFinite(requestedScaled) || requestedScaled <= 0 || requestedScaled > remaining) {
      onNotify(`Reversal quantity must be > 0 and <= ${formatScaled(remaining, reversalTarget.unit_code)}.`, true);
      return;
    }
    try {
      await apiClient.request('POST', '/inventory/reversals', {
        originalTransactionId: reversalTarget.id,
        reversalQuantityScaled: requestedScaled,
        reason: reversalReason.trim() || 'Admin ledger reversal',
      });
      setReversalTarget(null);
      await onReload();
      onNotify(`Reversed ${formatScaled(requestedScaled, reversalTarget.unit_code)} of ${reversalTarget.id}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleQuarantineToggle(b: PhysicalBatch) {
    try {
      await apiClient.request('PATCH', `/batches/${b.id}/quarantine`, {
        isQuarantined: !b.is_quarantined,
        reason: b.is_quarantined ? null : 'QA inspection hold',
      });
      await onReload();
      onNotify(b.is_quarantined ? `Released batch ${b.batch_number}.` : `Quarantined batch ${b.batch_number}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateBatch(e: React.FormEvent) {
    e.preventDefault();
    try {
      const pid = newBatchProdId || batchedProducts[0]?.id;
      if (!pid) {
        onNotify('No batch-tracked product selected.', true);
        return;
      }
      await apiClient.request('POST', '/batches', {
        productId: pid,
        batchNumber: newBatchNumber.trim(),
        expiryDate: newBatchExpiry || null,
      });
      setShowBatchModal(false);
      setNewBatchNumber('');
      setNewBatchExpiry('');
      await onReload();
      onNotify('Physical batch created.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateTransfer(e: React.FormEvent) {
    e.preventDefault();
    if (!canOperate) return;
    try {
      const pid = trProdId || products[0]?.id;
      const prod = products.find((p) => p.id === pid);
      await apiClient.request('POST', '/transfers', {
        productId: pid,
        physicalBatchId: prod?.batch_tracking_enabled ? (trBatchId || firstBatchFor(pid)) : null,
        sourceLocationId: trSrcId || locations[0]?.id,
        destinationLocationId: trDstId || locations[1]?.id,
        requestedQuantityScaled: Math.round(Number(trQty) * 1_000_000),
      });
      setShowTransferModal(false);
      await onReload();
      onNotify('Transfer request created.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleTransferAction(tr: StockTransfer, action: 'ship' | 'receive' | 'approve-variance') {
    try {
      if (action === 'ship') {
        const rem = tr.requested_quantity_scaled - tr.shipped_quantity_scaled;
        await apiClient.request('POST', `/transfers/${tr.id}/ship`, { shipQuantityScaled: rem });
      } else if (action === 'receive') {
        const inTransit = tr.shipped_quantity_scaled - tr.received_quantity_scaled - tr.variance_quantity_scaled;
        await apiClient.request('POST', `/transfers/${tr.id}/receive`, { receiveQuantityScaled: inTransit });
      } else {
        await apiClient.request('POST', `/transfers/${tr.id}/approve-variance`, { notes: 'Approved via Web Admin' });
      }
      await onReload();
      onNotify(`Transfer ${tr.id}: ${action} completed.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateReservation(e: React.FormEvent) {
    e.preventDefault();
    if (!canOperate) return;
    try {
      const pid = resProdId || products[0]?.id;
      const prod = products.find((p) => p.id === pid);
      await apiClient.request('POST', '/inventory/reservations', {
        productId: pid,
        locationId: resLocId || locations[0]?.id,
        physicalBatchId: prod?.batch_tracking_enabled ? (resBatchId || firstBatchFor(pid)) : null,
        quantityScaled: Math.round(Number(resQty) * 1_000_000),
        reason: resReason,
      });
      setShowReserveModal(false);
      await onReload();
      onNotify('5-minute stock reservation lease created (D06).');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleReleaseReservation(id: string) {
    try {
      await apiClient.request('POST', `/inventory/reservations/${id}/release`, {});
      await onReload();
      onNotify('Reservation released.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  const filteredBalances = balances.filter((b) => {
    const q = balanceSearch.trim().toLowerCase();
    if (!q) return true;
    return (
      b.product_name.toLowerCase().includes(q) ||
      b.sku.toLowerCase().includes(q) ||
      b.location_code.toLowerCase().includes(q) ||
      (b.batch_number || '').toLowerCase().includes(q)
    );
  });

  const filteredTransactions = transactions.filter((tx) => {
    if (ledgerTypeFilter !== 'ALL' && tx.transaction_type !== ledgerTypeFilter) return false;
    const q = ledgerSearch.trim().toLowerCase();
    if (!q) return true;
    return (
      tx.product_name.toLowerCase().includes(q) ||
      tx.location_code.toLowerCase().includes(q) ||
      tx.transaction_type.toLowerCase().includes(q) ||
      (tx.batch_number || '').toLowerCase().includes(q) ||
      (tx.created_by_name || '').toLowerCase().includes(q)
    );
  });

  function openMoveModal() {
    if (!mvProdId && products[0]) setMvProdId(products[0].id);
    if (!mvLocId && locations[0]) setMvLocId(locations[0].id);
    setShowMoveModal(true);
  }

  function openTransferModal() {
    if (!trProdId && products[0]) setTrProdId(products[0].id);
    if (!trSrcId && locations[0]) setTrSrcId(locations[0].id);
    if (!trDstId && (locations[1] || locations[0])) setTrDstId((locations[1] || locations[0]).id);
    setShowTransferModal(true);
  }

  function openReserveModal() {
    if (!resProdId && products[0]) setResProdId(products[0].id);
    if (!resLocId && locations[0]) setResLocId(locations[0].id);
    setShowReserveModal(true);
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', flexWrap: 'wrap', gap: 10 }}>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          {(['balances', 'ledger', 'transfers', 'reservations', 'batches'] as const).map((t) => (
            <button key={t} type="button" className={`glass-btn ${subTab === t ? 'primary' : ''}`} onClick={() => setSubTab(t)}>
              {t.toUpperCase()}
            </button>
          ))}
        </div>
        {canOperate && (
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <button type="button" className="glass-btn" onClick={openReserveModal}>+ Reserve (D06)</button>
            <button type="button" className="glass-btn" onClick={openTransferModal}>+ Transfer</button>
            <button type="button" className="glass-btn primary" onClick={openMoveModal}>+ Stock Movement</button>
          </div>
        )}
      </div>

      {subTab === 'balances' && (
        <GlassCard
          title="Unified Inventory Balances (Group A)"
          subtitle="On-Hand, Reserved (D06), and Available stock across all locations"
          actions={
            onExportCsv ? (
              <button type="button" className="glass-btn" onClick={() => void onExportCsv('balances')}>
                Export CSV
              </button>
            ) : undefined
          }
        >
          {balances.length > 0 && (
            <div style={{ marginBottom: 12 }}>
              <input
                type="search"
                className="glass-input"
                aria-label="Filter balances"
                placeholder="Filter by SKU, product, location, or batch..."
                value={balanceSearch}
                onChange={(e) => setBalanceSearch(e.target.value)}
              />
            </div>
          )}
          {balances.length === 0 ? (
            <p className="empty-state">No inventory balances recorded in this workspace yet. Post a Stock In movement to initialize stock.</p>
          ) : filteredBalances.length === 0 ? (
            <p className="empty-state">No balance rows match &ldquo;{balanceSearch}&rdquo;.</p>
          ) : (
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead>
                  <tr><th>Product</th><th>Location</th><th>Batch</th><th>On Hand</th><th>Reserved</th><th>Available</th><th>Status</th></tr>
                </thead>
                <tbody>
                  {filteredBalances.map((b) => (
                    <tr key={b.id}>
                      <td><strong>{b.product_name}</strong><div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>{b.sku}</div></td>
                      <td><code>{b.location_code}</code> — {b.location_name}</td>
                      <td>{b.batch_number ? <code>{b.batch_number}</code> : <span style={{ color: 'var(--text-muted)' }}>Non-batched</span>}</td>
                      <td>{formatScaled(b.on_hand_quantity_scaled, b.base_unit_code)}</td>
                      <td>{formatScaled(b.reserved_quantity_scaled, b.base_unit_code)}</td>
                      <td><strong>{formatScaled(b.available_quantity_scaled, b.base_unit_code)}</strong></td>
                      <td>{b.is_quarantined ? <StatusChip label="QUARANTINED" tone="danger" /> : <StatusChip label="READY" tone="success" />}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </GlassCard>
      )}

      {subTab === 'ledger' && (
        <GlassCard
          title="Immutable Stock Ledger & Approvals"
          subtitle="Supports RBAC-02 disposal approval and D07 partial/full compensating reversals"
          actions={
            onExportCsv ? (
              <button type="button" className="glass-btn" onClick={() => void onExportCsv('transactions')}>
                Export CSV
              </button>
            ) : undefined
          }
        >
          {transactions.length > 0 && (
            <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', marginBottom: 12 }}>
              <input
                type="search"
                className="glass-input"
                style={{ flex: '1 1 220px' }}
                aria-label="Filter ledger"
                placeholder="Search ledger by product, location, batch, or user..."
                value={ledgerSearch}
                onChange={(e) => setLedgerSearch(e.target.value)}
              />
              <select
                className="glass-select"
                style={{ width: 'auto', minWidth: 170 }}
                aria-label="Filter transaction type"
                value={ledgerTypeFilter}
                onChange={(e) => setLedgerTypeFilter(e.target.value)}
              >
                <option value="ALL">All Types</option>
                <option value="STOCK_IN">STOCK_IN</option>
                <option value="STOCK_OUT">STOCK_OUT</option>
                <option value="ADJUSTMENT">ADJUSTMENT</option>
                <option value="DISPOSAL">DISPOSAL</option>
                <option value="REVERSAL">REVERSAL</option>
                <option value="TRANSFER_OUT">TRANSFER_OUT</option>
                <option value="TRANSFER_IN">TRANSFER_IN</option>
              </select>
            </div>
          )}
          {transactions.length === 0 ? (
            <p className="empty-state">No stock transactions have been posted in this workspace yet.</p>
          ) : filteredTransactions.length === 0 ? (
            <p className="empty-state">No transactions match the active filter.</p>
          ) : (
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead>
                  <tr><th>Type</th><th>Status</th><th>Product</th><th>Location</th><th>Delta</th><th>By</th><th>Actions</th></tr>
                </thead>
                <tbody>
                  {filteredTransactions.map((tx) => {
                    const reversible =
                      canApprove &&
                      tx.status === 'POSTED' &&
                      !['REVERSAL', 'TRANSFER_OUT', 'TRANSFER_IN', 'TRANSFER_VARIANCE'].includes(tx.transaction_type) &&
                      tx.original_quantity_scaled > (tx.reversed_quantity_scaled || 0);
                    return (
                      <tr key={tx.id}>
                        <td><StatusChip label={tx.transaction_type} tone={tx.quantity_delta_scaled >= 0 ? 'success' : 'warning'} /></td>
                        <td><StatusChip label={tx.status} tone={tx.status === 'POSTED' ? 'info' : tx.status === 'PENDING_APPROVAL' ? 'danger' : 'warning'} /></td>
                        <td>{tx.product_name} {tx.batch_number ? `(${tx.batch_number})` : ''}</td>
                        <td><code>{tx.location_code}</code></td>
                        <td><strong>{tx.quantity_delta_scaled >= 0 ? '+' : ''}{formatScaled(tx.quantity_delta_scaled, tx.unit_code)}</strong></td>
                        <td>{tx.created_by_name || '—'}</td>
                        <td style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          {tx.status === 'PENDING_APPROVAL' && canApprove && (
                            <>
                              <button
                                type="button"
                                className="glass-btn primary"
                                onClick={() =>
                                  setConfirmState({
                                    title: 'Approve Disposal Request?',
                                    message: `Approve disposal of ${formatScaled(tx.original_quantity_scaled, tx.unit_code)} of ${tx.product_name}? Stock will be deducted immediately.`,
                                    confirmLabel: 'Approve & Deduct',
                                    isDestructive: true,
                                    onConfirm: () => handleDisposalDecision(tx.id, true),
                                  })
                                }
                              >
                                Approve
                              </button>
                              <button
                                type="button"
                                className="glass-btn danger"
                                onClick={() =>
                                  setConfirmState({
                                    title: 'Reject Disposal Request?',
                                    message: `Reject disposal request for ${tx.product_name}? On-hand stock will remain unchanged.`,
                                    confirmLabel: 'Reject Request',
                                    isDestructive: true,
                                    onConfirm: () => handleDisposalDecision(tx.id, false),
                                  })
                                }
                              >
                                Reject
                              </button>
                            </>
                          )}
                          {reversible && (
                            <button type="button" className="glass-btn" onClick={() => openPartialReversalModal(tx)}>
                              Reverse
                            </button>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </GlassCard>
      )}

      {subTab === 'transfers' && (
        <GlassCard title="Multi-Event Stock Transfers (D19 / D20)">
          {transfers.length === 0 ? (
            <p className="empty-state">No stock transfers created yet. Use &ldquo;+ Transfer&rdquo; to move stock between locations.</p>
          ) : (
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead>
                  <tr><th>Product</th><th>Route</th><th>Requested / Shipped / Received</th><th>Status</th><th>Actions</th></tr>
                </thead>
                <tbody>
                  {transfers.map((tr) => (
                    <tr key={tr.id}>
                      <td><strong>{tr.product_name}</strong> {tr.batch_number ? `(${tr.batch_number})` : ''}</td>
                      <td><code>{tr.source_location_code}</code> → <code>{tr.destination_location_code}</code></td>
                      <td>{formatScaled(tr.requested_quantity_scaled)} / {formatScaled(tr.shipped_quantity_scaled)} / {formatScaled(tr.received_quantity_scaled)}</td>
                      <td><StatusChip label={tr.status} tone={tr.status === 'COMPLETED' ? 'success' : tr.status === 'VARIANCE_PENDING_APPROVAL' ? 'danger' : 'info'} /></td>
                      <td style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                        {canOperate && ['REQUESTED', 'PARTIALLY_SHIPPED'].includes(tr.status) && (
                          <button type="button" className="glass-btn primary" onClick={() => handleTransferAction(tr, 'ship')}>Ship</button>
                        )}
                        {canOperate && ['PARTIALLY_SHIPPED', 'IN_TRANSIT', 'PARTIALLY_RECEIVED'].includes(tr.status) &&
                          tr.shipped_quantity_scaled > tr.received_quantity_scaled + tr.variance_quantity_scaled && (
                            <button type="button" className="glass-btn primary" onClick={() => handleTransferAction(tr, 'receive')}>Receive</button>
                          )}
                        {tr.status === 'VARIANCE_PENDING_APPROVAL' && canApprove && (
                          <button
                            type="button"
                            className="glass-btn danger"
                            onClick={() =>
                              setConfirmState({
                                title: 'Approve Transfer Variance (D20)?',
                                message: `Approve variance of ${formatScaled(tr.variance_quantity_scaled)} on transfer ${tr.id}? An immutable TRANSFER_VARIANCE ledger entry will be posted.`,
                                confirmLabel: 'Approve Variance',
                                isDestructive: true,
                                onConfirm: () => handleTransferAction(tr, 'approve-variance'),
                              })
                            }
                          >
                            Approve Variance
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </GlassCard>
      )}

      {subTab === 'reservations' && (
        <GlassCard title="Inventory Reservations (D06 5-Minute Lease)">
          {reservations.length === 0 ? (
            <p className="empty-state">No active or historical reservations in this workspace.</p>
          ) : (
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead><tr><th>Product</th><th>Location</th><th>Quantity</th><th>Status</th><th>Expires At</th><th>Action</th></tr></thead>
                <tbody>
                  {reservations.map((r) => (
                    <tr key={r.id}>
                      <td>{r.product_name}</td>
                      <td><code>{r.location_code}</code></td>
                      <td>{formatScaled(r.quantity_scaled)}</td>
                      <td><StatusChip label={r.status} tone={r.status === 'ACTIVE' ? 'info' : 'warning'} /></td>
                      <td>{new Date(r.expires_at).toLocaleTimeString()}</td>
                      <td>
                        {canOperate && r.status === 'ACTIVE' && (
                          <button
                            type="button"
                            className="glass-btn"
                            onClick={() =>
                              setConfirmState({
                                title: 'Release Stock Reservation?',
                                message: `Release reserved ${formatScaled(r.quantity_scaled)} of ${r.product_name} back to available inventory?`,
                                confirmLabel: 'Release Reservation',
                                onConfirm: () => handleReleaseReservation(r.id),
                              })
                            }
                          >
                            Release
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </GlassCard>
      )}

      {subTab === 'batches' && (
        <GlassCard
          title="Physical Batches & Quality Quarantine (D05)"
          actions={
            canApprove && batchedProducts.length > 0 ? (
              <button type="button" className="glass-btn primary" onClick={() => setShowBatchModal(true)}>
                + New Batch
              </button>
            ) : undefined
          }
        >
          <div className="glass-table-wrap">
            <table className="glass-table">
              <thead><tr><th>Batch Number</th><th>Product</th><th>Expiry</th><th>Status</th><th>Action</th></tr></thead>
              <tbody>
                {batches.map((b) => {
                  const prod = products.find((p) => p.id === b.product_id);
                  return (
                    <tr key={b.id}>
                      <td><code>{b.batch_number}</code></td>
                      <td>{prod?.name || b.product_id}</td>
                      <td>{b.expiry_date || '—'}</td>
                      <td>{b.is_quarantined ? <StatusChip label={`QUARANTINED: ${b.quarantine_reason || ''}`} tone="danger" /> : <StatusChip label="ACTIVE" tone="success" />}</td>
                      <td>
                        {canApprove && (
                          <button
                            type="button"
                            className="glass-btn"
                            onClick={() =>
                              setConfirmState({
                                title: b.is_quarantined ? 'Release Batch Hold?' : 'Quarantine Physical Batch?',
                                message: b.is_quarantined
                                  ? `Release batch ${b.batch_number} from quality quarantine?`
                                  : `Quarantine batch ${b.batch_number}? This blocks stock-in, stock-out, upward adjustments, and transfers.`,
                                confirmLabel: b.is_quarantined ? 'Release Hold' : 'Quarantine Batch',
                                isDestructive: !b.is_quarantined,
                                onConfirm: () => handleQuarantineToggle(b),
                              })
                            }
                          >
                            {b.is_quarantined ? 'Release Hold' : 'Quarantine'}
                          </button>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </GlassCard>
      )}

      <GlassDialog open={showMoveModal} title="Post Stock Movement" onClose={() => setShowMoveModal(false)}>
        <form onSubmit={handlePostMovement} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Type
            <select className="glass-select" value={mvType} onChange={(e) => setMvType(e.target.value as typeof mvType)}>
              <option value="STOCK_IN">STOCK_IN</option>
              <option value="STOCK_OUT">STOCK_OUT</option>
              <option value="ADJUSTMENT">ADJUSTMENT</option>
              <option value="DISPOSAL">DISPOSAL</option>
            </select>
          </label>
          <label className="field-label">
            Product
            <select
              className="glass-select"
              value={mvProdId || products[0]?.id || ''}
              onChange={(e) => {
                const nextId = e.target.value;
                setMvProdId(nextId);
                setMvBatchId(firstBatchFor(nextId));
              }}
            >
              {products.filter((p) => p.status === 'ACTIVE').map((p) => <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>)}
            </select>
          </label>
          <label className="field-label">
            Location
            <select className="glass-select" value={mvLocId || locations[0]?.id || ''} onChange={(e) => setMvLocId(e.target.value)}>
              {locations.map((l) => <option key={l.id} value={l.id}>{l.code} — {l.name}</option>)}
            </select>
          </label>
          {products.find((p) => p.id === (mvProdId || products[0]?.id))?.batch_tracking_enabled ? (
            <label className="field-label">
              Batch
              <select className="glass-select" value={mvBatchId} onChange={(e) => setMvBatchId(e.target.value)}>
                {batches.filter((b) => b.product_id === (mvProdId || products[0]?.id)).map((b) => (
                  <option key={b.id} value={b.id}>{b.batch_number} {b.is_quarantined ? '(QUARANTINED)' : ''}</option>
                ))}
              </select>
            </label>
          ) : null}
          <label className="field-label">Quantity (base unit)<input type="number" step="0.000001" className="glass-input" value={mvQty} onChange={(e) => setMvQty(e.target.value)} required /></label>
          <label className="field-label">Notes<input className="glass-input" value={mvNotes} onChange={(e) => setMvNotes(e.target.value)} /></label>
          <button type="submit" className="glass-btn primary">Submit Movement</button>
        </form>
      </GlassDialog>

      <GlassDialog
        open={reversalTarget !== null}
        title="Partial / Full Compensating Reversal (D07)"
        onClose={() => setReversalTarget(null)}
      >
        {reversalTarget && (
          <form onSubmit={handleSubmitReversal} style={{ display: 'grid', gap: 12 }}>
            <div style={{ fontSize: '0.84rem', color: 'var(--text-muted)' }}>
              Original: <strong>{formatScaled(reversalTarget.original_quantity_scaled, reversalTarget.unit_code)}</strong> • Remaining reversible:{' '}
              <strong>
                {formatScaled(
                  reversalTarget.original_quantity_scaled - (reversalTarget.reversed_quantity_scaled || 0),
                  reversalTarget.unit_code,
                )}
              </strong>
            </div>
            <label className="field-label">
              Quantity to Reverse ({reversalTarget.unit_code})
              <input
                type="number"
                step="0.000001"
                min="0.000001"
                className="glass-input"
                value={reversalQty}
                onChange={(e) => setReversalQty(e.target.value)}
                required
              />
            </label>
            <label className="field-label">
              Reversal Reason
              <input
                className="glass-input"
                value={reversalReason}
                onChange={(e) => setReversalReason(e.target.value)}
                required
              />
            </label>
            <button type="submit" className="glass-btn danger">Post Reversal</button>
          </form>
        )}
      </GlassDialog>

      <GlassDialog open={showTransferModal} title="Create Stock Transfer" onClose={() => setShowTransferModal(false)}>
        <form onSubmit={handleCreateTransfer} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Product
            <select
              className="glass-select"
              value={trProdId || products[0]?.id || ''}
              onChange={(e) => {
                const nextId = e.target.value;
                setTrProdId(nextId);
                setTrBatchId(firstBatchFor(nextId));
              }}
            >
              {products.filter((p) => p.status === 'ACTIVE').map((p) => <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>)}
            </select>
          </label>
          <div className="form-grid">
            <label className="field-label">
              From
              <select className="glass-select" value={trSrcId || locations[0]?.id || ''} onChange={(e) => setTrSrcId(e.target.value)}>
                {locations.map((l) => <option key={l.id} value={l.id}>{l.code}</option>)}
              </select>
            </label>
            <label className="field-label">
              To
              <select className="glass-select" value={trDstId || locations[1]?.id || ''} onChange={(e) => setTrDstId(e.target.value)}>
                {locations.map((l) => <option key={l.id} value={l.id}>{l.code}</option>)}
              </select>
            </label>
          </div>
          {products.find((p) => p.id === (trProdId || products[0]?.id))?.batch_tracking_enabled ? (
            <label className="field-label">
              Batch
              <select className="glass-select" value={trBatchId} onChange={(e) => setTrBatchId(e.target.value)}>
                {batches.filter((b) => b.product_id === (trProdId || products[0]?.id)).map((b) => (
                  <option key={b.id} value={b.id}>{b.batch_number}</option>
                ))}
              </select>
            </label>
          ) : null}
          <label className="field-label">Quantity<input type="number" step="0.000001" className="glass-input" value={trQty} onChange={(e) => setTrQty(e.target.value)} required /></label>
          <button type="submit" className="glass-btn primary">Request Transfer</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showReserveModal} title="Create 5-Minute Reservation (D06)" onClose={() => setShowReserveModal(false)}>
        <form onSubmit={handleCreateReservation} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Product
            <select
              className="glass-select"
              value={resProdId || products[0]?.id || ''}
              onChange={(e) => {
                const nextId = e.target.value;
                setResProdId(nextId);
                setResBatchId(firstBatchFor(nextId));
              }}
            >
              {products.filter((p) => p.status === 'ACTIVE').map((p) => <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>)}
            </select>
          </label>
          <label className="field-label">
            Location
            <select className="glass-select" value={resLocId || locations[0]?.id || ''} onChange={(e) => setResLocId(e.target.value)}>
              {locations.map((l) => <option key={l.id} value={l.id}>{l.code}</option>)}
            </select>
          </label>
          {products.find((p) => p.id === (resProdId || products[0]?.id))?.batch_tracking_enabled ? (
            <label className="field-label">
              Batch
              <select className="glass-select" value={resBatchId} onChange={(e) => setResBatchId(e.target.value)}>
                {batches.filter((b) => b.product_id === (resProdId || products[0]?.id)).map((b) => (
                  <option key={b.id} value={b.id}>{b.batch_number}</option>
                ))}
              </select>
            </label>
          ) : null}
          <label className="field-label">Quantity<input type="number" step="0.000001" className="glass-input" value={resQty} onChange={(e) => setResQty(e.target.value)} required /></label>
          <label className="field-label">Reason<input className="glass-input" value={resReason} onChange={(e) => setResReason(e.target.value)} /></label>
          <button type="submit" className="glass-btn primary">Reserve Stock</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showBatchModal} title="Create Physical Batch (D05)" onClose={() => setShowBatchModal(false)}>
        <form onSubmit={handleCreateBatch} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Batch-Tracked Product
            <select
              className="glass-select"
              value={newBatchProdId || batchedProducts[0]?.id || ''}
              onChange={(e) => setNewBatchProdId(e.target.value)}
            >
              {batchedProducts.map((p) => (
                <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>
              ))}
            </select>
          </label>
          <label className="field-label">
            Batch / Lot Number
            <input className="glass-input" value={newBatchNumber} onChange={(e) => setNewBatchNumber(e.target.value)} required />
          </label>
          <label className="field-label">
            Expiry Date (Optional)
            <input type="date" className="glass-input" value={newBatchExpiry} onChange={(e) => setNewBatchExpiry(e.target.value)} />
          </label>
          <button type="submit" className="glass-btn primary">Create Batch</button>
        </form>
      </GlassDialog>

      <GlassConfirmModal
        open={confirmState !== null}
        title={confirmState?.title || ''}
        message={confirmState?.message || ''}
        confirmLabel={confirmState?.confirmLabel || 'Confirm'}
        isDestructive={confirmState?.isDestructive}
        onCancel={() => setConfirmState(null)}
        onConfirm={() => {
          const action = confirmState?.onConfirm;
          setConfirmState(null);
          if (action) void action();
        }}
      />
    </div>
  );
}
