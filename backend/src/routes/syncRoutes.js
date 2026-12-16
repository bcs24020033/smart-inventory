import { DomainError } from '../domain/quantityMath.js';
import { CONFIRMED_POLICY, PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { canonicalPayloadHash, generateId, generateOpaqueToken, hashPassword } from '../security/crypto.js';
import {
  resolveWorkspaceContext,
  roleHasPermission,
  recordAudit,
  VALID_CUSTOM_PERMISSIONS,
} from '../security/rbac.js';
import { cloneRow, cloneRows, withTransaction } from '../db/connection.js';
import {
  sweepExpiredReservations,
  postStockMovement,
  approveOrRejectDisposal,
  postTransactionReversal,
  createReservation,
  releaseReservation,
} from '../services/inventoryService.js';
import {
  createTransfer,
  shipTransfer,
  receiveTransfer,
  approveTransferVariance,
} from '../services/transferService.js';

function parseExpectedVersion(request, payload) {
  const headerVal = request.headers['if-match'];
  if (headerVal !== undefined && headerVal !== null && String(headerVal).trim() !== '') {
    const parsed = Number(String(headerVal).replace(/"/g, '').trim());
    if (Number.isFinite(parsed)) return parsed;
  }
  if (payload?.expectedVersion !== undefined && payload?.expectedVersion !== null) {
    const parsed = Number(payload.expectedVersion);
    if (Number.isFinite(parsed)) return parsed;
  }
  return null;
}

function dispatchSyncMutation(db, ctx, operationType, payload, expectedVersion) {
  const op = String(operationType || '').toUpperCase();
  const requirePerm = (perm) => {
    if (!roleHasPermission(ctx.role, perm, ctx.customPermissions)) {
      throw new DomainError(403, 'FORBIDDEN', `Role ${ctx.role} lacks permission ${perm}.`);
    }
  };

  switch (op) {
    case 'STOCK_MOVEMENT':
    case 'STOCK_IN':
    case 'STOCK_OUT':
    case 'ADJUSTMENT':
    case 'DISPOSAL':
      requirePerm('inventory:move');
      return postStockMovement(db, ctx, {
        ...payload,
        transactionType: payload.transactionType || (op === 'STOCK_MOVEMENT' ? 'STOCK_IN' : op),
      });
    case 'DISPOSAL_DECISION':
      requirePerm('disposal:approve');
      return approveOrRejectDisposal(db, ctx, payload.transactionId, Boolean(payload.approve), payload.notes || '');
    case 'REVERSAL':
      requirePerm('reversal:post');
      return postTransactionReversal(db, ctx, payload);
    case 'RESERVATION_CREATE':
      requirePerm('inventory:reserve');
      return createReservation(db, ctx, payload);
    case 'RESERVATION_RELEASE':
      requirePerm('inventory:reserve');
      return releaseReservation(db, ctx, payload.reservationId);
    case 'TRANSFER_CREATE':
      requirePerm('transfer:manage');
      return createTransfer(db, ctx, payload);
    case 'TRANSFER_SHIP':
      requirePerm('transfer:manage');
      return shipTransfer(db, ctx, payload.transferId, payload.shipQuantityScaled);
    case 'TRANSFER_RECEIVE':
      requirePerm('transfer:manage');
      return receiveTransfer(db, ctx, payload.transferId, payload);
    case 'TRANSFER_VARIANCE_APPROVE':
      requirePerm('transfer:variance_approve');
      return approveTransferVariance(db, ctx, payload.transferId, payload.notes || '');
    case 'WAREHOUSE_CREATE': {
      requirePerm('warehouse:write');
      const now = new Date().toISOString();
      const id = payload.id || generateId('wh');
      const code = String(payload.code || '').trim().toUpperCase();
      const name = String(payload.name || '').trim();
      const address = String(payload.address || '').trim();
      if (!code || !name) {
        throw new DomainError(422, 'INVALID_INPUT', 'Warehouse code and name are required.');
      }
      db.prepare(`
        INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
      `).run(id, ctx.workspace.id, code, name, address, now, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_WAREHOUSE_CREATED',
        entityType: 'warehouse',
        entityId: id,
        summary: `Synced warehouse ${code} (${name}).`,
      });
      return { warehouse: cloneRow(db.prepare('SELECT * FROM warehouses WHERE id = ?').get(id)) };
    }
    case 'LOCATION_CREATE': {
      requirePerm('warehouse:write');
      const now = new Date().toISOString();
      const id = payload.id || generateId('loc');
      const warehouseId = String(payload.warehouseId || '').trim();
      const code = String(payload.code || '').trim().toUpperCase();
      const name = String(payload.name || '').trim();
      const zone = String(payload.zone || 'GENERAL').trim();
      const latitude = payload.latitude !== undefined && payload.latitude !== null ? Number(payload.latitude) : null;
      const longitude = payload.longitude !== undefined && payload.longitude !== null ? Number(payload.longitude) : null;
      if (!warehouseId || !code || !name) {
        throw new DomainError(422, 'INVALID_INPUT', 'warehouseId, code, and name are required.');
      }
      const wh = cloneRow(
        db.prepare('SELECT id FROM warehouses WHERE id = ? AND workspace_id = ?').get(warehouseId, ctx.workspace.id),
      );
      if (!wh) {
        throw new DomainError(404, 'WAREHOUSE_NOT_FOUND', 'Warehouse not found in this workspace.');
      }
      db.prepare(`
        INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
      `).run(id, ctx.workspace.id, warehouseId, code, name, zone, latitude, longitude, now, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_LOCATION_CREATED',
        entityType: 'storage_location',
        entityId: id,
        summary: `Synced location ${code} (${name}).`,
      });
      return { location: cloneRow(db.prepare('SELECT * FROM storage_locations WHERE id = ?').get(id)) };
    }
    case 'CATEGORY_CREATE': {
      requirePerm('catalog:write');
      const now = new Date().toISOString();
      const id = payload.id || generateId('cat');
      const name = String(payload.name || '').trim();
      if (!name) throw new DomainError(422, 'INVALID_INPUT', 'Category name required.');
      db.prepare(`
        INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
        VALUES (?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
      `).run(id, ctx.workspace.id, name, String(payload.description || ''), now, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_CATEGORY_CREATED',
        entityType: 'category',
        entityId: id,
        summary: `Synced category "${name}".`,
      });
      return { category: cloneRow(db.prepare('SELECT * FROM categories WHERE id = ?').get(id)) };
    }
    case 'CATEGORY_UPDATE': {
      requirePerm('catalog:write');
      const catId = String(payload.categoryId || payload.id || '').trim();
      const existing = cloneRow(
        db.prepare('SELECT * FROM categories WHERE id = ? AND workspace_id = ?').get(catId, ctx.workspace.id),
      );
      if (!existing) throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
      if (expectedVersion !== null && expectedVersion !== existing.version) {
        throw new DomainError(409, 'VERSION_CONFLICT', `Expected category version ${existing.version}, got ${expectedVersion}.`, {
          serverVersion: existing.version,
        });
      }
      const name = payload.name !== undefined ? String(payload.name).trim() : existing.name;
      const description = payload.description !== undefined ? String(payload.description).trim() : existing.description;
      const status = payload.status !== undefined ? String(payload.status).toUpperCase() : existing.status;
      if (!name || !['ACTIVE', 'ARCHIVED'].includes(status)) {
        throw new DomainError(422, 'INVALID_INPUT', 'Valid name and status required.');
      }
      const now = new Date().toISOString();
      db.prepare(`
        UPDATE categories SET name = ?, description = ?, status = ?, version = version + 1, updated_at = ?
        WHERE id = ?
      `).run(name, description, status, now, existing.id);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_CATEGORY_UPDATED',
        entityType: 'category',
        entityId: existing.id,
        summary: `Synced category update "${name}" (status=${status}).`,
      });
      return { category: cloneRow(db.prepare('SELECT * FROM categories WHERE id = ?').get(existing.id)) };
    }
    case 'PRODUCT_CREATE': {
      requirePerm('catalog:write');
      const now = new Date().toISOString();
      const id = payload.id || generateId('prod');
      const sku = String(payload.sku || '').trim().toUpperCase();
      const name = String(payload.name || '').trim();
      const categoryId = String(payload.categoryId || '').trim();
      const baseUnitId = String(payload.baseUnitId || 'uom_ea').trim();
      if (!sku || !name || !categoryId || !baseUnitId) {
        throw new DomainError(422, 'INVALID_INPUT', 'sku, name, categoryId, and baseUnitId required.');
      }
      // FAUD-CRIT-02: Enforce workspace tenant ownership of categoryId & valid non-packaging baseUnitId
      const cat = cloneRow(
        db.prepare('SELECT id FROM categories WHERE id = ? AND workspace_id = ?').get(categoryId, ctx.workspace.id),
      );
      if (!cat) {
        throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
      }
      const uom = cloneRow(db.prepare('SELECT * FROM units_of_measure WHERE id = ?').get(baseUnitId));
      if (!uom || uom.dimension === 'PACKAGING') {
        throw new DomainError(422, 'INVALID_BASE_UNIT', 'Product base unit must be a non-packaging UOM (D12).');
      }
      const allowFractional = payload.allowFractional ? 1 : 0;
      const maxDecimalPlaces = allowFractional ? Math.min(Math.max(Number(payload.maxDecimalPlaces || 2), 0), 6) : 0;
      db.prepare(`
        INSERT INTO products (
          id, workspace_id, category_id, sku, name, description, barcode,
          base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled,
          low_stock_threshold_scaled, image_url, status, version, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
      `).run(
        id, ctx.workspace.id, categoryId, sku, name, String(payload.description || ''),
        payload.barcode || null, baseUnitId, allowFractional, maxDecimalPlaces,
        payload.batchTrackingEnabled ? 1 : 0,
        Math.max(Number(payload.lowStockThresholdScaled ?? 10_000_000), 0), payload.imageUrl || null, now, now,
      );
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_PRODUCT_CREATED',
        entityType: 'product',
        entityId: id,
        summary: `Synced new product ${sku} (${name}).`,
      });
      return { product: cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(id)) };
    }
    case 'PRODUCT_UPDATE': {
      requirePerm('catalog:write');
      const prodId = String(payload.productId || payload.id || '').trim();
      const existing = cloneRow(
        db.prepare('SELECT * FROM products WHERE id = ? AND workspace_id = ?').get(prodId, ctx.workspace.id),
      );
      if (!existing) throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
      if (expectedVersion !== null && expectedVersion !== existing.version) {
        throw new DomainError(409, 'VERSION_CONFLICT', `Expected product version ${existing.version}, got ${expectedVersion}.`, {
          serverVersion: existing.version,
        });
      }
      const nextBatchTracking =
        payload.batchTrackingEnabled !== undefined ? (payload.batchTrackingEnabled ? 1 : 0) : existing.batch_tracking_enabled;
      if (
        PROVISIONAL_TIER2_POLICY.POLICY_GAP_INV_01_LOCK_BATCH_TRACKING_AFTER_USE &&
        nextBatchTracking !== existing.batch_tracking_enabled
      ) {
        const balCount = Number(db.prepare('SELECT COUNT(*) AS cnt FROM inventory_balances WHERE product_id = ?').get(existing.id).cnt);
        const batchCount = Number(db.prepare('SELECT COUNT(*) AS cnt FROM physical_batches WHERE product_id = ?').get(existing.id).cnt);
        const txCount = Number(db.prepare('SELECT COUNT(*) AS cnt FROM stock_transactions WHERE product_id = ?').get(existing.id).cnt);
        if (balCount > 0 || batchCount > 0 || txCount > 0) {
          throw new DomainError(409, 'BATCH_TRACKING_LOCKED', 'Cannot toggle batch_tracking_enabled after use (POLICY-GAP-INV-01).');
        }
      }
      const categoryId = payload.categoryId ?? existing.category_id;
      const cat = cloneRow(db.prepare('SELECT id FROM categories WHERE id = ? AND workspace_id = ?').get(categoryId, ctx.workspace.id));
      if (!cat) throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
      const name = payload.name !== undefined ? String(payload.name).trim() : existing.name;
      const description = payload.description !== undefined ? String(payload.description).trim() : existing.description;
      const barcode = payload.barcode !== undefined ? (payload.barcode ? String(payload.barcode).trim() : null) : existing.barcode;
      const lowStockThresholdScaled =
        payload.lowStockThresholdScaled !== undefined ? Math.max(Number(payload.lowStockThresholdScaled), 0) : existing.low_stock_threshold_scaled;
      const imageUrl = payload.imageUrl !== undefined ? payload.imageUrl : existing.image_url;
      const status = payload.status !== undefined ? String(payload.status).toUpperCase() : existing.status;
      if (!name || !['ACTIVE', 'ARCHIVED'].includes(status)) {
        throw new DomainError(422, 'INVALID_INPUT', 'Valid product name and status required.');
      }
      const now = new Date().toISOString();
      db.prepare(`
        UPDATE products
        SET category_id = ?, name = ?, description = ?, barcode = ?,
            batch_tracking_enabled = ?, low_stock_threshold_scaled = ?,
            image_url = ?, status = ?, version = version + 1, updated_at = ?
        WHERE id = ?
      `).run(categoryId, name, description, barcode, nextBatchTracking, lowStockThresholdScaled, imageUrl, status, now, existing.id);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_PRODUCT_UPDATED',
        entityType: 'product',
        entityId: existing.id,
        summary: `Synced product update ${existing.sku} (${name}, status=${status}).`,
      });
      return { product: cloneRow(db.prepare('SELECT * FROM products WHERE id = ?').get(existing.id)) };
    }
    case 'PACKAGING_CREATE': {
      requirePerm('catalog:write');
      const productId = String(payload.productId || '').trim();
      const product = cloneRow(
        db.prepare('SELECT * FROM products WHERE id = ? AND workspace_id = ?').get(productId, ctx.workspace.id),
      );
      if (!product) throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
      const packagingUnitId = String(payload.packagingUnitId || '').trim();
      const num = Number(payload.conversionNumerator);
      const den = Number(payload.conversionDenominator ?? 1);
      if (!packagingUnitId || !Number.isSafeInteger(num) || !Number.isSafeInteger(den) || num <= 0 || den <= 0) {
        throw new DomainError(422, 'INVALID_PACKAGING', 'packagingUnitId and positive integer ratio required.');
      }
      const uom = cloneRow(db.prepare('SELECT * FROM units_of_measure WHERE id = ?').get(packagingUnitId));
      if (!uom || uom.dimension !== 'PACKAGING') {
        throw new DomainError(422, 'INVALID_PACKAGING_UNIT', 'Packaging requires a PACKAGING dimension UOM (D12).');
      }
      const now = new Date().toISOString();
      const id = payload.id || generateId('pkg');
      const prev = cloneRow(
        db.prepare(`
          SELECT * FROM product_packaging_configurations
          WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
        `).get(ctx.workspace.id, product.id, packagingUnitId),
      );
      const nextVersion = prev ? Number(prev.version) + 1 : 1;
      if (prev) {
        db.prepare('UPDATE product_packaging_configurations SET is_active = 0, effective_to = ? WHERE id = ?').run(now, prev.id);
      }
      db.prepare(`
        INSERT INTO product_packaging_configurations (
          id, workspace_id, product_id, packaging_unit_id,
          conversion_numerator, conversion_denominator, version, is_active, effective_from, effective_to
        ) VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?, NULL)
      `).run(id, ctx.workspace.id, product.id, packagingUnitId, num, den, nextVersion, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_PACKAGING_CREATED',
        entityType: 'product_packaging_configuration',
        entityId: id,
        summary: `Synced packaging v${nextVersion} (${uom.code}=${num}/${den}) for ${product.sku}.`,
      });
      return { packaging: cloneRow(db.prepare('SELECT * FROM product_packaging_configurations WHERE id = ?').get(id)) };
    }
    case 'BATCH_CREATE': {
      requirePerm('catalog:write');
      const productId = String(payload.productId || '').trim();
      const batchNumber = String(payload.batchNumber || '').trim();
      if (!productId || !batchNumber) {
        throw new DomainError(422, 'INVALID_INPUT', 'productId and batchNumber are required.');
      }
      const product = cloneRow(
        db.prepare('SELECT * FROM products WHERE id = ? AND workspace_id = ?').get(productId, ctx.workspace.id),
      );
      if (!product) throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
      if (!product.batch_tracking_enabled) {
        throw new DomainError(422, 'BATCH_TRACKING_DISABLED', 'Product does not have batch tracking enabled.');
      }
      const id = payload.id || generateId('batch');
      const now = new Date().toISOString();
      db.prepare(`
        INSERT INTO physical_batches (
          id, workspace_id, product_id, batch_number, manufactured_date, expiry_date,
          is_quarantined, quarantine_reason, version, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, 0, NULL, 1, ?, ?)
      `).run(id, ctx.workspace.id, productId, batchNumber, payload.manufacturedDate || null, payload.expiryDate || null, now, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_BATCH_CREATED',
        entityType: 'physical_batch',
        entityId: id,
        summary: `Synced batch ${batchNumber} for product ${product.sku}.`,
      });
      return { batch: cloneRow(db.prepare('SELECT * FROM physical_batches WHERE id = ?').get(id)) };
    }
    case 'BATCH_QUARANTINE': {
      requirePerm('batch:quarantine');
      const now = new Date().toISOString();
      const batch = cloneRow(
        db.prepare('SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ?').get(payload.batchId, ctx.workspace.id),
      );
      if (!batch) throw new DomainError(404, 'BATCH_NOT_FOUND', 'Batch not found.');
      if (expectedVersion !== null && expectedVersion !== batch.version) {
        throw new DomainError(409, 'VERSION_CONFLICT', `Expected batch version ${batch.version}, got ${expectedVersion}.`, {
          serverVersion: batch.version,
        });
      }
      const isQuarantined = payload.isQuarantined ? 1 : 0;
      const reason = isQuarantined ? String(payload.reason || 'Quality hold').trim() : null;
      db.prepare(`UPDATE physical_batches SET is_quarantined = ?, quarantine_reason = ?, version = version + 1, updated_at = ? WHERE id = ?`)
        .run(isQuarantined, reason, now, batch.id);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: isQuarantined ? 'SYNC_BATCH_QUARANTINED' : 'SYNC_BATCH_RELEASED',
        entityType: 'physical_batch',
        entityId: batch.id,
        summary: isQuarantined
          ? `Synced quarantine on batch ${batch.batch_number}: ${reason}`
          : `Synced quarantine release on batch ${batch.batch_number}.`,
      });
      return { batch: cloneRow(db.prepare('SELECT * FROM physical_batches WHERE id = ?').get(batch.id)) };
    }
    case 'MEMBER_INVITE': {
      requirePerm('member:manage');
      const email = String(payload.email || '').trim().toLowerCase();
      const displayName = String(payload.displayName || email.split('@')[0] || 'Member').trim();
      const role = String(payload.role || 'STAFF').toUpperCase();
      const customRoleId = payload.customRoleId || null;
      if (!email || !CONFIRMED_POLICY.BUILT_IN_ROLES.includes(role)) {
        throw new DomainError(422, 'INVALID_INPUT', 'Valid email and role required.');
      }
      if (role === 'OWNER' && ctx.role !== 'OWNER') {
        throw new DomainError(403, 'OWNER_REQUIRED', 'Only OWNER may assign the OWNER role.');
      }
      const now = new Date().toISOString();
      let targetUser = cloneRow(db.prepare('SELECT * FROM users WHERE LOWER(email) = LOWER(?)').get(email));
      if (!targetUser) {
        const uid = generateId('usr');
        const tempPassword = generateOpaqueToken('onboard');
        db.prepare(`
          INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at)
          VALUES (?, ?, ?, ?, 1, ?, ?)
        `).run(uid, email, displayName, hashPassword(tempPassword), now, now);
        targetUser = cloneRow(db.prepare('SELECT * FROM users WHERE id = ?').get(uid));
      }
      const activeExisting = cloneRow(
        db.prepare(`SELECT id FROM workspace_memberships WHERE workspace_id = ? AND user_id = ? AND status = 'ACTIVE'`)
          .get(ctx.workspace.id, targetUser.id),
      );
      if (activeExisting) {
        throw new DomainError(409, 'MEMBER_ALREADY_ACTIVE', 'User already has an active membership in this workspace.');
      }
      if (customRoleId) {
        const cr = cloneRow(db.prepare('SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?').get(customRoleId, ctx.workspace.id));
        if (!cr) throw new DomainError(404, 'CUSTOM_ROLE_NOT_FOUND', 'Custom role not found in this workspace.');
      }
      const memberId = payload.id || generateId('mem');
      db.prepare(`
        INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?)
      `).run(memberId, ctx.workspace.id, targetUser.id, role, customRoleId, ctx.user.id, now, now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_MEMBER_INVITED',
        entityType: 'workspace_membership',
        entityId: memberId,
        summary: `Synced invite for ${email} as ${role}.`,
      });
      return { member: cloneRow(db.prepare('SELECT * FROM workspace_memberships WHERE id = ?').get(memberId)) };
    }
    case 'MEMBER_ROLE_UPDATE':
    case 'MEMBER_REVOKE': {
      requirePerm('member:manage');
      const memberId = String(payload.memberId || payload.membershipId || '').trim();
      const target = cloneRow(
        db.prepare('SELECT * FROM workspace_memberships WHERE id = ? AND workspace_id = ?').get(memberId, ctx.workspace.id),
      );
      if (!target) throw new DomainError(404, 'MEMBER_NOT_FOUND', 'Membership not found in this workspace.');
      const nextRole = payload.role ? String(payload.role).toUpperCase() : target.role;
      const nextStatus = op === 'MEMBER_REVOKE' ? 'REVOKED' : (payload.status ? String(payload.status).toUpperCase() : target.status);
      const rawCustomRoleId = payload.customRoleId !== undefined ? payload.customRoleId : target.custom_role_id;
      const nextCustomRoleId = rawCustomRoleId && String(rawCustomRoleId).trim() !== '' ? String(rawCustomRoleId).trim() : null;

      if (!CONFIRMED_POLICY.BUILT_IN_ROLES.includes(nextRole) || !['ACTIVE', 'REVOKED'].includes(nextStatus)) {
        throw new DomainError(422, 'INVALID_INPUT', 'Invalid role or status.');
      }
      if ((target.role === 'OWNER' || nextRole === 'OWNER') && ctx.role !== 'OWNER') {
        throw new DomainError(403, 'OWNER_REQUIRED', 'Only OWNER may modify OWNER memberships.');
      }
      if (nextCustomRoleId) {
        const cr = cloneRow(db.prepare('SELECT id FROM custom_roles WHERE id = ? AND workspace_id = ?').get(nextCustomRoleId, ctx.workspace.id));
        if (!cr) throw new DomainError(404, 'CUSTOM_ROLE_NOT_FOUND', 'Custom role not found in this workspace.');
      }
      if (
        PROVISIONAL_TIER2_POLICY.OPEN_WS_08_PROTECT_SOLE_OWNER &&
        target.role === 'OWNER' &&
        target.status === 'ACTIVE' &&
        (nextRole !== 'OWNER' || nextStatus === 'REVOKED')
      ) {
        const owners = db
          .prepare(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND role = 'OWNER' AND status = 'ACTIVE'`)
          .get(ctx.workspace.id);
        if (Number(owners.cnt) <= 1) {
          throw new DomainError(409, 'SOLE_OWNER_PROTECTED', 'Cannot demote or revoke the sole active OWNER (OPEN-WS-08).');
        }
      }
      const now = new Date().toISOString();
      db.prepare(`UPDATE workspace_memberships SET role = ?, custom_role_id = ?, status = ?, updated_at = ? WHERE id = ?`)
        .run(nextRole, nextCustomRoleId, nextStatus, now, target.id);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: nextStatus === 'REVOKED' ? 'SYNC_MEMBER_REVOKED' : 'SYNC_MEMBER_UPDATED',
        entityType: 'workspace_membership',
        entityId: target.id,
        summary: `Synced membership ${target.id} -> role=${nextRole}, status=${nextStatus}.`,
      });
      return { member: cloneRow(db.prepare('SELECT * FROM workspace_memberships WHERE id = ?').get(target.id)) };
    }
    case 'CUSTOM_ROLE_CREATE': {
      requirePerm('role:manage');
      const name = String(payload.name || '').trim();
      const description = String(payload.description || '').trim();
      const rawPerms = Array.isArray(payload.permissions) ? payload.permissions : [];
      const permissions = [...new Set(rawPerms.map((p) => String(p || '').trim()).filter(Boolean))];
      if (!name || permissions.length === 0) {
        throw new DomainError(422, 'INVALID_INPUT', 'Custom role name and non-empty permissions required.');
      }
      const invalidPerms = permissions.filter((p) => !VALID_CUSTOM_PERMISSIONS.has(p));
      if (invalidPerms.length > 0) {
        throw new DomainError(422, 'INVALID_PERMISSION', `Invalid custom-role permissions: ${invalidPerms.join(', ')}.`);
      }
      const id = payload.id || generateId('crole');
      const now = new Date().toISOString();
      db.prepare(`
        INSERT INTO custom_roles (id, workspace_id, name, description, permissions_json, created_at)
        VALUES (?, ?, ?, ?, ?, ?)
      `).run(id, ctx.workspace.id, name, description, JSON.stringify(permissions), now);
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_CUSTOM_ROLE_CREATED',
        entityType: 'custom_role',
        entityId: id,
        summary: `Synced custom role "${name}".`,
      });
      const roleRow = cloneRow(db.prepare('SELECT * FROM custom_roles WHERE id = ?').get(id));
      return { customRole: { ...roleRow, permissions } };
    }
    case 'WORKSPACE_STATUS': {
      if (ctx.role !== 'OWNER') {
        throw new DomainError(403, 'OWNER_REQUIRED', 'Only OWNER may change workspace lifecycle status (RBAC-01).');
      }
      const targetStatus = String(payload.status || '').toUpperCase();
      if (!['ACTIVE', 'ARCHIVED', 'DELETED'].includes(targetStatus)) {
        throw new DomainError(422, 'INVALID_STATUS', 'Status must be ACTIVE, ARCHIVED, or DELETED.');
      }
      if (ctx.workspace.status === 'DELETED') {
        throw new DomainError(410, 'WORKSPACE_DELETED', 'DELETED workspace is terminal (D09).');
      }
      const now = new Date().toISOString();
      db.prepare('UPDATE workspaces SET status = ?, version = version + 1, updated_at = ? WHERE id = ?').run(
        targetStatus,
        now,
        ctx.workspace.id,
      );
      recordAudit(db, {
        workspaceId: ctx.workspace.id,
        actorUserId: ctx.user.id,
        actorRole: ctx.role,
        action: 'SYNC_WORKSPACE_STATUS_CHANGED',
        entityType: 'workspace',
        entityId: ctx.workspace.id,
        summary: `Synced workspace status change ${ctx.workspace.status} -> ${targetStatus}.`,
      });
      return { workspace: cloneRow(db.prepare('SELECT * FROM workspaces WHERE id = ?').get(ctx.workspace.id)) };
    }
    case 'NOTIFICATION_READ': {
      const notifId = String(payload.notificationId || '').trim();
      const notif = cloneRow(
        db.prepare('SELECT id FROM notifications WHERE id = ? AND workspace_id = ?').get(notifId, ctx.workspace.id),
      );
      if (!notif) throw new DomainError(404, 'NOTIFICATION_NOT_FOUND', 'Notification not found in this workspace.');
      db.prepare('INSERT OR IGNORE INTO notification_reads (notification_id, user_id, read_at) VALUES (?, ?, ?)').run(
        notif.id,
        ctx.user.id,
        new Date().toISOString(),
      );
      return { notificationId: notif.id, read: true };
    }
    default:
      throw new DomainError(400, 'UNSUPPORTED_OPERATION', `Unsupported sync operationType: ${op}`);
  }
}

export function registerSyncRoutes(app, { db, env }) {
  // Authoritative workspace snapshot pull (supports full & incremental ?since= cursor sync)
  app.get('/api/v1/sync/pull', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false });
    withTransaction(db, () => sweepExpiredReservations(db, ctx.workspace.id));
    const wsId = ctx.workspace.id;
    const serverTimestamp = new Date().toISOString();
    const rawSince = String(request.query?.since || '').trim();
    const isIncremental = rawSince.length > 0 && !Number.isNaN(Date.parse(rawSince));
    const since = isIncremental ? rawSince : null;
    const deviceId = String(
      request.query?.deviceId || request.headers['x-device-id'] || '',
    ).trim();

    if (deviceId) {
      db.prepare(`
        INSERT INTO sync_cursors (id, workspace_id, user_id, device_id, last_pulled_at, last_server_seq, updated_at)
        VALUES (?, ?, ?, ?, ?, 1, ?)
        ON CONFLICT(workspace_id, user_id, device_id) DO UPDATE SET
          last_pulled_at = excluded.last_pulled_at,
          last_server_seq = sync_cursors.last_server_seq + 1,
          updated_at = excluded.updated_at
      `).run(
        generateId('sc'),
        wsId,
        ctx.user.id,
        deviceId,
        serverTimestamp,
        serverTimestamp,
      );
    }

    return reply.send({
      serverTimestamp,
      syncMode: isIncremental ? 'INCREMENTAL' : 'FULL',
      since,
      cursor: serverTimestamp,
      workspace: ctx.workspace,
      role: ctx.role,
      units: cloneRows(db.prepare('SELECT * FROM units_of_measure ORDER BY code ASC').all()),
      unitConversions: cloneRows(db.prepare('SELECT * FROM unit_conversions ORDER BY created_at ASC').all()),
      warehouses: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM warehouses WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM warehouses WHERE workspace_id = ?').all(wsId),
      ),
      locations: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM storage_locations WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM storage_locations WHERE workspace_id = ?').all(wsId),
      ),
      categories: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM categories WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM categories WHERE workspace_id = ?').all(wsId),
      ),
      products: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM products WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM products WHERE workspace_id = ?').all(wsId),
      ),
      packaging: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM product_packaging_configurations WHERE workspace_id = ? AND effective_from > ?').all(wsId, since)
          : db.prepare('SELECT * FROM product_packaging_configurations WHERE workspace_id = ?').all(wsId),
      ),
      batches: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM physical_batches WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM physical_batches WHERE workspace_id = ?').all(wsId),
      ),
      balances: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM inventory_balances WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM inventory_balances WHERE workspace_id = ?').all(wsId),
      ),
      reservations: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM inventory_reservations WHERE workspace_id = ? AND updated_at > ?').all(wsId, since)
          : db.prepare('SELECT * FROM inventory_reservations WHERE workspace_id = ?').all(wsId),
      ),
      transactions: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM stock_transactions WHERE workspace_id = ? AND created_at > ? ORDER BY created_at DESC LIMIT 200').all(wsId, since)
          : db.prepare('SELECT * FROM stock_transactions WHERE workspace_id = ? ORDER BY created_at DESC LIMIT 200').all(wsId),
      ),
      transfers: cloneRows(
        isIncremental
          ? db.prepare('SELECT * FROM stock_transfers WHERE workspace_id = ? AND updated_at > ? ORDER BY created_at DESC').all(wsId, since)
          : db.prepare('SELECT * FROM stock_transfers WHERE workspace_id = ? ORDER BY created_at DESC').all(wsId),
      ),
      members: cloneRows(
        isIncremental
          ? db.prepare(`
              SELECT m.*, u.email, u.display_name
              FROM workspace_memberships m JOIN users u ON u.id = m.user_id
              WHERE m.workspace_id = ? AND m.updated_at > ?
            `).all(wsId, since)
          : db.prepare(`
              SELECT m.*, u.email, u.display_name
              FROM workspace_memberships m JOIN users u ON u.id = m.user_id
              WHERE m.workspace_id = ?
            `).all(wsId),
      ),
      customRoles: cloneRows(db.prepare('SELECT * FROM custom_roles WHERE workspace_id = ?').all(wsId)),
      notifications: cloneRows(
        isIncremental
          ? db.prepare(`
              SELECT n.*, CASE WHEN nr.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_read
              FROM notifications n
              LEFT JOIN notification_reads nr ON nr.notification_id = n.id AND nr.user_id = ?
              WHERE n.workspace_id = ? AND n.created_at > ?
              ORDER BY n.created_at DESC LIMIT 100
            `).all(ctx.user.id, wsId, since)
          : db.prepare(`
              SELECT n.*, CASE WHEN nr.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_read
              FROM notifications n
              LEFT JOIN notification_reads nr ON nr.notification_id = n.id AND nr.user_id = ?
              WHERE n.workspace_id = ?
              ORDER BY n.created_at DESC LIMIT 100
            `).all(ctx.user.id, wsId),
      ),
      auditLogs: roleHasPermission(ctx.role, 'audit:read', ctx.customPermissions)
        ? cloneRows(
            isIncremental
              ? db.prepare('SELECT * FROM audit_logs WHERE workspace_id = ? AND created_at > ? ORDER BY created_at DESC LIMIT 100').all(wsId, since)
              : db.prepare('SELECT * FROM audit_logs WHERE workspace_id = ? ORDER BY created_at DESC LIMIT 100').all(wsId),
          )
        : [],
    });
  });

  // Idempotent Sync Mutation Endpoint (D24, D26, D27, IETF Idempotency-Key)
  app.post('/api/v1/sync/mutations', async (request, reply) => {
    const body = request.body || {};
    const operationType = String(body.operationType || '').trim();
    const payload = body.payload || {};
    const opUpper = operationType.toUpperCase();

    const ctx = resolveWorkspaceContext(request, db, env, {
      requireActive: opUpper !== 'WORKSPACE_STATUS' && opUpper !== 'NOTIFICATION_READ',
    });

    const idempotencyKey = String(request.headers['idempotency-key'] || '').trim();
    if (!idempotencyKey || idempotencyKey.length < 8) {
      throw new DomainError(400, 'MISSING_IDEMPOTENCY_KEY', 'Idempotency-Key header (min 8 chars) is required (D24).');
    }

    if (!operationType) {
      throw new DomainError(400, 'MISSING_OPERATION_TYPE', 'operationType is required.');
    }

    // FAUD-MED-04: X-Payload-Hash is mandatory
    const headerHash = request.headers['x-payload-hash'] ? String(request.headers['x-payload-hash']).trim().toLowerCase() : null;
    if (!headerHash) {
      throw new DomainError(400, 'MISSING_PAYLOAD_HASH', 'X-Payload-Hash header is required for sync mutations (D24).');
    }

    const computedHash = canonicalPayloadHash({ operationType, payload });
    if (headerHash !== computedHash) {
      throw new DomainError(
        422,
        'PAYLOAD_HASH_MISMATCH',
        'X-Payload-Hash header does not match canonical payload hash (D24).',
      );
    }

    const existing = cloneRow(
      db.prepare('SELECT * FROM sync_idempotency_keys WHERE idempotency_key = ?').get(idempotencyKey),
    );
    if (existing) {
      if (existing.workspace_id !== ctx.workspace.id) {
        throw new DomainError(403, 'IDEMPOTENCY_KEY_SCOPE_MISMATCH', 'Idempotency-Key belongs to another workspace.');
      }
      if (existing.payload_hash !== computedHash) {
        throw new DomainError(
          409,
          'IDEMPOTENCY_PAYLOAD_MISMATCH',
          'Idempotency-Key was previously used with a different payload (D24/D27).',
        );
      }
      if (existing.state === 'PROCESSING') {
        return reply.code(409).send({
          error: 'MUTATION_IN_PROGRESS',
          message: 'Mutation with this Idempotency-Key is currently processing.',
        });
      }
      const cached = JSON.parse(existing.response_json || '{}');
      return reply.code(existing.status_code || 200).send({
        ...cached,
        syncAck: {
          ...(cached.syncAck || {}),
          idempotencyKey,
          replayed: true,
        },
      });
    }

    const expectedVersion = parseExpectedVersion(request, payload);
    const now = new Date().toISOString();
    // Claim key in PROCESSING state before executing mutation
    db.prepare(`
      INSERT INTO sync_idempotency_keys (
        idempotency_key, workspace_id, user_id, operation_type, payload_hash, state, status_code, response_json, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, 'PROCESSING', NULL, NULL, ?, ?)
    `).run(idempotencyKey, ctx.workspace.id, ctx.user.id, operationType, computedHash, now, now);

    try {
      const data = withTransaction(db, () =>
        dispatchSyncMutation(db, ctx, operationType, payload, expectedVersion),
      );
      const responsePayload = {
        ok: true,
        operationType,
        data,
        syncAck: {
          idempotencyKey,
          replayed: false,
          serverTimestamp: new Date().toISOString(),
          entityVersion:
            data?.balance?.version ??
            data?.transfer?.version ??
            data?.product?.version ??
            data?.batch?.version ??
            data?.category?.version ??
            data?.workspace?.version ??
            1,
        },
      };
      db.prepare(`
        UPDATE sync_idempotency_keys
        SET state = 'COMPLETED', status_code = 200, response_json = ?, updated_at = ?
        WHERE idempotency_key = ?
      `).run(JSON.stringify(responsePayload), new Date().toISOString(), idempotencyKey);

      return reply.code(200).send(responsePayload);
    } catch (err) {
      const status = err instanceof DomainError ? err.statusCode : 500;
      const errBody = {
        error: err instanceof DomainError ? err.code : 'INTERNAL_ERROR',
        message: err.message,
      };
      if (status >= 500) {
        db.prepare('DELETE FROM sync_idempotency_keys WHERE idempotency_key = ?').run(idempotencyKey);
      } else {
        db.prepare(`
          UPDATE sync_idempotency_keys
          SET state = 'FAILED', status_code = ?, response_json = ?, updated_at = ?
          WHERE idempotency_key = ?
        `).run(status, JSON.stringify(errBody), new Date().toISOString(), idempotencyKey);
      }
      throw err;
    }
  });
}
