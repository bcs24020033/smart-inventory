import { DomainError } from '../domain/quantityMath.js';
import { PROVISIONAL_TIER2_POLICY } from '../config/policy.js';
import { generateId } from '../security/crypto.js';
import { withAuthorizedWorkspace, recordAudit } from '../security/rbac.js';

export function registerCatalogRoutes(app, { db, env }) {
  // Global UOMs & Physical Unit Conversions (D12-D14)
  app.get('/api/v1/units', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (_ctx, tx) => {
        const units = await tx.queryAll('SELECT * FROM units_of_measure ORDER BY code ASC');
        const conversions = await tx.queryAll('SELECT * FROM unit_conversions ORDER BY created_at ASC');
        return { units, conversions };
      },
    );
    return reply.send(result);
  });

  app.post('/api/v1/unit-conversions', async (request, reply) => {
    const conversion = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const { sourceUnitId, targetUnitId, ratioNumerator, ratioDenominator } = request.body || {};
        const num = Number(ratioNumerator);
        const den = Number(ratioDenominator);
        if (!sourceUnitId || !targetUnitId || sourceUnitId === targetUnitId || !Number.isSafeInteger(num) || !Number.isSafeInteger(den) || num <= 0 || den <= 0) {
          throw new DomainError(422, 'INVALID_CONVERSION', 'Distinct units and positive integer numerator/denominator required.');
        }
        const src = await tx.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [sourceUnitId]);
        const dst = await tx.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [targetUnitId]);
        if (!src || !dst) {
          throw new DomainError(404, 'UNIT_NOT_FOUND', 'Source or target unit does not exist.');
        }
        if (src.dimension === 'PACKAGING' || dst.dimension === 'PACKAGING') {
          throw new DomainError(422, 'PACKAGING_DIMENSION_FORBIDDEN', 'Packaging units must use ProductPackagingConfiguration, not physical UnitConversion (D12).');
        }
        if (src.dimension !== dst.dimension) {
          throw new DomainError(422, 'INCOMPATIBLE_UNIT_DIMENSION', `Cannot convert ${src.dimension} to ${dst.dimension} (D12).`);
        }
        const id = generateId('conv');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO unit_conversions (id, source_unit_id, target_unit_id, ratio_numerator, ratio_denominator, created_at)
          VALUES (?, ?, ?, ?, ?, ?)
        `, [id, sourceUnitId, targetUnitId, num, den, now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'UNIT_CONVERSION_CREATED',
          entityType: 'unit_conversion',
          entityId: id,
          summary: `Created physical conversion ${src.code} -> ${dst.code} (${num}/${den}).`,
        });
        return await tx.queryOne('SELECT * FROM unit_conversions WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ conversion });
  });

  // Warehouses & Locations
  app.get('/api/v1/warehouses', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        const warehouses = await tx.queryAll('SELECT * FROM warehouses WHERE workspace_id = ? ORDER BY code ASC', [ctx.workspace.id]);
        const locations = await tx.queryAll('SELECT * FROM storage_locations WHERE workspace_id = ? ORDER BY code ASC', [ctx.workspace.id]);
        return { warehouses, locations };
      },
    );
    return reply.send(result);
  });

  app.post('/api/v1/warehouses', async (request, reply) => {
    const warehouse = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'warehouse:write' },
      async (ctx, tx) => {
        const code = String(request.body?.code || '').trim().toUpperCase();
        const name = String(request.body?.name || '').trim();
        const address = String(request.body?.address || '').trim();
        if (!code || !name) {
          throw new DomainError(400, 'INVALID_INPUT', 'Warehouse code and name are required.');
        }
        const id = generateId('wh');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at)
          VALUES (?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
        `, [id, ctx.workspace.id, code, name, address, now, now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'WAREHOUSE_CREATED',
          entityType: 'warehouse',
          entityId: id,
          summary: `Created warehouse ${code} (${name}).`,
        });
        return await tx.queryOne('SELECT * FROM warehouses WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ warehouse });
  });

  app.post('/api/v1/locations', async (request, reply) => {
    const location = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'warehouse:write' },
      async (ctx, tx) => {
        const warehouseId = String(request.body?.warehouseId || '').trim();
        const code = String(request.body?.code || '').trim().toUpperCase();
        const name = String(request.body?.name || '').trim();
        const zone = String(request.body?.zone || 'GENERAL').trim();
        const latitude = request.body?.latitude !== undefined && request.body?.latitude !== null ? Number(request.body.latitude) : null;
        const longitude = request.body?.longitude !== undefined && request.body?.longitude !== null ? Number(request.body.longitude) : null;
        if (!warehouseId || !code || !name) {
          throw new DomainError(400, 'INVALID_INPUT', 'warehouseId, code, and name are required.');
        }
        const wh = await tx.queryOne('SELECT id FROM warehouses WHERE id = ? AND workspace_id = ?', [warehouseId, ctx.workspace.id]);
        if (!wh) {
          throw new DomainError(404, 'WAREHOUSE_NOT_FOUND', 'Warehouse not found in this workspace.');
        }
        const id = generateId('loc');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
        `, [id, ctx.workspace.id, warehouseId, code, name, zone, latitude, longitude, now, now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'LOCATION_CREATED',
          entityType: 'storage_location',
          entityId: id,
          summary: `Created storage location ${code} (${name}).`,
        });
        return await tx.queryOne('SELECT * FROM storage_locations WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ location });
  });

  // Categories
  app.get('/api/v1/categories', async (request, reply) => {
    const categories = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        await tx.queryAll('SELECT * FROM categories WHERE workspace_id = ? ORDER BY name ASC', [ctx.workspace.id]),
    );
    return reply.send({ categories });
  });

  app.post('/api/v1/categories', async (request, reply) => {
    const category = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const name = String(request.body?.name || '').trim();
        const description = String(request.body?.description || '').trim();
        if (!name) {
          throw new DomainError(400, 'INVALID_INPUT', 'Category name is required.');
        }
        const id = generateId('cat');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at)
          VALUES (?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
        `, [id, ctx.workspace.id, name, description, now, now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'CATEGORY_CREATED',
          entityType: 'category',
          entityId: id,
          summary: `Created category "${name}".`,
        });
        return await tx.queryOne('SELECT * FROM categories WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ category });
  });

  app.patch('/api/v1/categories/:categoryId', async (request, reply) => {
    const category = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const existing = await tx.queryOne('SELECT * FROM categories WHERE id = ? AND workspace_id = ?', [request.params.categoryId, ctx.workspace.id]);
        if (!existing) {
          throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
        }
        const name = request.body?.name !== undefined ? String(request.body.name).trim() : existing.name;
        const description = request.body?.description !== undefined ? String(request.body.description).trim() : existing.description;
        const status = request.body?.status !== undefined ? String(request.body.status).toUpperCase() : existing.status;
        if (!name || !['ACTIVE', 'ARCHIVED'].includes(status)) {
          throw new DomainError(400, 'INVALID_INPUT', 'Valid name and status (ACTIVE/ARCHIVED) required.');
        }
        const now = new Date().toISOString();
        await tx.execute(`
          UPDATE categories SET name = ?, description = ?, status = ?, version = version + 1, updated_at = ?
          WHERE id = ?
        `, [name, description, status, now, existing.id]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: status === 'ARCHIVED' ? 'CATEGORY_ARCHIVED' : 'CATEGORY_UPDATED',
          entityType: 'category',
          entityId: existing.id,
          summary: `Updated category "${name}" (status=${status}).`,
        });
        return await tx.queryOne('SELECT * FROM categories WHERE id = ?', [existing.id]);
      },
    );
    return reply.send({ category });
  });

  // Products
  app.get('/api/v1/products', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        const products = await tx.queryAll('SELECT * FROM products WHERE workspace_id = ? ORDER BY name ASC', [ctx.workspace.id]);
        const packaging = await tx.queryAll('SELECT * FROM product_packaging_configurations WHERE workspace_id = ? ORDER BY version DESC', [ctx.workspace.id]);
        return { products, packaging };
      },
    );
    return reply.send(result);
  });

  app.post('/api/v1/products', async (request, reply) => {
    const product = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const body = request.body || {};
        const sku = String(body.sku || '').trim().toUpperCase();
        const name = String(body.name || '').trim();
        const categoryId = String(body.categoryId || '').trim();
        const baseUnitId = String(body.baseUnitId || '').trim();
        const barcode = body.barcode ? String(body.barcode).trim() : null;
        const description = String(body.description || '').trim();
        const allowFractional = body.allowFractional ? 1 : 0;
        const maxDecimalPlaces = allowFractional ? Math.min(Math.max(Number(body.maxDecimalPlaces || 2), 0), 6) : 0;
        const batchTrackingEnabled = body.batchTrackingEnabled ? 1 : 0;
        const lowStockThresholdScaled = Math.max(Number(body.lowStockThresholdScaled ?? 10_000_000), 0);
        const imageUrl = body.imageUrl ? String(body.imageUrl).trim() : null;

        if (!sku || !name || !categoryId || !baseUnitId) {
          throw new DomainError(400, 'INVALID_INPUT', 'sku, name, categoryId, and baseUnitId are required.');
        }
        const cat = await tx.queryOne('SELECT id FROM categories WHERE id = ? AND workspace_id = ?', [categoryId, ctx.workspace.id]);
        if (!cat) {
          throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
        }
        const uom = await tx.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [baseUnitId]);
        if (!uom || uom.dimension === 'PACKAGING') {
          throw new DomainError(422, 'INVALID_BASE_UNIT', 'Product base unit must be a non-packaging physical/count UOM (D12).');
        }

        const id = generateId('prod');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO products (
            id, workspace_id, category_id, sku, name, description, barcode,
            base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled,
            low_stock_threshold_scaled, image_url, status, version, created_at, updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', 1, ?, ?)
        `, [id, ctx.workspace.id, categoryId, sku, name, description, barcode,
          baseUnitId, allowFractional, maxDecimalPlaces, batchTrackingEnabled,
          lowStockThresholdScaled, imageUrl, now, now]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'PRODUCT_CREATED',
          entityType: 'product',
          entityId: id,
          summary: `Created product ${sku} (${name}).`,
        });
        return await tx.queryOne('SELECT * FROM products WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ product });
  });

  app.patch('/api/v1/products/:productId', async (request, reply) => {
    const product = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const existing = await tx.queryOne('SELECT * FROM products WHERE id = ? AND workspace_id = ?', [request.params.productId, ctx.workspace.id]);
        if (!existing) {
          throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
        }
        const body = request.body || {};
        const ifMatchVersion = request.headers['if-match'] ? Number(String(request.headers['if-match']).replace(/"/g, '')) : null;
        if (ifMatchVersion !== null && Number.isFinite(ifMatchVersion) && ifMatchVersion !== existing.version) {
          throw new DomainError(409, 'VERSION_CONFLICT', `Expected version ${existing.version}, got ${ifMatchVersion}.`, {
            serverVersion: existing.version,
          });
        }

        const nextBatchTracking =
          body.batchTrackingEnabled !== undefined ? (body.batchTrackingEnabled ? 1 : 0) : existing.batch_tracking_enabled;
        if (
          PROVISIONAL_TIER2_POLICY.POLICY_GAP_INV_01_LOCK_BATCH_TRACKING_AFTER_USE &&
          nextBatchTracking !== existing.batch_tracking_enabled
        ) {
          const balCount = Number(
            (await tx.queryOne('SELECT COUNT(*) AS cnt FROM inventory_balances WHERE product_id = ?', [existing.id])).cnt,
          );
          const batchCount = Number(
            (await tx.queryOne('SELECT COUNT(*) AS cnt FROM physical_batches WHERE product_id = ?', [existing.id])).cnt,
          );
          const txCount = Number(
            (await tx.queryOne('SELECT COUNT(*) AS cnt FROM stock_transactions WHERE product_id = ?', [existing.id])).cnt,
          );
          if (balCount > 0 || batchCount > 0 || txCount > 0) {
            throw new DomainError(
              409,
              'BATCH_TRACKING_LOCKED',
              'Cannot toggle batch_tracking_enabled after batches, balances, or transactions exist (POLICY-GAP-INV-01).',
            );
          }
        }

        const categoryId = body.categoryId ?? existing.category_id;
        const cat = await tx.queryOne('SELECT id FROM categories WHERE id = ? AND workspace_id = ?', [categoryId, ctx.workspace.id]);
        if (!cat) {
          throw new DomainError(404, 'CATEGORY_NOT_FOUND', 'Category not found in this workspace.');
        }

        const name = body.name !== undefined ? String(body.name).trim() : existing.name;
        const description = body.description !== undefined ? String(body.description).trim() : existing.description;
        const barcode = body.barcode !== undefined ? (body.barcode ? String(body.barcode).trim() : null) : existing.barcode;
        const lowStockThresholdScaled =
          body.lowStockThresholdScaled !== undefined ? Math.max(Number(body.lowStockThresholdScaled), 0) : existing.low_stock_threshold_scaled;
        const imageUrl = body.imageUrl !== undefined ? body.imageUrl : existing.image_url;
        const status = body.status !== undefined ? String(body.status).toUpperCase() : existing.status;
        if (!name || !['ACTIVE', 'ARCHIVED'].includes(status)) {
          throw new DomainError(400, 'INVALID_INPUT', 'Valid name and status (ACTIVE/ARCHIVED) required.');
        }

        const now = new Date().toISOString();
        await tx.execute(`
          UPDATE products
          SET category_id = ?, name = ?, description = ?, barcode = ?,
              batch_tracking_enabled = ?, low_stock_threshold_scaled = ?,
              image_url = ?, status = ?, version = version + 1, updated_at = ?
          WHERE id = ?
        `, [categoryId, name, description, barcode, nextBatchTracking, lowStockThresholdScaled, imageUrl, status, now, existing.id]);

        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: status === 'ARCHIVED' ? 'PRODUCT_ARCHIVED' : 'PRODUCT_UPDATED',
          entityType: 'product',
          entityId: existing.id,
          summary: `Updated product ${existing.sku} (${name}, status=${status}).`,
        });
        return await tx.queryOne('SELECT * FROM products WHERE id = ?', [existing.id]);
      },
    );
    return reply.send({ product });
  });

  // Versioned Packaging Configuration (D11 / Group B)
  app.post('/api/v1/products/:productId/packaging', async (request, reply) => {
    const packaging = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const product = await tx.queryOne('SELECT * FROM products WHERE id = ? AND workspace_id = ?', [request.params.productId, ctx.workspace.id]);
        if (!product) {
          throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
        }
        const packagingUnitId = String(request.body?.packagingUnitId || '').trim();
        const num = Number(request.body?.conversionNumerator);
        const den = Number(request.body?.conversionDenominator ?? 1);
        if (!packagingUnitId || !Number.isSafeInteger(num) || !Number.isSafeInteger(den) || num <= 0 || den <= 0) {
          throw new DomainError(422, 'INVALID_PACKAGING', 'packagingUnitId and positive integer ratio required.');
        }
        const uom = await tx.queryOne('SELECT * FROM units_of_measure WHERE id = ?', [packagingUnitId]);
        if (!uom || uom.dimension !== 'PACKAGING') {
          throw new DomainError(422, 'INVALID_PACKAGING_UNIT', 'Packaging configuration requires a PACKAGING dimension UOM (D12).');
        }

        const now = new Date().toISOString();
        const id = generateId('pkg');
        const prev = await tx.queryOne(`
          SELECT * FROM product_packaging_configurations
          WHERE workspace_id = ? AND product_id = ? AND packaging_unit_id = ? AND is_active = 1
        `, [ctx.workspace.id, product.id, packagingUnitId]);
        const nextVersion = prev ? Number(prev.version) + 1 : 1;
        if (prev) {
          await tx.execute(`
            UPDATE product_packaging_configurations SET is_active = 0, effective_to = ? WHERE id = ?
          `, [now, prev.id]);
        }
        await tx.execute(`
          INSERT INTO product_packaging_configurations (
            id, workspace_id, product_id, packaging_unit_id,
            conversion_numerator, conversion_denominator, version, is_active, effective_from, effective_to
          ) VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?, NULL)
        `, [id, ctx.workspace.id, product.id, packagingUnitId, num, den, nextVersion, now]);

        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'PACKAGING_CONFIG_CREATED',
          entityType: 'product_packaging_configuration',
          entityId: id,
          summary: `Configured packaging v${nextVersion} (${uom.code} = ${num}/${den}) for ${product.sku}.`,
        });

        return await tx.queryOne('SELECT * FROM product_packaging_configurations WHERE id = ?', [id]);
      },
    );

    return reply.code(201).send({ packaging });
  });

  // Physical Batches & Quarantine (D05)
  app.get('/api/v1/batches', async (request, reply) => {
    const batches = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        await tx.queryAll('SELECT * FROM physical_batches WHERE workspace_id = ? ORDER BY created_at DESC', [ctx.workspace.id]),
    );
    return reply.send({ batches });
  });

  app.post('/api/v1/batches', async (request, reply) => {
    const batch = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'catalog:write' },
      async (ctx, tx) => {
        const productId = String(request.body?.productId || '').trim();
        const batchNumber = String(request.body?.batchNumber || '').trim();
        const manufacturedDate = request.body?.manufacturedDate || null;
        const expiryDate = request.body?.expiryDate || null;
        if (!productId || !batchNumber) {
          throw new DomainError(400, 'INVALID_INPUT', 'productId and batchNumber are required.');
        }
        const product = await tx.queryOne('SELECT * FROM products WHERE id = ? AND workspace_id = ?', [productId, ctx.workspace.id]);
        if (!product) {
          throw new DomainError(404, 'PRODUCT_NOT_FOUND', 'Product not found in this workspace.');
        }
        if (!product.batch_tracking_enabled) {
          throw new DomainError(422, 'BATCH_TRACKING_DISABLED', 'Cannot create a physical batch for a non-batch-tracked product (Group A).');
        }
        const id = generateId('batch');
        const now = new Date().toISOString();
        await tx.execute(`
          INSERT INTO physical_batches (
            id, workspace_id, product_id, batch_number, manufactured_date, expiry_date,
            is_quarantined, quarantine_reason, version, created_at, updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, 0, NULL, 1, ?, ?)
        `, [id, ctx.workspace.id, productId, batchNumber, manufacturedDate, expiryDate, now, now]);

        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: 'BATCH_CREATED',
          entityType: 'physical_batch',
          entityId: id,
          summary: `Created batch ${batchNumber} for product ${product.sku}.`,
        });
        return await tx.queryOne('SELECT * FROM physical_batches WHERE id = ?', [id]);
      },
    );
    return reply.code(201).send({ batch });
  });

  app.patch('/api/v1/batches/:batchId/quarantine', async (request, reply) => {
    const batch = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'batch:quarantine' },
      async (ctx, tx) => {
        const existing = await tx.queryOne('SELECT * FROM physical_batches WHERE id = ? AND workspace_id = ?', [request.params.batchId, ctx.workspace.id]);
        if (!existing) {
          throw new DomainError(404, 'BATCH_NOT_FOUND', 'Batch not found in this workspace.');
        }
        const isQuarantined = request.body?.isQuarantined ? 1 : 0;
        const reason = isQuarantined ? String(request.body?.reason || 'Quality hold').trim() : null;
        const now = new Date().toISOString();
        await tx.execute(`
          UPDATE physical_batches SET is_quarantined = ?, quarantine_reason = ?, version = version + 1, updated_at = ?
          WHERE id = ?
        `, [isQuarantined, reason, now, existing.id]);
        await recordAudit(tx, {
          workspaceId: ctx.workspace.id,
          actorUserId: ctx.user.id,
          actorRole: ctx.role,
          action: isQuarantined ? 'BATCH_QUARANTINED' : 'BATCH_RELEASED',
          entityType: 'physical_batch',
          entityId: existing.id,
          summary: isQuarantined
            ? `Quarantined batch ${existing.batch_number}: ${reason}`
            : `Released batch ${existing.batch_number} from quarantine.`,
        });
        return await tx.queryOne('SELECT * FROM physical_batches WHERE id = ?', [existing.id]);
      },
    );
    return reply.send({ batch });
  });
}
