import React from 'react';

/**
 * Formats 1,000,000-scaled quantities cleanly with up to 6 fractional decimal places (D21 / FAUD-MED-08).
 */
export function formatScaled(scaled: number, unitCode = ''): string {
  const num = scaled / 1_000_000;
  const formatted = Number.isInteger(num)
    ? String(num)
    : num.toFixed(6).replace(/\.?0+$/, '');
  return unitCode ? `${formatted} ${unitCode}` : formatted;
}

export function GlassCard({
  title,
  subtitle,
  actions,
  children,
  className = '',
}: {
  title?: string;
  subtitle?: string;
  actions?: React.ReactNode;
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <section className={`glass-card ${className}`}>
      {(title || actions) && (
        <div
          style={{
            display: 'flex',
            alignItems: 'flex-start',
            justifyContent: 'space-between',
            gap: 12,
            marginBottom: 14,
            flexWrap: 'wrap',
          }}
        >
          <div>
            {title && <h2 style={{ margin: 0, fontSize: '1.08rem', fontWeight: 700 }}>{title}</h2>}
            {subtitle && (
              <p style={{ margin: '3px 0 0', fontSize: '0.84rem', color: 'var(--text-muted)' }}>
                {subtitle}
              </p>
            )}
          </div>
          {actions && <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>{actions}</div>}
        </div>
      )}
      {children}
    </section>
  );
}

export function StatusChip({
  label,
  tone = 'info',
}: {
  label: string;
  tone?: 'success' | 'warning' | 'danger' | 'info';
}) {
  return <span className={`chip ${tone}`}>{label}</span>;
}

export function GlassDialog({
  open,
  title,
  onClose,
  children,
}: {
  open: boolean;
  title: string;
  onClose: () => void;
  children: React.ReactNode;
}) {
  if (!open) return null;
  return (
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label={title}
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div className="glass-card modal-dialog">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
          <h3 style={{ margin: 0, fontSize: '1.12rem' }}>{title}</h3>
          <button type="button" className="glass-btn" onClick={onClose} aria-label="Close dialog">
            Close
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

/**
 * Reusable confirmation modal for destructive / governance actions (FAUD-MED-07).
 */
export function GlassConfirmModal({
  open,
  title,
  message,
  confirmLabel = 'Confirm',
  isDestructive = false,
  onConfirm,
  onCancel,
}: {
  open: boolean;
  title: string;
  message: string;
  confirmLabel?: string;
  isDestructive?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
}) {
  return (
    <GlassDialog open={open} title={title} onClose={onCancel}>
      <p style={{ margin: '0 0 18px', fontSize: '0.92rem', color: 'var(--text-secondary)' }}>{message}</p>
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
        <button type="button" className="glass-btn" onClick={onCancel}>
          Cancel
        </button>
        <button
          type="button"
          className={`glass-btn ${isDestructive ? 'danger' : 'primary'}`}
          onClick={onConfirm}
        >
          {confirmLabel}
        </button>
      </div>
    </GlassDialog>
  );
}

export function BarChartSvg({
  data,
  emptyText = 'No data available',
}: {
  data: Array<{ label: string; value: number }>;
  emptyText?: string;
}) {
  if (!data.length) {
    return <p style={{ color: 'var(--text-muted)', fontSize: '0.88rem' }}>{emptyText}</p>;
  }
  const maxVal = Math.max(...data.map((d) => d.value), 1);
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
      {data.map((item) => {
        const pct = Math.max(4, Math.round((item.value / maxVal) * 100));
        return (
          <div key={item.label} style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.84rem' }}>
              <span style={{ fontWeight: 600 }}>{item.label}</span>
              <span style={{ color: 'var(--text-muted)' }}>{item.value.toLocaleString()}</span>
            </div>
            <svg width="100%" height="12" role="img" aria-label={`${item.label}: ${item.value}`}>
              <rect x="0" y="0" width="100%" height="12" rx="6" fill="var(--glass-bg-subtle)" />
              <rect x="0" y="0" width={`${pct}%`} height="12" rx="6" fill="var(--accent-primary)" />
            </svg>
          </div>
        );
      })}
    </div>
  );
}
