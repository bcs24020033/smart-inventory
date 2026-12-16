import { resolveWorkspaceContext } from '../security/rbac.js';
import { sweepExpiredReservations } from '../services/inventoryService.js';

export function registerReportRoutes(app, { db, env }) {
  app.get('/api/v1/reports/dashboard', async (request, reply) => {
    const ctx = await resolveWorkspaceContext(request, db, env, { requireActive: false, permission: 'reports:read' });
    await db.transaction(async (db) => await sweepExpiredReservations(db, ctx.workspace.id));
    const wsId = ctx.workspace.id;

    const totalProducts = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM products WHERE workspace_id = ? AND status = 'ACTIVE'`, [wsId])).cnt,
    );
    const totalWarehouses = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM warehouses WHERE workspace_id = ? AND status = 'ACTIVE'`, [wsId])).cnt,
    );
    const totalLocations = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM storage_locations WHERE workspace_id = ? AND status = 'ACTIVE'`, [wsId])).cnt,
    );
    const totalMembers = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM workspace_memberships WHERE workspace_id = ? AND status = 'ACTIVE'`, [wsId])).cnt,
    );
    const stockTotals = (await db.queryOne(`
        SELECT COALESCE(SUM(on_hand_quantity_scaled), 0) AS on_hand,
               COALESCE(SUM(reserved_quantity_scaled), 0) AS reserved
        FROM inventory_balances WHERE workspace_id = ?
      `, [wsId]));

    const lowStockItems = (await db.queryAll(`
          SELECT p.id, p.sku, p.name, p.low_stock_threshold_scaled,
                 COALESCE(SUM(b.on_hand_quantity_scaled), 0) AS total_on_hand_scaled,
                 u.code AS unit_code
          FROM products p
          JOIN units_of_measure u ON u.id = p.base_unit_id
          LEFT JOIN inventory_balances b ON b.product_id = p.id
          WHERE p.workspace_id = ? AND p.status = 'ACTIVE'
          GROUP BY p.id, p.sku, p.name, p.low_stock_threshold_scaled, u.code
          HAVING COALESCE(SUM(b.on_hand_quantity_scaled), 0) <= p.low_stock_threshold_scaled
          ORDER BY total_on_hand_scaled ASC
        `, [wsId]));

    const cutoff30d = new Date(Date.now() + 30 * 86_400_000).toISOString().slice(0, 10);
    const expiringBatches = (await db.queryAll(`
          SELECT pb.*, p.sku, p.name AS product_name
          FROM physical_batches pb
          JOIN products p ON p.id = pb.product_id
          WHERE pb.workspace_id = ? AND pb.expiry_date IS NOT NULL AND pb.expiry_date <= ?
          ORDER BY pb.expiry_date ASC
        `, [wsId, cutoff30d]));

    const quarantinedBatches = (await db.queryAll(`
          SELECT pb.*, p.sku, p.name AS product_name
          FROM physical_batches pb
          JOIN products p ON p.id = pb.product_id
          WHERE pb.workspace_id = ? AND pb.is_quarantined = 1
        `, [wsId]));

    const pendingDisposals = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM stock_transactions WHERE workspace_id = ? AND transaction_type = 'DISPOSAL' AND status = 'PENDING_APPROVAL'`, [wsId])).cnt,
    );
    const activeTransfers = Number(
      (await db.queryOne(`SELECT COUNT(*) AS cnt FROM stock_transfers WHERE workspace_id = ? AND status NOT IN ('COMPLETED','CANCELLED')`, [wsId])).cnt,
    );

    const movementBreakdown = (await db.queryAll(`
          SELECT transaction_type, COUNT(*) AS count, SUM(ABS(quantity_delta_scaled)) AS total_quantity_scaled
          FROM stock_transactions
          WHERE workspace_id = ? AND status = 'POSTED'
          GROUP BY transaction_type
        `, [wsId]));

    const categoryStock = (await db.queryAll(`
          SELECT c.name AS category_name, COALESCE(SUM(b.on_hand_quantity_scaled), 0) AS on_hand_scaled
          FROM categories c
          LEFT JOIN products p ON p.category_id = c.id
          LEFT JOIN inventory_balances b ON b.product_id = p.id
          WHERE c.workspace_id = ?
          GROUP BY c.id, c.name
          ORDER BY on_hand_scaled DESC
        `, [wsId]));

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

  app.get('/api/v1/reports/export', async (request, reply) => {
    const rawType = String(request.query?.type || 'balances').trim().toLowerCase();
    if (!['balances', 'transactions', 'audit'].includes(rawType)) {
      return reply.code(400).send({
        error: 'INVALID_EXPORT_TYPE',
        message: 'Export type must be balances, transactions, or audit.',
      });
    }

    if (rawType === 'audit' && env.serviceRole === 'user') {
      return reply.code(403).send({
        error: 'ADMIN_BACKEND_REQUIRED',
        message: 'Audit log CSV export is served exclusively by the Independent Admin Backend.',
      });
    }

    const permission = rawType === 'audit' ? 'audit:read' : 'reports:read';
    const ctx = await resolveWorkspaceContext(request, db, env, { requireActive: false, permission });
    const wsId = ctx.workspace.id;

    if (rawType === 'balances') {
      await db.transaction(async (db) => await sweepExpiredReservations(db, wsId));
    }

    const formatScaled = (scaled) => {
      const n = Number(scaled || 0) / 1_000_000;
      return Number.isInteger(n) ? String(n) : n.toFixed(6).replace(/0+$/, '').replace(/\.$/, '');
    };

    const safeCsvCell = (value) => {
      const raw = value === null || value === undefined ? '' : String(value);
      // Neutralize spreadsheet formula injection (=, +, -, @, tab, CR)
      const neutralized = /^[=+\-@\t\r]/.test(raw) ? `'${raw}` : raw;
      return `"${neutralized.replace(/"/g, '""')}"`;
    };

    const toCsv = (headers, rows) =>
      [headers.map(safeCsvCell).join(','), ...rows.map((r) => r.map(safeCsvCell).join(','))].join('\r\n');

    let csv = '';
    if (rawType === 'balances') {
      const rows = (await db.queryAll(`
            SELECT p.sku, p.name AS product_name, l.code AS location_code, l.name AS location_name,
                   COALESCE(pb.batch_number, '') AS batch_number,
                   COALESCE(pb.expiry_date, '') AS expiry_date,
                   b.on_hand_quantity_scaled, b.reserved_quantity_scaled,
                   (b.on_hand_quantity_scaled - b.reserved_quantity_scaled) AS available_quantity_scaled,
                   u.code AS unit_code, b.updated_at
            FROM inventory_balances b
            JOIN products p ON p.id = b.product_id
            JOIN units_of_measure u ON u.id = p.base_unit_id
            JOIN storage_locations l ON l.id = b.location_id
            LEFT JOIN physical_batches pb ON pb.id = b.physical_batch_id
            WHERE b.workspace_id = ?
            ORDER BY p.sku ASC, l.code ASC
          `, [wsId]));
      csv = toCsv(
        ['SKU', 'Product', 'Location Code', 'Location Name', 'Batch', 'Expiry', 'On Hand', 'Reserved', 'Available', 'Unit', 'Updated At'],
        rows.map((r) => [
          r.sku,
          r.product_name,
          r.location_code,
          r.location_name,
          r.batch_number,
          r.expiry_date,
          formatScaled(r.on_hand_quantity_scaled),
          formatScaled(r.reserved_quantity_scaled),
          formatScaled(r.available_quantity_scaled),
          r.unit_code,
          r.updated_at,
        ]),
      );
    } else if (rawType === 'transactions') {
      const rows = (await db.queryAll(`
            SELECT t.id, t.created_at, t.transaction_type, t.status, p.sku, p.name AS product_name,
                   l.code AS location_code, COALESCE(pb.batch_number, '') AS batch_number,
                   t.quantity_delta_scaled, u.code AS unit_code,
                   COALESCE(cu.display_name, t.created_by_user_id) AS actor,
                   COALESCE(t.notes, '') AS notes
            FROM stock_transactions t
            JOIN products p ON p.id = t.product_id
            JOIN storage_locations l ON l.id = t.location_id
            LEFT JOIN physical_batches pb ON pb.id = t.physical_batch_id
            JOIN units_of_measure u ON u.id = t.unit_id
            LEFT JOIN users cu ON cu.id = t.created_by_user_id
            WHERE t.workspace_id = ?
            ORDER BY t.created_at DESC
            LIMIT 500
          `, [wsId]));
      csv = toCsv(
        ['Transaction ID', 'Timestamp', 'Type', 'Status', 'SKU', 'Product', 'Location', 'Batch', 'Quantity Delta', 'Unit', 'Actor', 'Notes'],
        rows.map((r) => [
          r.id,
          r.created_at,
          r.transaction_type,
          r.status,
          r.sku,
          r.product_name,
          r.location_code,
          r.batch_number,
          formatScaled(r.quantity_delta_scaled),
          r.unit_code,
          r.actor,
          r.notes,
        ]),
      );
    } else {
      const rows = (await db.queryAll(`
            SELECT a.id, a.created_at, a.action, a.entity_type, a.entity_id,
                   a.actor_role, COALESCE(u.email, a.actor_user_id) AS actor_email, a.summary
            FROM audit_logs a
            LEFT JOIN users u ON u.id = a.actor_user_id
            WHERE a.workspace_id = ?
            ORDER BY a.created_at DESC
            LIMIT 500
          `, [wsId]));
      csv = toCsv(
        ['Audit ID', 'Timestamp', 'Action', 'Entity Type', 'Entity ID', 'Role', 'Actor', 'Summary'],
        rows.map((r) => [
          r.id,
          r.created_at,
          r.action,
          r.entity_type,
          r.entity_id,
          r.actor_role,
          r.actor_email,
          r.summary,
        ]),
      );
    }

    const filename = `smart_inventory_${wsId}_${rawType}_${new Date().toISOString().slice(0, 10)}.csv`;
    reply.header('Content-Type', 'text/csv; charset=utf-8');
    reply.header('Content-Disposition', `attachment; filename="${filename}"`);
    return reply.send(csv);
  });
}
