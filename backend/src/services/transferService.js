import { DomainError, validateFractionalPolicy } from '../domain/quantityMath.js';
import { generateId } from '../security/crypto.js';
import { recordAudit, createNotification } from '../security/rbac.js';
import { cloneRow } from '../db/connection.js';
import { sweepExpiredReservations, getOrCreateBalance } from './inventoryService.js';

export function createTransfer(db, ctx, payload) {
  const { productId, physicalBatchId, sourceLocationId, destinationLocationId, requestedQuantityScaled, notes } = payload;
  const qty = Number(requestedQuantityScaled);
  if (!productId || !sourceLocationId || !destinationLocationId || !Number.isSafeInteger(qty) || qty <= 0) {
    throw new DomainError(422, 'INVALID_TRANSFER', 'productId, sourceLocationId, destinationLocationId, and positive requestedQuantityScaled required.');
  }
  if (sourceLocationId === destinationLocationId) {
    throw new DomainError(422, 'SAME_LOCATION', 'Source and destination locations must be distinct (OPEN-TR-01).');
  }
  const product = cloneRow(
    db.prepare('SELECT * FROM products WHERE id = ? AND workspace_id = ?').get(productId, ctx.workspace.id),
  );
  if (!product || product.status === 'ARCHIVED') {
    throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Active product not found in this workspace.');
  }
  const srcLoc = cloneRow(db.prepare('SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ?').get(sourceLocationId, ctx.workspace.id));
  const dstLoc = cloneRow(db.prepare('SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ?').get(destinationLocationId, ctx.workspace.id));
  if (!srcLoc || !dstLoc) {
    throw new DomainError(404, 'LOCATION_NOT_FOUND', 'Source or destination location not found in this workspace.');
  }
  let batch = null;
  if (product.batch_tracking_enabled) {
    if (!physicalBatchId) {
      throw new DomainError(422, 'BATCH_REQUIRED', 'Batch-tracked product transfer requires physicalBatchId (Group A).');
    }
    batch = cloneRow(
      db.prepare('SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?').get(physicalBatchId, ctx.workspace.id, product.id),
    );
    if (!batch) throw new DomainError(404, 'BATCH_NOT_FOUND', 'Batch not found for product.');
    if (batch.is_quarantined) {
      throw new DomainError(422, 'BATCH_QUARANTINED', 'Quarantined batch cannot be transferred (D05).');
    }
  } else if (physicalBatchId) {
    throw new DomainError(422, 'BATCH_FORBIDDEN', 'Non-batch-tracked product cannot specify physicalBatchId.');
  }

  validateFractionalPolicy({
    scaledQuantity: qty,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  const id =
    typeof payload.id === 'string' && payload.id.trim().length >= 4
      ? payload.id.trim()
      : generateId('tr');
  const now = new Date().toISOString();
  db.prepare(`
    INSERT INTO stock_transfers (
      id, workspace_id, product_id, physical_batch_id,
      source_location_id, destination_location_id,
      requested_quantity_scaled, shipped_quantity_scaled, received_quantity_scaled,
      variance_quantity_scaled, status, notes, variance_reason,
      created_by_user_id, approved_by_user_id, version, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, 0, 0, 0, 'REQUESTED', ?, NULL, ?, NULL, 1, ?, ?)
  `).run(id, ctx.workspace.id, product.id, batch?.id || null, srcLoc.id, dstLoc.id, qty, String(notes || ''), ctx.user.id, now, now);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSFER_REQUESTED',
    entityType: 'stock_transfer',
    entityId: id,
    summary: `Requested transfer of ${qty / 1_000_000} ${product.sku} from ${srcLoc.code} to ${dstLoc.code}.`,
  });

  return { transfer: cloneRow(db.prepare('SELECT * FROM stock_transfers WHERE id = ?').get(id)) };
}

export function shipTransfer(db, ctx, transferId, shipQuantityScaled) {
  sweepExpiredReservations(db, ctx.workspace.id);
  const tr = cloneRow(
    db.prepare('SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?').get(transferId, ctx.workspace.id),
  );
  if (!tr) throw new DomainError(404, 'TRANSFER_NOT_FOUND', 'Transfer not found.');
  if (!['REQUESTED', 'PARTIALLY_SHIPPED', 'PARTIALLY_RECEIVED'].includes(tr.status)) {
    throw new DomainError(409, 'INVALID_TRANSFER_STATE', `Cannot ship transfer in status ${tr.status}.`);
  }

  const qty = Number(shipQuantityScaled);
  if (!Number.isSafeInteger(qty) || qty <= 0) {
    throw new DomainError(422, 'INVALID_QUANTITY', 'shipQuantityScaled must be positive.');
  }
  const remainingToShip = tr.requested_quantity_scaled - tr.shipped_quantity_scaled;
  if (qty > remainingToShip) {
    throw new DomainError(409, 'EXCEEDS_REQUESTED_QUANTITY', `Ship quantity (${qty}) exceeds remaining requested (${remainingToShip}).`);
  }

  const product = cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(tr.product_id));
  // FAUD-MED-02 / D05: Re-check batch quarantine status at shipment time
  if (tr.physical_batch_id) {
    const batch = cloneRow(
      db
        .prepare('SELECT is_quarantined FROM physical_batches WHERE id = ? AND workspace_id = ?')
        .get(tr.physical_batch_id, ctx.workspace.id),
    );
    if (batch && batch.is_quarantined) {
      throw new DomainError(
        422,
        'BATCH_QUARANTINED',
        'Cannot ship transfer because the physical batch has been quarantined (D05).',
      );
    }
  }
  validateFractionalPolicy({
    scaledQuantity: qty,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  const srcBalance = getOrCreateBalance(db, ctx.workspace.id, tr.source_location_id, tr.product_id, tr.physical_batch_id);
  const available = srcBalance.on_hand_quantity_scaled - srcBalance.reserved_quantity_scaled;
  if (qty > available) {
    throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', `Source available stock (${available}) is insufficient to ship ${qty}.`);
  }

  const now = new Date().toISOString();
  const nextShipped = tr.shipped_quantity_scaled + qty;
  const nextStatus = nextShipped === tr.requested_quantity_scaled ? 'IN_TRANSIT' : 'PARTIALLY_SHIPPED';
  const txId = generateId('tx');

  db.prepare(`
    UPDATE inventory_balances
    SET on_hand_quantity_scaled = on_hand_quantity_scaled - ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(qty, now, srcBalance.id);

  db.prepare(`
    INSERT INTO stock_transactions (
      id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
      quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
      reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
    ) VALUES (?, ?, 'TRANSFER_OUT', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_SHIP', ?, ?, ?, NULL, ?, ?)
  `).run(txId, ctx.workspace.id, tr.source_location_id, tr.product_id, tr.physical_batch_id, -qty, qty, product.base_unit_id, `Shipped for transfer ${tr.id}`, tr.id, ctx.user.id, now, now);

  db.prepare(`
    UPDATE stock_transfers
    SET shipped_quantity_scaled = ?, status = ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(nextShipped, nextStatus, now, tr.id);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSFER_SHIPPED',
    entityType: 'stock_transfer',
    entityId: tr.id,
    summary: `Shipped ${qty / 1_000_000} for transfer ${tr.id} (status=${nextStatus}).`,
  });

  return { transfer: cloneRow(db.prepare('SELECT * FROM stock_transfers WHERE id = ?').get(tr.id)) };
}

export function receiveTransfer(db, ctx, transferId, { receiveQuantityScaled, varianceQuantityScaled = 0, varianceReason = '' }) {
  sweepExpiredReservations(db, ctx.workspace.id);
  const tr = cloneRow(
    db.prepare('SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?').get(transferId, ctx.workspace.id),
  );
  if (!tr) throw new DomainError(404, 'TRANSFER_NOT_FOUND', 'Transfer not found.');
  if (!['PARTIALLY_SHIPPED', 'IN_TRANSIT', 'PARTIALLY_RECEIVED'].includes(tr.status)) {
    throw new DomainError(409, 'INVALID_TRANSFER_STATE', `Cannot receive transfer in status ${tr.status}.`);
  }

  const recvQty = Number(receiveQuantityScaled);
  const varQty = Number(varianceQuantityScaled || 0);
  if (!Number.isSafeInteger(recvQty) || recvQty < 0 || !Number.isSafeInteger(varQty) || varQty < 0 || (recvQty === 0 && varQty === 0)) {
    throw new DomainError(422, 'INVALID_QUANTITY', 'Receive/variance quantities must be non-negative and not both zero.');
  }
  const inTransit = tr.shipped_quantity_scaled - tr.received_quantity_scaled - tr.variance_quantity_scaled;
  if (recvQty + varQty > inTransit) {
    throw new DomainError(409, 'EXCEEDS_IN_TRANSIT', `Receive + variance (${recvQty + varQty}) exceeds in-transit quantity (${inTransit}).`);
  }

  const product = cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(tr.product_id));
  if (recvQty > 0) {
    validateFractionalPolicy({
      scaledQuantity: recvQty,
      allowFractional: Boolean(product.allow_fractional),
      maxDecimalPlaces: product.max_decimal_places,
    });
  }
  if (varQty > 0) {
    validateFractionalPolicy({
      scaledQuantity: varQty,
      allowFractional: Boolean(product.allow_fractional),
      maxDecimalPlaces: product.max_decimal_places,
    });
  }

  const now = new Date().toISOString();
  if (recvQty > 0) {
    const dstBalance = getOrCreateBalance(db, ctx.workspace.id, tr.destination_location_id, tr.product_id, tr.physical_batch_id);
    db.prepare(`
      UPDATE inventory_balances
      SET on_hand_quantity_scaled = on_hand_quantity_scaled + ?, version = version + 1, updated_at = ?
      WHERE id = ?
    `).run(recvQty, now, dstBalance.id);

    db.prepare(`
      INSERT INTO stock_transactions (
        id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
        quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
        reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
      ) VALUES (?, ?, 'TRANSFER_IN', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_RECEIVE', ?, ?, ?, NULL, ?, ?)
    `).run(generateId('tx'), ctx.workspace.id, tr.destination_location_id, tr.product_id, tr.physical_batch_id, recvQty, recvQty, product.base_unit_id, `Received for transfer ${tr.id}`, tr.id, ctx.user.id, now, now);
  }

  const nextReceived = tr.received_quantity_scaled + recvQty;
  const nextVariance = tr.variance_quantity_scaled + varQty;

  // AUD-HIGH-03 fix: Only COMPLETED when ALL requested units are shipped AND accounted for with zero unapproved variance!
  let nextStatus;
  if (varQty > 0) {
    nextStatus = 'VARIANCE_PENDING_APPROVAL';
    createNotification(db, {
      workspaceId: ctx.workspace.id,
      type: 'TRANSFER_VARIANCE',
      severity: 'CRITICAL',
      title: `Transfer Variance Reported (${tr.id})`,
      body: `Variance of ${varQty / 1_000_000} reported: ${varianceReason || 'Transit loss/damage'}.`,
      entityType: 'stock_transfer',
      entityId: tr.id,
    });
  } else if (
    tr.shipped_quantity_scaled === tr.requested_quantity_scaled &&
    nextReceived + nextVariance === tr.requested_quantity_scaled
  ) {
    nextStatus = 'COMPLETED';
  } else {
    nextStatus = 'PARTIALLY_RECEIVED';
  }

  db.prepare(`
    UPDATE stock_transfers
    SET received_quantity_scaled = ?, variance_quantity_scaled = ?,
        variance_reason = COALESCE(?, variance_reason),
        status = ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(nextReceived, nextVariance, varQty > 0 ? String(varianceReason || 'Transit variance') : null, nextStatus, now, tr.id);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSFER_RECEIVED',
    entityType: 'stock_transfer',
    entityId: tr.id,
    summary: `Received ${recvQty / 1_000_000} (variance=${varQty / 1_000_000}) for transfer ${tr.id} -> ${nextStatus}.`,
  });

  return { transfer: cloneRow(db.prepare('SELECT * FROM stock_transfers WHERE id = ?').get(tr.id)) };
}

export function approveTransferVariance(db, ctx, transferId, notes = '') {
  const tr = cloneRow(
    db.prepare('SELECT * FROM stock_transfers WHERE id = ? AND workspace_id = ?').get(transferId, ctx.workspace.id),
  );
  if (!tr) throw new DomainError(404, 'TRANSFER_NOT_FOUND', 'Transfer not found.');
  if (tr.status !== 'VARIANCE_PENDING_APPROVAL') {
    throw new DomainError(409, 'INVALID_TRANSFER_STATE', 'Transfer does not have a pending variance.');
  }

  const now = new Date().toISOString();
  const fullyAccounted =
    tr.shipped_quantity_scaled === tr.requested_quantity_scaled &&
    tr.received_quantity_scaled + tr.variance_quantity_scaled === tr.requested_quantity_scaled;
  const nextStatus = fullyAccounted ? 'COMPLETED' : 'PARTIALLY_RECEIVED';

  // FAUD-HIGH-03 / D20 / OPEN-TR-07: Write immutable compensating TRANSFER_VARIANCE ledger row
  // so TRANSFER_OUT (-shipped) + TRANSFER_IN (+received) + TRANSFER_VARIANCE (+variance) = 0
  const postedRow = db
    .prepare(
      `SELECT COALESCE(SUM(original_quantity_scaled), 0) AS total
       FROM stock_transactions
       WHERE workspace_id = ? AND reference_id = ? AND transaction_type = 'TRANSFER_VARIANCE' AND status = 'POSTED'`,
    )
    .get(ctx.workspace.id, tr.id);
  const alreadyPostedVar = Number(postedRow?.total || 0);
  const deltaVar = tr.variance_quantity_scaled - alreadyPostedVar;

  let varianceTransaction = null;
  if (deltaVar > 0) {
    const product = cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(tr.product_id));
    const varTxId = generateId('tx');
    const varianceNote = notes
      ? `${tr.variance_reason || 'Transit variance'} — ${notes}`
      : tr.variance_reason || `Approved transit variance for transfer ${tr.id}`;
    db.prepare(`
      INSERT INTO stock_transactions (
        id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
        quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
        reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
      ) VALUES (?, ?, 'TRANSFER_VARIANCE', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'TRANSFER_VARIANCE', ?, ?, ?, ?, ?, ?)
    `).run(
      varTxId,
      ctx.workspace.id,
      tr.destination_location_id,
      tr.product_id,
      tr.physical_batch_id,
      deltaVar,
      deltaVar,
      product.base_unit_id,
      varianceNote,
      tr.id,
      ctx.user.id,
      ctx.user.id,
      now,
      now,
    );
    varianceTransaction = cloneRow(db.prepare('SELECT * FROM stock_transactions WHERE id = ?').get(varTxId));
  }

  db.prepare(`
    UPDATE stock_transfers
    SET status = ?, approved_by_user_id = ?, notes = CASE WHEN ? != '' THEN ? ELSE notes END,
        version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(nextStatus, ctx.user.id, notes, notes, now, tr.id);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSFER_VARIANCE_APPROVED',
    entityType: 'stock_transfer',
    entityId: tr.id,
    summary: `Approved variance (${tr.variance_quantity_scaled / 1_000_000}) for transfer ${tr.id} -> ${nextStatus}.`,
  });

  return {
    transfer: cloneRow(db.prepare('SELECT * FROM stock_transfers WHERE id = ?').get(tr.id)),
    varianceTransaction,
  };
}
