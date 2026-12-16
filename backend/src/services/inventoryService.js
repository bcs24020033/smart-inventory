import {
  DomainError,
  convertExact,
  validateFractionalPolicy,
  validateReversal,
} from '../domain/quantityMath.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { generateId } from '../security/crypto.js';
import { recordAudit, createNotification } from '../security/rbac.js';
import { cloneRow, cloneRows } from '../db/connection.js';

export function sweepExpiredReservations(db, workspaceId) {
  const now = new Date().toISOString();
  const expired = cloneRows(
    db
      .prepare(`
        SELECT * FROM inventory_reservations
        WHERE workspace_id = ? AND status = 'ACTIVE' AND expires_at <= ?
      `)
      .all(workspaceId, now),
  );
  for (const res of expired) {
    db.prepare(`UPDATE inventory_reservations SET status = 'EXPIRED', updated_at = ? WHERE id = ?`).run(now, res.id);
    db.prepare(`
      UPDATE inventory_balances
      SET reserved_quantity_scaled = MAX(0, reserved_quantity_scaled - ?),
          version = version + 1, updated_at = ?
      WHERE id = ?
    `).run(res.quantity_scaled, now, res.balance_id);
  }
  return expired.length;
}

export function findBalance(db, workspaceId, locationId, productId, batchId) {
  if (batchId) {
    return cloneRow(
      db
        .prepare(`
          SELECT * FROM inventory_balances
          WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id = ?
        `)
        .get(workspaceId, locationId, productId, batchId),
    );
  }
  return cloneRow(
    db
      .prepare(`
        SELECT * FROM inventory_balances
        WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id IS NULL
      `)
      .get(workspaceId, locationId, productId),
  );
}

export function getOrCreateBalance(db, workspaceId, locationId, productId, batchId) {
  const existing = findBalance(db, workspaceId, locationId, productId, batchId);
  if (existing) return existing;
  const id = generateId('bal');
  const now = new Date().toISOString();
  db.prepare(`
    INSERT INTO inventory_balances (
      id, workspace_id, location_id, product_id, physical_batch_id,
      on_hand_quantity_scaled, reserved_quantity_scaled, version, updated_at
    ) VALUES (?, ?, ?, ?, ?, 0, 0, 1, ?)
  `).run(id, workspaceId, locationId, productId, batchId || null, now);
  return cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(id));
}

function resolveBaseQuantityScaled(db, workspaceId, product, inputQuantityScaled, unitId, packagingConfigId) {
  const baseUnit = cloneRow(db.prepare('SELECT * FROM units_of_measure WHERE id = ?').get(product.base_unit_id));
  const usedUnitId = unitId || product.base_unit_id;
  if (usedUnitId === product.base_unit_id && !packagingConfigId) {
    return { baseQtyScaled: inputQuantityScaled, usedUnitId, usedPkgId: null };
  }
  const usedUnit = cloneRow(db.prepare('SELECT * FROM units_of_measure WHERE id = ?').get(usedUnitId));
  if (!usedUnit) {
    throw new DomainError(404, 'UNIT_NOT_FOUND', 'Unit of measure not found.');
  }

  if (usedUnit.dimension === 'PACKAGING' || packagingConfigId) {
    const pkg = packagingConfigId
      ? cloneRow(
          db
            .prepare(`SELECT * FROM product_packaging_configurations WHERE id = ? AND workspace_id = ? AND product_id = ?`)
            .get(packagingConfigId, workspaceId, product.id),
        )
      : cloneRow(
          db
            .prepare(`
              SELECT * FROM product_packaging_configurations
              WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
            `)
            .get(workspaceId, product.id, usedUnitId),
        );
    if (!pkg) {
      throw new DomainError(422, 'PACKAGING_CONFIG_REQUIRED', 'No active packaging configuration found for this product and unit (D11/D12).');
    }
    const baseQtyScaled = convertExact({
      scaledQuantity: inputQuantityScaled,
      sourceDimension: 'PACKAGING',
      targetDimension: 'PACKAGING',
      ratioNumerator: pkg.conversion_numerator,
      ratioDenominator: pkg.conversion_denominator,
    });
    return { baseQtyScaled, usedUnitId: pkg.packaging_unit_id, usedPkgId: pkg.id };
  }

  // Physical UnitConversion (D12-D16)
  const conv = cloneRow(
    db
      .prepare('SELECT * FROM unit_conversions WHERE source_unit_id = ? AND target_unit_id = ?')
      .get(usedUnit.id, baseUnit.id),
  );
  if (!conv) {
    throw new DomainError(
      422,
      'CONVERSION_NOT_FOUND',
      `No exact conversion defined from ${usedUnit.code} to ${baseUnit.code} (D12/D14).`,
    );
  }
  const baseQtyScaled = convertExact({
    scaledQuantity: inputQuantityScaled,
    sourceDimension: usedUnit.dimension,
    targetDimension: baseUnit.dimension,
    ratioNumerator: conv.ratio_numerator,
    ratioDenominator: conv.ratio_denominator,
  });
  return { baseQtyScaled, usedUnitId: usedUnit.id, usedPkgId: null };
}

function validateProductBatchAndLocation(db, workspaceId, productId, locationId, physicalBatchId) {
  const product = cloneRow(
    db.prepare('SELECT * FROM products WHERE id = ? AND workspace_id = ?').get(productId, workspaceId),
  );
  if (!product) {
    throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
  }
  if (product.status === 'ARCHIVED') {
    throw new DomainError(422, 'PRODUCT_ARCHIVED', 'Cannot post inventory operations for an archived product.');
  }
  const location = cloneRow(
    db.prepare('SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ?').get(locationId, workspaceId),
  );
  if (!location) {
    throw new DomainError(404, 'LOCATION_NOT_FOUND', 'Storage location not found in this workspace.');
  }

  let batch = null;
  if (product.batch_tracking_enabled) {
    if (!physicalBatchId) {
      throw new DomainError(422, 'BATCH_REQUIRED', 'Batch-tracked product requires physicalBatchId (Group A).');
    }
    batch = cloneRow(
      db
        .prepare('SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?')
        .get(physicalBatchId, workspaceId, product.id),
    );
    if (!batch) {
      throw new DomainError(404, 'BATCH_NOT_FOUND', 'Physical batch does not belong to this product/workspace.');
    }
  } else if (physicalBatchId) {
    throw new DomainError(422, 'BATCH_FORBIDDEN', 'Non-batch-tracked product cannot reference a physicalBatchId (Group A).');
  }
  return { product, location, batch };
}

function checkLowStockAlert(db, workspaceId, product, location, newOnHandScaled) {
  if (newOnHandScaled <= product.low_stock_threshold_scaled) {
    createNotification(db, {
      workspaceId,
      type: 'LOW_STOCK',
      severity: newOnHandScaled === 0 ? 'CRITICAL' : 'WARNING',
      title: `Low Stock: ${product.name}`,
      body: `${location.name} is at ${newOnHandScaled / 1_000_000} (threshold: ${product.low_stock_threshold_scaled / 1_000_000}).`,
      entityType: 'product',
      entityId: product.id,
    });
  }
}

export function postStockMovement(db, ctx, payload) {
  sweepExpiredReservations(db, ctx.workspace.id);

  const txType = String(payload.transactionType || '').toUpperCase();
  if (!['STOCK_IN', 'STOCK_OUT', 'ADJUSTMENT', 'DISPOSAL'].includes(txType)) {
    throw new DomainError(400, 'INVALID_TX_TYPE', 'transactionType must be STOCK_IN, STOCK_OUT, ADJUSTMENT, or DISPOSAL.');
  }

  const rawQtyScaled = Number(payload.quantityScaled);
  if (!Number.isSafeInteger(rawQtyScaled) || rawQtyScaled === 0) {
    throw new DomainError(422, 'INVALID_QUANTITY', 'quantityScaled must be a non-zero integer.');
  }
  if (txType !== 'ADJUSTMENT' && rawQtyScaled < 0) {
    throw new DomainError(422, 'INVALID_QUANTITY', `${txType} quantity must be positive.`);
  }

  const { product, location, batch } = validateProductBatchAndLocation(
    db,
    ctx.workspace.id,
    payload.productId,
    payload.locationId,
    payload.physicalBatchId || null,
  );

  const absRaw = Math.abs(rawQtyScaled);
  const { baseQtyScaled, usedUnitId, usedPkgId } = resolveBaseQuantityScaled(
    db,
    ctx.workspace.id,
    product,
    absRaw,
    payload.unitId || null,
    payload.packagingConfigId || null,
  );

  validateFractionalPolicy({
    scaledQuantity: baseQtyScaled,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  // D05: Quarantined batches cannot be issued (STOCK_OUT), received (STOCK_IN), or adjusted upwards; DISPOSAL / downward adjustment is allowed
  if (
    batch &&
    batch.is_quarantined &&
    (txType === 'STOCK_OUT' || txType === 'STOCK_IN' || (txType === 'ADJUSTMENT' && rawQtyScaled > 0))
  ) {
    throw new DomainError(
      422,
      'BATCH_QUARANTINED',
      `Quarantined batch cannot be used for ${txType === 'ADJUSTMENT' ? 'upward ADJUSTMENT' : txType} (D05).`,
    );
  }
  if (
    PROVISIONAL_TIER2_POLICY.OPEN_INV_11_BLOCK_EXPIRED_BATCH_FOR_STAFF &&
    batch &&
    batch.expiry_date &&
    txType === 'STOCK_OUT' &&
    ctx.role === 'STAFF' &&
    batch.expiry_date < new Date().toISOString().slice(0, 10)
  ) {
    throw new DomainError(422, 'BATCH_EXPIRED', 'STAFF cannot issue an expired batch.');
  }

  const deltaScaled =
    txType === 'STOCK_IN'
      ? baseQtyScaled
      : txType === 'STOCK_OUT' || txType === 'DISPOSAL'
        ? -baseQtyScaled
        : rawQtyScaled > 0
          ? baseQtyScaled
          : -baseQtyScaled;

  const isStaffDisposal = txType === 'DISPOSAL' && ctx.role === 'STAFF';
  const status = isStaffDisposal ? 'PENDING_APPROVAL' : 'POSTED';
  const now = new Date().toISOString();
  const txId =
    typeof payload.id === 'string' && payload.id.trim().length >= 4
      ? payload.id.trim()
      : generateId('tx');

  const balance = getOrCreateBalance(db, ctx.workspace.id, location.id, product.id, batch?.id || null);
  const availableScaled = balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled;

  if (deltaScaled < 0 && Math.abs(deltaScaled) > availableScaled) {
    throw new DomainError(
      409,
      'INSUFFICIENT_AVAILABLE_STOCK',
      `Requested ${Math.abs(deltaScaled)} exceeds available unreserved stock (${availableScaled}) (D06/OPEN-INV-11).`,
    );
  }

  let updatedBalance = balance;
  if (status === 'POSTED') {
    const newOnHand = balance.on_hand_quantity_scaled + deltaScaled;
    db.prepare(`
      UPDATE inventory_balances
      SET on_hand_quantity_scaled = ?, version = version + 1, updated_at = ?
      WHERE id = ?
    `).run(newOnHand, now, balance.id);
    updatedBalance = cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(balance.id));
    if (deltaScaled < 0) {
      checkLowStockAlert(db, ctx.workspace.id, product, location, newOnHand);
    }
  } else {
    createNotification(db, {
      workspaceId: ctx.workspace.id,
      type: 'APPROVAL_REQUIRED',
      severity: 'CRITICAL',
      title: `Disposal Approval Needed: ${product.name}`,
      body: `${ctx.user.display_name} requested disposal of ${baseQtyScaled / 1_000_000} units.`,
      entityType: 'transaction',
      entityId: txId,
    });
  }

  db.prepare(`
    INSERT INTO stock_transactions (
      id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
      quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
      reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `).run(
    txId,
    ctx.workspace.id,
    txType,
    status,
    location.id,
    product.id,
    batch?.id || null,
    deltaScaled,
    baseQtyScaled,
    usedUnitId,
    usedPkgId,
    String(payload.reasonCode || txType),
    String(payload.notes || ''),
    payload.referenceId || null,
    ctx.user.id,
    status === 'POSTED' && txType === 'DISPOSAL' ? ctx.user.id : null,
    now,
    status === 'POSTED' ? now : null,
  );

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: `STOCK_${txType}_${status}`,
    entityType: 'stock_transaction',
    entityId: txId,
    summary: `${txType} (${status}) delta=${deltaScaled} for ${product.sku} at ${location.code}.`,
  });

  return {
    transaction: cloneRow(db.prepare('SELECT * FROM stock_transactions WHERE id = ?').get(txId)),
    balance: updatedBalance,
  };
}

export function approveOrRejectDisposal(db, ctx, transactionId, approve, notes = '') {
  sweepExpiredReservations(db, ctx.workspace.id);
  const tx = cloneRow(
    db
      .prepare('SELECT * FROM stock_transactions WHERE id = ? AND workspace_id = ?')
      .get(transactionId, ctx.workspace.id),
  );
  if (!tx) throw new DomainError(404, 'TRANSACTION_NOT_FOUND', 'Transaction not found.');
  if (tx.transaction_type !== 'DISPOSAL' || tx.status !== 'PENDING_APPROVAL') {
    throw new DomainError(409, 'INVALID_DISPOSAL_STATE', 'Transaction is not a pending disposal approval.');
  }
  // RBAC-02 / FAUD-MED-01: Explicit self-approval prohibition
  if (approve && tx.created_by_user_id === ctx.user.id) {
    throw new DomainError(
      403,
      'SELF_APPROVAL_FORBIDDEN',
      'The requester of a disposal cannot approve their own disposal request (RBAC-02).',
    );
  }

  const now = new Date().toISOString();
  if (!approve) {
    db.prepare(`
      UPDATE stock_transactions SET status = 'REJECTED', approved_by_user_id = ?, notes = ? WHERE id = ?
    `).run(ctx.user.id, notes || tx.notes, tx.id);
    recordAudit(db, {
      workspaceId: ctx.workspace.id,
      actorUserId: ctx.user.id,
      actorRole: ctx.role,
      action: 'DISPOSAL_REJECTED',
      entityType: 'stock_transaction',
      entityId: tx.id,
      summary: `Rejected disposal request ${tx.id}.`,
    });
    return { transaction: cloneRow(db.prepare('SELECT * FROM stock_transactions WHERE id = ?').get(tx.id)) };
  }

  const balance = getOrCreateBalance(db, ctx.workspace.id, tx.location_id, tx.product_id, tx.physical_batch_id);
  const available = balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled;
  if (tx.original_quantity_scaled > available) {
    throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', 'Available stock is now insufficient to approve disposal.');
  }

  const newOnHand = balance.on_hand_quantity_scaled - tx.original_quantity_scaled;
  db.prepare(`
    UPDATE inventory_balances SET on_hand_quantity_scaled = ?, version = version + 1, updated_at = ? WHERE id = ?
  `).run(newOnHand, now, balance.id);

  db.prepare(`
    UPDATE stock_transactions SET status = 'POSTED', approved_by_user_id = ?, posted_at = ? WHERE id = ?
  `).run(ctx.user.id, now, tx.id);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'DISPOSAL_APPROVED',
    entityType: 'stock_transaction',
    entityId: tx.id,
    summary: `Approved disposal ${tx.id} (-${tx.original_quantity_scaled}).`,
  });

  return {
    transaction: cloneRow(db.prepare('SELECT * FROM stock_transactions WHERE id = ?').get(tx.id)),
    balance: cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(balance.id)),
  };
}

export function postTransactionReversal(db, ctx, { originalTransactionId, reversalQuantityScaled, reason }) {
  sweepExpiredReservations(db, ctx.workspace.id);
  const original = cloneRow(
    db
      .prepare('SELECT * FROM stock_transactions WHERE id = ? AND workspace_id = ?')
      .get(originalTransactionId, ctx.workspace.id),
  );
  if (!original) throw new DomainError(404, 'TRANSACTION_NOT_FOUND', 'Original transaction not found.');
  if (original.status !== 'POSTED') {
    throw new DomainError(409, 'TRANSACTION_NOT_POSTED', 'Only POSTED transactions can be reversed (D07).');
  }
  if (PROVISIONAL_TIER2_POLICY.OPEN_REV_04_BLOCK_CHAINED_REVERSAL && original.transaction_type === 'REVERSAL') {
    throw new DomainError(409, 'CHAINED_REVERSAL_FORBIDDEN', 'Cannot reverse a REVERSAL transaction (OPEN-REV-04).');
  }
  if (['TRANSFER_OUT', 'TRANSFER_IN', 'TRANSFER_VARIANCE'].includes(original.transaction_type)) {
    throw new DomainError(409, 'TRANSFER_REVERSAL_FORBIDDEN', 'Transfer ledger transactions cannot be individually reversed without coordinated transfer cancellation.');
  }

  const product = cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(original.product_id));
  const reqQty = Number(reversalQuantityScaled);
  validateFractionalPolicy({
    scaledQuantity: reqQty,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  const revSum = db
    .prepare('SELECT COALESCE(SUM(reversed_quantity_scaled), 0) AS total FROM transaction_reversals WHERE original_transaction_id = ?')
    .get(original.id);
  validateReversal({
    originalQuantityScaled: original.original_quantity_scaled,
    alreadyReversedScaled: Number(revSum.total),
    requestedReversalScaled: reqQty,
  });

  // Opposite sign of original delta
  const reversalDelta = original.quantity_delta_scaled > 0 ? -reqQty : reqQty;
  const balance = getOrCreateBalance(db, ctx.workspace.id, original.location_id, original.product_id, original.physical_batch_id);
  if (reversalDelta < 0) {
    const available = balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled;
    if (Math.abs(reversalDelta) > available) {
      throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', 'Insufficient unreserved stock to reverse an inbound movement.');
    }
  }

  const now = new Date().toISOString();
  const revTxId = generateId('tx');
  const revLinkId = generateId('rev');

  db.prepare(`
    UPDATE inventory_balances
    SET on_hand_quantity_scaled = on_hand_quantity_scaled + ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(reversalDelta, now, balance.id);

  db.prepare(`
    INSERT INTO stock_transactions (
      id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
      quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
      reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
    ) VALUES (?, ?, 'REVERSAL', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'REVERSAL', ?, ?, ?, ?, ?, ?)
  `).run(
    revTxId,
    ctx.workspace.id,
    original.location_id,
    original.product_id,
    original.physical_batch_id,
    reversalDelta,
    reqQty,
    product.base_unit_id,
    String(reason || 'Manual reversal'),
    original.id,
    ctx.user.id,
    ctx.user.id,
    now,
    now,
  );

  db.prepare(`
    INSERT INTO transaction_reversals (
      id, workspace_id, original_transaction_id, reversal_transaction_id, reversed_quantity_scaled, reason, created_by_user_id, created_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  `).run(revLinkId, ctx.workspace.id, original.id, revTxId, reqQty, String(reason || 'Manual reversal'), ctx.user.id, now);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSACTION_REVERSED',
    entityType: 'stock_transaction',
    entityId: revTxId,
    summary: `Reversed ${reqQty} from ${original.id} (reason: ${reason || 'Manual reversal'}).`,
  });

  return {
    reversalTransaction: cloneRow(db.prepare('SELECT * FROM stock_transactions WHERE id = ?').get(revTxId)),
    balance: cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(balance.id)),
  };
}

export function createReservation(db, ctx, { id: clientId, productId, locationId, physicalBatchId, quantityScaled, reason }) {
  sweepExpiredReservations(db, ctx.workspace.id);
  const qty = Number(quantityScaled);
  if (!Number.isSafeInteger(qty) || qty <= 0) {
    throw new DomainError(422, 'INVALID_QUANTITY', 'Reservation quantity must be positive.');
  }
  const { product, location, batch } = validateProductBatchAndLocation(
    db, ctx.workspace.id, productId, locationId, physicalBatchId || null,
  );
  if (batch && batch.is_quarantined) {
    throw new DomainError(422, 'BATCH_QUARANTINED', 'Cannot reserve stock from a quarantined batch (D05).');
  }
  validateFractionalPolicy({
    scaledQuantity: qty,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  const balance = findBalance(db, ctx.workspace.id, location.id, product.id, batch?.id || null);
  const available = balance ? balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled : 0;
  if (!balance || qty > available) {
    throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', `Requested ${qty} exceeds available stock (${available}) (D06).`);
  }

  const now = new Date();
  const expiresAt = new Date(now.getTime() + CONFIRMED_POLICY.RESERVATION_LEASE_SECONDS * 1000).toISOString();
  const id =
    typeof clientId === 'string' && clientId.trim().length >= 4
      ? clientId.trim()
      : generateId('res');
  db.prepare(`
    UPDATE inventory_balances
    SET reserved_quantity_scaled = reserved_quantity_scaled + ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(qty, now.toISOString(), balance.id);

  db.prepare(`
    INSERT INTO inventory_reservations (
      id, workspace_id, balance_id, product_id, location_id, physical_batch_id,
      quantity_scaled, status, created_by_user_id, reason, expires_at, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?, ?, ?)
  `).run(id, ctx.workspace.id, balance.id, product.id, location.id, batch?.id || null, qty, ctx.user.id, String(reason || ''), expiresAt, now.toISOString(), now.toISOString());

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'RESERVATION_CREATED',
    entityType: 'inventory_reservation',
    entityId: id,
    summary: `Reserved ${qty / 1_000_000} ${product.sku} at ${location.code}.`,
  });

  return {
    reservation: cloneRow(db.prepare('SELECT * FROM inventory_reservations WHERE id = ?').get(id)),
    balance: cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(balance.id)),
  };
}

export function releaseReservation(db, ctx, reservationId) {
  sweepExpiredReservations(db, ctx.workspace.id);
  const res = cloneRow(
    db.prepare('SELECT * FROM inventory_reservations WHERE id = ? AND workspace_id = ?').get(reservationId, ctx.workspace.id),
  );
  if (!res) throw new DomainError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
  if (res.status !== 'ACTIVE') {
    throw new DomainError(409, 'RESERVATION_NOT_ACTIVE', `Reservation is already ${res.status}.`);
  }
  const now = new Date().toISOString();
  db.prepare(`UPDATE inventory_reservations SET status = 'RELEASED', updated_at = ? WHERE id = ?`).run(now, res.id);
  db.prepare(`
    UPDATE inventory_balances
    SET reserved_quantity_scaled = MAX(0, reserved_quantity_scaled - ?), version = version + 1, updated_at = ?
    WHERE id = ?
  `).run(res.quantity_scaled, now, res.balance_id);

  recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'RESERVATION_RELEASED',
    entityType: 'inventory_reservation',
    entityId: res.id,
    summary: `Released reservation ${res.id} (${res.quantity_scaled / 1_000_000} units).`,
  });

  return {
    reservation: cloneRow(db.prepare('SELECT * FROM inventory_reservations WHERE id = ?').get(res.id)),
    balance: cloneRow(db.prepare('SELECT * FROM inventory_balances WHERE id = ?').get(res.balance_id)),
  };
}
