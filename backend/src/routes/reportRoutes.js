import { resolveWorkspaceContext } from '../security/rbac.js';
import { cloneRows, withTransaction } from '../db/connection.js';
import { sweepExpiredReservations } from '../services/inventoryService.js';

export function registerReportRoutes(app, { db, env }) {
  app.get('/api/v1/reports/dashboard', async (request, reply) => {
    const ctx = resolveWorkspaceContext(request, db, env, { requireActive: false, permission: 'reports:read' });
    withTransaction(db, () => sweepExpiredReservations(db, ctx.workspace.id));
    const wsId = ctx.workspace.id;

    const totalProducts = Number(
      db.prepare(`SELECT COUNT(*) AS cnt FROM products WHERE workspace_id = ? AND status = 'ACTIVE'`).get(wsId).cnt,
    );
    const totalWarehouses = Number(
      db.prepare(`SELECT COUNT(*) AS cnt FROM warehouses WHERE workspace_id = ? AND status = 'ACTIVE'`).get(wsId).cnt,
    );
    const totalLocations = Number(
      db.prepare(`SELECT COUNT(*) AS cnt FROM storage_locations WHERE workspace_id = ? AND status = 'ACTIVE'`).get(wsId).cnt,
    );
    const totalMembers = Number(
      db.prepare(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'ACTIVE'`).get(wsId).cnt,
    );
    const stockTotals = db
      .prepare(`
        SELECT COALESCE(SUM(on_hand_quantity_scaled), 0) AS on_hand,
               COALESCE(SUM(reserved_quantity_scaled), 0) AS reserved
        FROM inventory_balances WHERE workspace_id = ?
      `)
      .get(wsId);

    const lowStockItems = cloneRows(
      db
        .prepare(`
          SELECT p.id, p.sku, p.name, p.low_stock_threshold_scaled,
                 COALESCE(SUM(b.on_hand_quantity_scaled), 0) AS total_on_hand_scaled,
                 u.code AS unit_code
          FROM products p
          JOIN units_of_measure u ON u.id = p.base_unit_id
          LEFT JOIN inventory_balances b ON b.product_id = p.id
          WHERE p.workspace_id = ? AND p.status = 'ACTIVE'
          GROUP BY p.id
          HAVING total_on_hand_scaled <= p.low_stock_threshold_scaled
          ORDER BY total_on_hand_scaled ASC
        `)
        .all(wsId),
    );

    const cutoff30d = new Date(Date.now() + 30 * 86_400_000).toISOString().slice(0, 10);
    const expiringBatches = cloneRows(
      db
        .prepare(`
          SELECT pb.*, p.sku, p.name AS product_name
          FROM physical_batches pb
          JOIN products p ON p.id = pb.product_id
          WHERE pb.workspace_id = ? AND pb.expiry_date IS NOT NULL AND pb.expiry_date <= ?
          ORDER BY pb.expiry_date ASC
        `)
        .all(wsId, cutoff30d),
    );

    const quarantinedBatches = cloneRows(
      db
        .prepare(`
          SELECT pb.*, p.sku, p.name AS product_name
          FROM physical_batches pb
          JOIN products p ON p.id = pb.product_id
          WHERE pb.workspace_id = ? AND pb.is_quarantined = 1
        `)
        .all(wsId),
    );

    const pendingDisposals = Number(
      db
        .prepare(`SELECT COUNT(*) AS cnt FROM stock_transactions WHERE workspace_id = ? AND transaction_type = 'DISPOSAL' AND status = 'PENDING_APPROVAL'`)
        .get(wsId).cnt,
    );
    const activeTransfers = Number(
      db
        .prepare(`SELECT COUNT(*) AS cnt FROM stock_transfers WHERE workspace_id = ? AND status NOT IN ('COMPLETED','CANCELLED')`)
        .get(wsId).cnt,
    );

    const movementBreakdown = cloneRows(
      db
        .prepare(`
          SELECT transaction_type, COUNT(*) AS count, SUM(ABS(quantity_delta_scaled)) AS total_quantity_scaled
          FROM stock_transactions
          WHERE workspace_id = ? AND status = 'POSTED'
          GROUP BY transaction_type
        `)
        .all(wsId),
    );

    const categoryStock = cloneRows(
      db
        .prepare(`
          SELECT c.name AS category_name, COALESCE(SUM(b.on_hand_quantity_scaled), 0) AS on_hand_scaled
          FROM categories c
          LEFT JOIN products p ON p.category_id = c.id
          LEFT JOIN inventory_balances b ON b.product_id = p.id
          WHERE c.workspace_id = ?
          GROUP BY c.id
          ORDER BY on_hand_scaled DESC
        `)
        .all(wsId),
    );

    return reply.send({
      kpis: {
        totalProducts,
        totalWarehouses,
        totalLocations,
        totalMembers,
        totalOnHandScaled: Number(stockTotals.on_hand),
        totalReservedScaled: Number(stockTotals.reserved),
        lowStockCount: lowStockItems.length,
        expiringBatchCount: expiringBatches.length,
        quarantinedBatchCount: quarantinedBatches.length,
        pendingDisposals,
        activeTransfers,
      },
      lowStockItems,
      expiringBatches,
      quarantinedBatches,
      movementBreakdown,
      categoryStock,
    });
  });
}
