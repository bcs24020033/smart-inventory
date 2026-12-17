import { withAuthorizedWorkspace } from '../security/rbac.js';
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

export function registerInventoryRoutes(app, { db, env }) {
  app.get('/api/v1/inventory/balances', async (request, reply) => {
    const balances = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        await sweepExpiredReservations(tx, ctx.workspace.id);
        return await tx.queryAll(`
          SELECT b.*,
                 (b.on_hand_quantity_scaled - b.reserved_quantity_scaled) AS available_quantity_scaled,
                 p.sku, p.name AS product_name, p.batch_tracking_enabled, p.low_stock_threshold_scaled,
                 u.code AS base_unit_code,
                 l.code AS location_code, l.name AS location_name,
                 pb.batch_number, pb.expiry_date, pb.is_quarantined
          FROM inventory_balances b
          JOIN products p ON p.id = b.product_id
          JOIN units_of_measure u ON u.id = p.base_unit_id
          JOIN storage_locations l ON l.id = b.location_id
          LEFT JOIN physical_batches pb ON pb.id = b.physical_batch_id
          WHERE b.workspace_id = ?
          ORDER BY p.name ASC, l.code ASC
        `, [ctx.workspace.id]);
      },
    );
    return reply.send({ balances });
  });

  app.get('/api/v1/inventory/transactions', async (request, reply) => {
    const transactions = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        const limit = Math.min(Math.max(Number(request.query?.limit || 100), 1), 500);
        const typeFilter = String(request.query?.type || '').trim().toUpperCase();
        const statusFilter = String(request.query?.status || '').trim().toUpperCase();
        const search = String(request.query?.q || '').trim().toLowerCase();

        const clauses = ['t.workspace_id = ?'];
        const params = [ctx.workspace.id];
        if (typeFilter) {
          clauses.push('t.transaction_type = ?');
          params.push(typeFilter);
        }
        if (statusFilter) {
          clauses.push('t.status = ?');
          params.push(statusFilter);
        }
        if (search) {
          clauses.push('(LOWER(p.sku) LIKE ? OR LOWER(p.name) LIKE ? OR LOWER(COALESCE(t.notes, \'\')) LIKE ? OR LOWER(l.code) LIKE ?)');
          const like = `%${search}%`;
          params.push(like, like, like, like);
        }
        params.push(limit);

        return await tx.queryAll(`
          SELECT t.*,
                 p.sku, p.name AS product_name,
                 l.code AS location_code, l.name AS location_name,
                 pb.batch_number,
                 u.code AS unit_code,
                 cu.display_name AS created_by_name,
                 au.display_name AS approved_by_name,
                 COALESCE((SELECT SUM(r.reversed_quantity_scaled) FROM transaction_reversals r WHERE r.original_transaction_id = t.id), 0) AS reversed_quantity_scaled
          FROM stock_transactions t
          JOIN products p ON p.id = t.product_id
          JOIN storage_locations l ON l.id = t.location_id
          LEFT JOIN physical_batches pb ON pb.id = t.physical_batch_id
          JOIN units_of_measure u ON u.id = t.unit_id
          LEFT JOIN users cu ON cu.id = t.created_by_user_id
          LEFT JOIN users au ON au.id = t.approved_by_user_id
          WHERE ${clauses.join(' AND ')}
          ORDER BY t.created_at DESC
          LIMIT ?
        `, params);
      },
    );
    return reply.send({ transactions });
  });

  app.post('/api/v1/inventory/movements', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'inventory:move' },
      async (ctx, tx) => await postStockMovement(tx, ctx, request.body || {}),
    );
    return reply.code(201).send(result);
  });

  app.post('/api/v1/inventory/disposals/:transactionId/decision', async (request, reply) => {
    const approve = Boolean(request.body?.approve);
    const notes = String(request.body?.notes || '');
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'disposal:approve' },
      async (ctx, tx) =>
        await approveOrRejectDisposal(tx, ctx, request.params.transactionId, approve, notes),
    );
    return reply.send(result);
  });

  app.post('/api/v1/inventory/reversals', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'reversal:post' },
      async (ctx, tx) => await postTransactionReversal(tx, ctx, request.body || {}),
    );
    return reply.code(201).send(result);
  });

  // Reservations (D06)
  app.get('/api/v1/inventory/reservations', async (request, reply) => {
    const reservations = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) => {
        await sweepExpiredReservations(tx, ctx.workspace.id);
        return await tx.queryAll(`
          SELECT r.*, p.sku, p.name AS product_name, l.code AS location_code, pb.batch_number, u.display_name AS created_by_name
          FROM inventory_reservations r
          JOIN products p ON p.id = r.product_id
          JOIN storage_locations l ON l.id = r.location_id
          LEFT JOIN physical_batches pb ON pb.id = r.physical_batch_id
          LEFT JOIN users u ON u.id = r.created_by_user_id
          WHERE r.workspace_id = ?
          ORDER BY r.created_at DESC
        `, [ctx.workspace.id]);
      },
    );
    return reply.send({ reservations });
  });

  app.post('/api/v1/inventory/reservations', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'inventory:reserve' },
      async (ctx, tx) => await createReservation(tx, ctx, request.body || {}),
    );
    return reply.code(201).send(result);
  });

  app.post('/api/v1/inventory/reservations/:reservationId/release', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'inventory:reserve' },
      async (ctx, tx) => await releaseReservation(tx, ctx, request.params.reservationId),
    );
    return reply.send(result);
  });

  // Multi-event Transfers (D19 / D20)
  app.get('/api/v1/transfers', async (request, reply) => {
    const transfers = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: false },
      async (ctx, tx) =>
        await tx.queryAll(`
          SELECT tr.*,
                 p.sku, p.name AS product_name,
                 pb.batch_number,
                 sl.code AS source_location_code, sl.name AS source_location_name,
                 dl.code AS destination_location_code, dl.name AS destination_location_name
          FROM stock_transfers tr
          JOIN products p ON p.id = tr.product_id
          LEFT JOIN physical_batches pb ON pb.id = tr.physical_batch_id
          JOIN storage_locations sl ON sl.id = tr.source_location_id
          JOIN storage_locations dl ON dl.id = tr.destination_location_id
          WHERE tr.workspace_id = ?
          ORDER BY tr.created_at DESC
        `, [ctx.workspace.id]),
    );
    return reply.send({ transfers });
  });

  app.post('/api/v1/transfers', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'transfer:manage' },
      async (ctx, tx) => await createTransfer(tx, ctx, request.body || {}),
    );
    return reply.code(201).send(result);
  });

  app.post('/api/v1/transfers/:transferId/ship', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'transfer:manage' },
      async (ctx, tx) =>
        await shipTransfer(tx, ctx, request.params.transferId, request.body?.shipQuantityScaled),
    );
    return reply.send(result);
  });

  app.post('/api/v1/transfers/:transferId/receive', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'transfer:manage' },
      async (ctx, tx) =>
        await receiveTransfer(tx, ctx, request.params.transferId, request.body || {}),
    );
    return reply.send(result);
  });

  app.post('/api/v1/transfers/:transferId/approve-variance', async (request, reply) => {
    const result = await withAuthorizedWorkspace(
      request,
      db,
      env,
      { requireActive: true, permission: 'transfer:variance_approve' },
      async (ctx, tx) =>
        await approveTransferVariance(tx, ctx, request.params.transferId, String(request.body?.notes || '')),
    );
    return reply.send(result);
  });
}
