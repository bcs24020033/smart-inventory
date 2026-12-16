import {
  DomainError,
  convertExact,
  validateFractionalPolicy,
  validateReversal,
} from '../domain/quantityMath.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { generateId } from '../security/crypto.js';
import { recordAudit, createNotification } from '../security/rbac.js';

export async function sweepExpiredReservations(db, workspaceId) {
  const now = new Date().toISOString();
  const expired = (await db.queryAll(`
        SELECT * FROM inventory_reservations
        WHERE workspace_id = ? AND status = 'ACTIVE' AND expires_at <= ?
      `, [workspaceId, now]));
  for (const res of expired) {
    (await db.execute(`UPDATE inventory_reservations SET status = 'EXPIRED', updated_at = ? WHERE id = ?`, [now, res.id]));
    (await db.execute(`
      UPDATE inventory_balances
      SET reserved_quantity_scaled = MAX(0, reserved_quantity_scaled - ?),
          version = version + 1, updated_at = ?
      WHERE id = ?
    `, [res.quantity_scaled, now, res.balance_id]));
  }
  return expired.length;
}

export async function findBalance(db, workspaceId, locationId, productId, batchId) {
  if (batchId) {
    return (await db.queryOne(`
          SELECT * FROM inventory_balances
          WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id = ?
        `, [workspaceId, locationId, productId, batchId]));
  }
  return (await db.queryOne(`
        SELECT * FROM inventory_balances
        WHERE workspace_id = ? AND location_id = ? AND product_id = ? AND physical_batch_id IS NULL
      `, [workspaceId, locationId, productId]));
}

export async function getOrCreateBalance(db, workspaceId, locationId, productId, batchId) {
  const existing = await findBalance(db, workspaceId, locationId, productId, batchId);
  if (existing) return existing;
  const id = generateId('bal');
  const now = new Date().toISOString();
  (await db.execute(`
    INSERT INTO inventory_balances (
      id, workspace_id, location_id, product_id, physical_batch_id,
      on_hand_quantity_scaled, reserved_quantity_scaled, version, updated_at
    ) VALUES (?, ?, ?, ?, ?, 0, 0, 1, ?)
  `, [id, workspaceId, locationId, productId, batchId || null, now]));
  return (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [id]));
}

async function resolveBaseQuantityScaled(db, workspaceId, product, inputQuantityScaled, unitId, packagingConfigId) {
  const baseUnit = (await db.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [product.base_unit_id]));
  const usedUnitId = unitId || product.base_unit_id;
  if (usedUnitId === product.base_unit_id && !packagingConfigId) {
    return { baseQtyScaled: inputQuantityScaled, usedUnitId, usedPkgId: null };
  }
  const usedUnit = (await db.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [usedUnitId]));
  if (!usedUnit) {
    throw new DomainError(404, 'UNIT_NOT_FOUND', 'Unit of measure not found.');
  }

  if (usedUnit.dimension === 'PACKAGING' || packagingConfigId) {
    const pkg = packagingConfigId
      ? (await db.queryOne(`SELECT * FROM product_packaging_configurations WHERE id = ? AND workspace_id = ? AND product_id = ?`, [packagingConfigId, workspaceId, product.id]))
      : (await db.queryOne(`
              SELECT * FROM product_packaging_configurations
              WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
            `, [workspaceId, product.id, usedUnitId]));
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
  const conv = (await db.queryOne('SELECT * FROM unit_conversions WHERE source_unit_id = ? AND target_unit_id = ?', [usedUnit.id, baseUnit.id]));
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

async function validateProductBatchAndLocation(db, workspaceId, productId, locationId, physicalBatchId) {
  const product = (await db.queryOne('SELECT * FROM products WHERE id = ? AND workspace_id = ?', [productId, workspaceId]));
  if (!product) {
    throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
  }
  if (product.status === 'ARCHIVED') {
    throw new DomainError(422, 'PRODUCT_ARCHIVED', 'Cannot post inventory operations for an archived product.');
  }
  const location = (await db.queryOne('SELECT * FROM storage_locations WHERE id = ? AND workspace_id = ?', [locationId, workspaceId]));
  if (!location) {
    throw new DomainError(404, 'LOCATION_NOT_FOUND', 'Storage location not found in this workspace.');
  }

  let batch = null;
  if (product.batch_tracking_enabled) {
    if (!physicalBatchId) {
      throw new DomainError(422, 'BATCH_REQUIRED', 'Batch-tracked product requires physicalBatchId (Group A).');
    }
    batch = (await db.queryOne('SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ? AND product_id = ?', [physicalBatchId, workspaceId, product.id]));
    if (!batch) {
      throw new DomainError(404, 'BATCH_NOT_FOUND', 'Physical batch does not belong to this product/workspace.');
    }
  } else if (physicalBatchId) {
    throw new DomainError(422, 'BATCH_FORBIDDEN', 'Non-batch-tracked product cannot reference a physicalBatchId (Group A).');
  }
  return { product, location, batch };
}

async function checkLowStockAlert(db, workspaceId, product, location, newOnHandScaled) {
  if (newOnHandScaled <= product.low_stock_threshold_scaled) {
    await createNotification(db, {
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

export async function postStockMovement(db, ctx, payload) {
  await sweepExpiredReservations(db, ctx.workspace.id);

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

  const { product, location, batch } = await validateProductBatchAndLocation(
    db,
    ctx.workspace.id,
    payload.productId,
    payload.locationId,
    payload.physicalBatchId || null,
  );

  const absRaw = Math.abs(rawQtyScaled);
  const { baseQtyScaled, usedUnitId, usedPkgId } = await resolveBaseQuantityScaled(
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

  const balance = await getOrCreateBalance(db, ctx.workspace.id, location.id, product.id, batch?.id || null);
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
    (await db.execute(`
      UPDATE inventory_balances
      SET on_hand_quantity_scaled = ?, version = version + 1, updated_at = ?
      WHERE id = ?
    `, [newOnHand, now, balance.id]));
    updatedBalance = (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [balance.id]));
    if (deltaScaled < 0) {
      await checkLowStockAlert(db, ctx.workspace.id, product, location, newOnHand);
    }
  } else {
    await createNotification(db, {
      workspaceId: ctx.workspace.id,
      type: 'APPROVAL_REQUIRED',
      severity: 'CRITICAL',
      title: `Disposal Approval Needed: ${product.name}`,
      body: `${ctx.user.display_name} requested disposal of ${baseQtyScaled / 1_000_000} units.`,
      entityType: 'transaction',
      entityId: txId,
    });
  }

  (await db.execute(`
    INSERT INTO stock_transactions (
      id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
      quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
      reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `, [txId,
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
    status === 'POSTED' ? now : null,]));

  await recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: `STOCK_${txType}_${status}`,
    entityType: 'stock_transaction',
    entityId: txId,
    summary: `${txType} (${status}) delta=${deltaScaled} for ${product.sku} at ${location.code}.`,
  });

  return {
    transaction: (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ?', [txId])),
    balance: updatedBalance,
  };
}

export async function approveOrRejectDisposal(db, ctx, transactionId, approve, notes = '') {
  await sweepExpiredReservations(db, ctx.workspace.id);
  const tx = (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ? AND workspace_id = ?', [transactionId, ctx.workspace.id]));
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
    (await db.execute(`
      UPDATE stock_transactions SET status = 'REJECTED', approved_by_user_id = ?, notes = ? WHERE id = ?
    `, [ctx.user.id, notes || tx.notes, tx.id]));
    await recordAudit(db, {
      workspaceId: ctx.workspace.id,
      actorUserId: ctx.user.id,
      actorRole: ctx.role,
      action: 'DISPOSAL_REJECTED',
      entityType: 'stock_transaction',
      entityId: tx.id,
      summary: `Rejected disposal request ${tx.id}.`,
    });
    return { transaction: (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ?', [tx.id])) };
  }

  const balance = await getOrCreateBalance(db, ctx.workspace.id, tx.location_id, tx.product_id, tx.physical_batch_id);
  const available = balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled;
  if (tx.original_quantity_scaled > available) {
    throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', 'Available stock is now insufficient to approve disposal.');
  }

  const newOnHand = balance.on_hand_quantity_scaled - tx.original_quantity_scaled;
  (await db.execute(`
    UPDATE inventory_balances SET on_hand_quantity_scaled = ?, version = version + 1, updated_at = ? WHERE id = ?
  `, [newOnHand, now, balance.id]));

  (await db.execute(`
    UPDATE stock_transactions SET status = 'POSTED', approved_by_user_id = ?, posted_at = ? WHERE id = ?
  `, [ctx.user.id, now, tx.id]));

  await recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'DISPOSAL_APPROVED',
    entityType: 'stock_transaction',
    entityId: tx.id,
    summary: `Approved disposal ${tx.id} (-${tx.original_quantity_scaled}).`,
  });

  return {
    transaction: (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ?', [tx.id])),
    balance: (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [balance.id])),
  };
}

export async function postTransactionReversal(db, ctx, { originalTransactionId, reversalQuantityScaled, reason }) {
  await sweepExpiredReservations(db, ctx.workspace.id);
  const original = (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ? AND workspace_id = ?', [originalTransactionId, ctx.workspace.id]));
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

  const product = (await db.queryOne('SELECT * FROM products WHERE id = ?', [original.product_id]));
  const reqQty = Number(reversalQuantityScaled);
  validateFractionalPolicy({
    scaledQuantity: reqQty,
    allowFractional: Boolean(product.allow_fractional),
    maxDecimalPlaces: product.max_decimal_places,
  });

  const revSum = (await db.queryOne('SELECT COALESCE(SUM(reversed_quantity_scaled), 0) AS total FROM transaction_reversals WHERE original_transaction_id = ?', [original.id]));
  validateReversal({
    originalQuantityScaled: original.original_quantity_scaled,
    alreadyReversedScaled: Number(revSum.total),
    requestedReversalScaled: reqQty,
  });

  // Opposite sign of original delta
  const reversalDelta = original.quantity_delta_scaled > 0 ? -reqQty : reqQty;
  const balance = await getOrCreateBalance(db, ctx.workspace.id, original.location_id, original.product_id, original.physical_batch_id);
  if (reversalDelta < 0) {
    const available = balance.on_hand_quantity_scaled - balance.reserved_quantity_scaled;
    if (Math.abs(reversalDelta) > available) {
      throw new DomainError(409, 'INSUFFICIENT_AVAILABLE_STOCK', 'Insufficient unreserved stock to reverse an inbound movement.');
    }
  }

  const now = new Date().toISOString();
  const revTxId = generateId('tx');
  const revLinkId = generateId('rev');

  (await db.execute(`
    UPDATE inventory_balances
    SET on_hand_quantity_scaled = on_hand_quantity_scaled + ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `, [reversalDelta, now, balance.id]));

  (await db.execute(`
    INSERT INTO stock_transactions (
      id, workspace_id, transaction_type, status, location_id, product_id, physical_batch_id,
      quantity_delta_scaled, original_quantity_scaled, unit_id, packaging_config_id,
      reason_code, notes, reference_id, created_by_user_id, approved_by_user_id, created_at, posted_at
    ) VALUES (?, ?, 'REVERSAL', 'POSTED', ?, ?, ?, ?, ?, ?, NULL, 'REVERSAL', ?, ?, ?, ?, ?, ?)
  `, [revTxId,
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
    now,]));

  (await db.execute(`
    INSERT INTO transaction_reversals (
      id, workspace_id, original_transaction_id, reversal_transaction_id, reversed_quantity_scaled, reason, created_by_user_id, created_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  `, [revLinkId, ctx.workspace.id, original.id, revTxId, reqQty, String(reason || 'Manual reversal'), ctx.user.id, now]));

  await recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'TRANSACTION_REVERSED',
    entityType: 'stock_transaction',
    entityId: revTxId,
    summary: `Reversed ${reqQty} from ${original.id} (reason: ${reason || 'Manual reversal'}).`,
  });

  return {
    reversalTransaction: (await db.queryOne('SELECT * FROM stock_transactions WHERE id = ?', [revTxId])),
    balance: (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [balance.id])),
  };
}

export async function createReservation(db, ctx, { id: clientId, productId, locationId, physicalBatchId, quantityScaled, reason }) {
  await sweepExpiredReservations(db, ctx.workspace.id);
  const qty = Number(quantityScaled);
  if (!Number.isSafeInteger(qty) || qty <= 0) {
    throw new DomainError(422, 'INVALID_QUANTITY', 'Reservation quantity must be positive.');
  }
  const { product, location, batch } = await validateProductBatchAndLocation(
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

  const balance = await findBalance(db, ctx.workspace.id, location.id, product.id, batch?.id || null);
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
  (await db.execute(`
    UPDATE inventory_balances
    SET reserved_quantity_scaled = reserved_quantity_scaled + ?, version = version + 1, updated_at = ?
    WHERE id = ?
  `, [qty, now.toISOString(), balance.id]));

  (await db.execute(`
    INSERT INTO inventory_reservations (
      id, workspace_id, balance_id, product_id, location_id, physical_batch_id,
      quantity_scaled, status, created_by_user_id, reason, expires_at, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?, ?, ?)
  `, [id, ctx.workspace.id, balance.id, product.id, location.id, batch?.id || null, qty, ctx.user.id, String(reason || ''), expiresAt, now.toISOString(), now.toISOString()]));

  await recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'RESERVATION_CREATED',
    entityType: 'inventory_reservation',
    entityId: id,
    summary: `Reserved ${qty / 1_000_000} ${product.sku} at ${location.code}.`,
  });

  return {
    reservation: (await db.queryOne('SELECT * FROM inventory_reservations WHERE id = ?', [id])),
    balance: (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [balance.id])),
  };
}

export async function releaseReservation(db, ctx, reservationId) {
  await sweepExpiredReservations(db, ctx.workspace.id);
  const res = (await db.queryOne('SELECT * FROM inventory_reservations WHERE id = ? AND workspace_id = ?', [reservationId, ctx.workspace.id]));
  if (!res) throw new DomainError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
  if (res.status !== 'ACTIVE') {
    throw new DomainError(409, 'RESERVATION_NOT_ACTIVE', `Reservation is already ${res.status}.`);
  }
  const now = new Date().toISOString();
  (await db.execute(`UPDATE inventory_reservations SET status = 'RELEASED', updated_at = ? WHERE id = ?`, [now, res.id]));
  (await db.execute(`
    UPDATE inventory_balances
    SET reserved_quantity_scaled = MAX(0, reserved_quantity_scaled - ?), version = version + 1, updated_at = ?
    WHERE id = ?
  `, [res.quantity_scaled, now, res.balance_id]));

  await recordAudit(db, {
    workspaceId: ctx.workspace.id,
    actorUserId: ctx.user.id,
    actorRole: ctx.role,
    action: 'RESERVATION_RELEASED',
    entityType: 'inventory_reservation',
    entityId: res.id,
    summary: `Released reservation ${res.id} (${res.quantity_scaled / 1_000_000} units).`,
  });

  return {
    reservation: (await db.queryOne('SELECT * FROM inventory_reservations WHERE id = ?', [res.id])),
    balance: (await db.queryOne('SELECT * FROM inventory_balances WHERE id = ?', [res.balance_id])),
  };
}
