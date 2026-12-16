import React from 'react';
import type { DashboardReport } from '../api/types';
import { BarChartSvg, GlassCard, StatusChip, formatScaled } from '../components/GlassUI';

export function DashboardPage({
  report,
  onRefresh,
  onExportCsv,
  loading,
}: {
  report: DashboardReport | null;
  onRefresh: () => void;
  onExportCsv?: (type: 'balances' | 'transactions' | 'audit') => void | Promise<void>;
  loading: boolean;
}) {
  if (!report) {
    return (
      <GlassCard title="Executive Dashboard" subtitle="Loading live analytics from central SQLite database...">
        <button type="button" className="glass-btn" onClick={onRefresh} disabled={loading}>
          {loading ? 'Loading...' : 'Refresh Analytics'}
        </button>
      </GlassCard>
    );
  }

  const { kpis } = report;
  const kpiTiles = [
    { label: 'Active Products', value: String(kpis.totalProducts), tone: 'info' as const },
    { label: 'Total On-Hand Units', value: formatScaled(kpis.totalOnHandScaled), tone: 'success' as const },
    { label: 'Reserved (D06 Leases)', value: formatScaled(kpis.totalReservedScaled), tone: 'info' as const },
    { label: 'Low Stock Alerts', value: String(kpis.lowStockCount), tone: kpis.lowStockCount > 0 ? 'warning' as const : 'success' as const },
    { label: 'Expiring (≤30d)', value: String(kpis.expiringBatchCount), tone: kpis.expiringBatchCount > 0 ? 'warning' as const : 'success' as const },
    { label: 'Quarantined Batches', value: String(kpis.quarantinedBatchCount), tone: kpis.quarantinedBatchCount > 0 ? 'danger' as const : 'success' as const },
    { label: 'Pending Disposals', value: String(kpis.pendingDisposals), tone: kpis.pendingDisposals > 0 ? 'danger' as const : 'success' as const },
    { label: 'Active Transfers', value: String(kpis.activeTransfers), tone: 'info' as const },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      {onExportCsv && (
        <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, flexWrap: 'wrap' }}>
          <button type="button" className="glass-btn" onClick={() => void onExportCsv('balances')}>
            Export Balances CSV
          </button>
          <button type="button" className="glass-btn" onClick={() => void onExportCsv('transactions')}>
            Export Ledger CSV
          </button>
        </div>
      )}
      <div className="kpi-grid">
        {kpiTiles.map((tile) => (
          <div key={tile.label} className="glass-card" style={{ padding: 16 }}>
            <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)', fontWeight: 600 }}>{tile.label}</div>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: 8 }}>
              <span style={{ fontSize: '1.65rem', fontWeight: 800 }}>{tile.value}</span>
              <StatusChip label={tile.tone.toUpperCase()} tone={tile.tone} />
            </div>
          </div>
        ))}
      </div>

      <div className="two-col">
        <GlassCard title="On-Hand Stock by Category" subtitle="Live base-unit quantities aggregated across locations">
          <BarChartSvg
            data={report.categoryStock.map((c) => ({
              label: c.category_name,
              value: Math.round(c.on_hand_scaled / 1_000_000),
            }))}
          />
        </GlassCard>

        <GlassCard title="Posted Movements Breakdown" subtitle="Ledger event count by transaction type">
          <BarChartSvg
            data={report.movementBreakdown.map((m) => ({
              label: `${m.transaction_type} (${formatScaled(m.total_quantity_scaled)})`,
              value: m.count,
            }))}
          />
        </GlassCard>
      </div>

      <div className="two-col">
        <GlassCard title="Low Stock Watchlist" subtitle="Products at or below threshold">
          {report.lowStockItems.length === 0 ? (
            <p style={{ color: 'var(--text-muted)', fontSize: '0.88rem' }}>All products are above safety stock.</p>
          ) : (
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead>
                  <tr><th>SKU</th><th>Product</th><th>On Hand</th><th>Threshold</th></tr>
                </thead>
                <tbody>
                  {report.lowStockItems.map((i) => (
                    <tr key={i.id}>
                      <td><code>{i.sku}</code></td>
                      <td>{i.name}</td>
                      <td><StatusChip label={formatScaled(i.total_on_hand_scaled, i.unit_code)} tone="warning" /></td>
                      <td>{formatScaled(i.low_stock_threshold_scaled, i.unit_code)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </GlassCard>

        <GlassCard title="Expiry & Quarantine Exceptions (D05)" subtitle="Batches requiring QA or FEFO action">
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            {report.quarantinedBatches.map((b) => (
              <div key={b.id} className="alert-banner error">
                <span><strong>QUARANTINED {b.batch_number}</strong> — {b.product_name} ({b.quarantine_reason || 'Hold'})</span>
              </div>
            ))}
            {report.expiringBatches.map((b) => {
              const expiryMs = b.expiry_date ? Date.parse(`${b.expiry_date}T00:00:00Z`) : NaN;
              const todayUtc = Date.parse(`${new Date().toISOString().slice(0, 10)}T00:00:00Z`);
              const daysUntil = Number.isFinite(expiryMs)
                ? Math.round((expiryMs - todayUtc) / 86_400_000)
                : null;
              const isExpired = daysUntil !== null && daysUntil < 0;
              const isUrgent = daysUntil !== null && daysUntil >= 0 && daysUntil <= 7;
              const badge = isExpired
                ? `EXPIRED (${Math.abs(daysUntil)}d overdue)`
                : daysUntil === 0
                  ? 'EXPIRES TODAY'
                  : daysUntil !== null
                    ? `EXPIRING IN ${daysUntil}d`
                    : 'EXPIRING';
              return (
                <div key={b.id} className={`alert-banner ${isExpired || isUrgent ? 'error' : 'warning'}`}>
                  <span>
                    <strong>{badge} • {b.batch_number}</strong> — {b.product_name} (Exp: {b.expiry_date})
                  </span>
                </div>
              );
            })}
            {report.quarantinedBatches.length === 0 && report.expiringBatches.length === 0 && (
              <p style={{ color: 'var(--text-muted)', fontSize: '0.88rem' }}>No batch exceptions active.</p>
            )}
          </div>
        </GlassCard>
      </div>
    </div>
  );
}
