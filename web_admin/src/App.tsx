import React, { useCallback, useEffect, useState } from 'react';
import { apiClient, API_BASE_URL } from './api/client';
import type {
  AuditLog,
  AuthSession,
  Category,
  CustomRole,
  DashboardReport,
  InventoryBalance,
  InventoryReservation,
  NotificationItem,
  PackagingConfig,
  PhysicalBatch,
  Product,
  StockTransaction,
  StockTransfer,
  StorageLocation,
  UnitConversion,
  UnitOfMeasure,
  Warehouse,
  WorkspaceMember,
  WorkspaceSummary,
} from './api/types';
import { GlassDialog, StatusChip } from './components/GlassUI';
import { LoginPage } from './pages/LoginPage';
import { DashboardPage } from './pages/DashboardPage';
import { CatalogPage } from './pages/CatalogPage';
import { InventoryOperationsPage } from './pages/InventoryOperationsPage';
import { AdminGovernancePage } from './pages/AdminGovernancePage';

type NavSection = 'dashboard' | 'catalog' | 'operations' | 'governance';

const THEME_KEY = 'smart_inventory_theme';
// SEC-02: Legacy Web Storage session key purged on mount/logout; tokens stay strictly in memory
// until Gate 5 / Architecture A introduces HttpOnly cookie + CSRF auth on the Independent Admin Backend.
const LEGACY_SESSION_STORAGE_KEY = 'smart_inventory_session_v1';

function purgeLegacyWebStorageSession() {
  try {
    if (typeof sessionStorage !== 'undefined') {
      sessionStorage.removeItem(LEGACY_SESSION_STORAGE_KEY);
    }
    if (typeof localStorage !== 'undefined') {
      localStorage.removeItem(LEGACY_SESSION_STORAGE_KEY);
    }
  } catch {
    // ignore storage errors
  }
}

function triggerCsvBrowserDownload(csv: string, filename: string) {
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

export function App() {
  const [theme, setTheme] = useState<'light' | 'dark'>(() => {
    try {
      const saved = typeof localStorage !== 'undefined' ? localStorage.getItem(THEME_KEY) : null;
      return saved === 'dark' ? 'dark' : 'light';
    } catch {
      return 'light';
    }
  });
  const [session, setSession] = useState<AuthSession | null>(null);
  const [activeWorkspaceId, setActiveWorkspaceId] = useState<string | null>(null);
  const [nav, setNav] = useState<NavSection>('dashboard');
  const [loading, setLoading] = useState(false);
  const [lastSyncedAt, setLastSyncedAt] = useState<string | null>(null);
  const [banner, setBanner] = useState<{ text: string; isError: boolean } | null>(null);
  const [pwModalOpen, setPwModalOpen] = useState(false);
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmNewPassword, setConfirmNewPassword] = useState('');
  const [pwSaving, setPwSaving] = useState(false);

  // Live workspace state
  const [report, setReport] = useState<DashboardReport | null>(null);
  const [products, setProducts] = useState<Product[]>([]);
  const [packaging, setPackaging] = useState<PackagingConfig[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [units, setUnits] = useState<UnitOfMeasure[]>([]);
  const [conversions, setConversions] = useState<UnitConversion[]>([]);
  const [warehouses, setWarehouses] = useState<Warehouse[]>([]);
  const [locations, setLocations] = useState<StorageLocation[]>([]);
  const [batches, setBatches] = useState<PhysicalBatch[]>([]);
  const [balances, setBalances] = useState<InventoryBalance[]>([]);
  const [transactions, setTransactions] = useState<StockTransaction[]>([]);
  const [reservations, setReservations] = useState<InventoryReservation[]>([]);
  const [transfers, setTransfers] = useState<StockTransfer[]>([]);
  const [members, setMembers] = useState<WorkspaceMember[]>([]);
  const [customRoles, setCustomRoles] = useState<CustomRole[]>([]);
  const [auditLogs, setAuditLogs] = useState<AuditLog[]>([]);
  const [notifications, setNotifications] = useState<NotificationItem[]>([]);

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
    try {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(THEME_KEY, theme);
      }
    } catch {
      // ignore storage errors
    }
  }, [theme]);

  useEffect(() => {
    purgeLegacyWebStorageSession();
  }, []);

  const toggleTheme = () => setTheme((prev) => (prev === 'light' ? 'dark' : 'light'));

  const notify = useCallback((text: string, isError = false) => {
    setBanner({ text, isError });
    window.setTimeout(() => setBanner((cur) => (cur?.text === text ? null : cur)), 5500);
  }, []);

  const handleExportCsv = useCallback(
    async (type: 'balances' | 'transactions' | 'audit') => {
      try {
        const { csv, filename } = await apiClient.downloadCsv(type);
        triggerCsvBrowserDownload(csv, filename);
        notify(`Exported ${filename}.`);
      } catch (err) {
        notify((err as Error).message, true);
      }
    },
    [notify],
  );

  const activeWorkspace: WorkspaceSummary | undefined = session?.workspaces.find(
    (w) => w.id === activeWorkspaceId,
  );

  const reloadWorkspaceData = useCallback(async () => {
    if (!session || !activeWorkspaceId) return;
    setLoading(true);
    try {
      const [
        wsRes,
        repRes,
        prodRes,
        catRes,
        unitRes,
        whRes,
        batchRes,
        balRes,
        txRes,
        resRes,
        trRes,
        memRes,
        notifRes,
      ] = await Promise.all([
        apiClient.request<{ workspaces: WorkspaceSummary[] }>('GET', '/workspaces'),
        apiClient.request<DashboardReport>('GET', '/reports/dashboard'),
        apiClient.request<{ products: Product[]; packaging: PackagingConfig[] }>('GET', '/products'),
        apiClient.request<{ categories: Category[] }>('GET', '/categories'),
        apiClient.request<{ units: UnitOfMeasure[]; conversions: UnitConversion[] }>('GET', '/units'),
        apiClient.request<{ warehouses: Warehouse[]; locations: StorageLocation[] }>('GET', '/warehouses'),
        apiClient.request<{ batches: PhysicalBatch[] }>('GET', '/batches'),
        apiClient.request<{ balances: InventoryBalance[] }>('GET', '/inventory/balances'),
        apiClient.request<{ transactions: StockTransaction[] }>('GET', '/inventory/transactions'),
        apiClient.request<{ reservations: InventoryReservation[] }>('GET', '/inventory/reservations'),
        apiClient.request<{ transfers: StockTransfer[] }>('GET', '/transfers'),
        apiClient.request<{ members: WorkspaceMember[] }>('GET', `/workspaces/${activeWorkspaceId}/members`),
        apiClient.request<{ notifications: NotificationItem[] }>('GET', '/notifications'),
      ]);

      setSession((prev) => (prev ? { ...prev, workspaces: wsRes.workspaces } : prev));
      setReport(repRes);
      setProducts(prodRes.products);
      setPackaging(prodRes.packaging);
      setCategories(catRes.categories);
      setUnits(unitRes.units);
      setConversions(unitRes.conversions);
      setWarehouses(whRes.warehouses);
      setLocations(whRes.locations);
      setBatches(batchRes.batches);
      setBalances(balRes.balances);
      setTransactions(txRes.transactions);
      setReservations(resRes.reservations);
      setTransfers(trRes.transfers);
      setMembers(memRes.members);
      setNotifications(notifRes.notifications);

      try {
        const crRes = await apiClient.request<{ customRoles: CustomRole[] }>('GET', `/workspaces/${activeWorkspaceId}/custom-roles`);
        setCustomRoles(crRes.customRoles);
      } catch {
        setCustomRoles([]);
      }

      // Audit logs may return 403 for STAFF/MANAGER without audit:read
      try {
        const aud = await apiClient.request<{ auditLogs: AuditLog[] }>('GET', '/audit-logs');
        setAuditLogs(aud.auditLogs);
      } catch {
        setAuditLogs([]);
      }
      setLastSyncedAt(new Date().toLocaleTimeString());
    } catch (err) {
      notify((err as Error).message, true);
    } finally {
      setLoading(false);
    }
  }, [session, activeWorkspaceId, notify]);

  useEffect(() => {
    if (!session) return;
    apiClient.configure({
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      workspaceId: activeWorkspaceId,
      onTokensUpdated: (accessToken, refreshToken) =>
        setSession((prev) => (prev ? { ...prev, accessToken, refreshToken } : prev)),
      onUnauthorized: () => {
        setSession(null);
        setActiveWorkspaceId(null);
      },
    });
    if (activeWorkspaceId) {
      void reloadWorkspaceData();
    }
  }, [session?.accessToken, activeWorkspaceId]);

  useEffect(() => {
    if (!session) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.altKey && e.key.toLowerCase() === 'r') {
        e.preventDefault();
        void reloadWorkspaceData();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [session, reloadWorkspaceData]);

  function handleLoggedIn(newSession: AuthSession) {
    const firstWs = newSession.workspaces.find((w) => w.status === 'ACTIVE') || newSession.workspaces[0];
    apiClient.configure({
      accessToken: newSession.accessToken,
      refreshToken: newSession.refreshToken,
      workspaceId: firstWs?.id || null,
    });
    setSession(newSession);
    setActiveWorkspaceId(firstWs?.id || null);
    setNav('dashboard');
  }

  async function handleLogout() {
    await apiClient.logout();
    apiClient.configure({
      accessToken: null,
      refreshToken: null,
      workspaceId: null,
    });
    purgeLegacyWebStorageSession();
    setSession(null);
    setActiveWorkspaceId(null);
    setLastSyncedAt(null);
  }

  async function handleChangePassword(e: React.FormEvent) {
    e.preventDefault();
    if (newPassword.length < 8) {
      notify('New password must be at least 8 characters long.', true);
      return;
    }
    if (newPassword.length > 128) {
      notify('New password must be at most 128 characters.', true);
      return;
    }
    if (newPassword !== confirmNewPassword) {
      notify('New password and confirmation do not match.', true);
      return;
    }
    setPwSaving(true);
    try {
      const res = await apiClient.changePassword(currentPassword, newPassword);
      apiClient.configure({
        accessToken: res.accessToken,
        refreshToken: res.refreshToken,
        workspaceId: activeWorkspaceId,
      });
      setSession((prev) =>
        prev ? { ...prev, accessToken: res.accessToken, refreshToken: res.refreshToken } : prev,
      );
      setPwModalOpen(false);
      setCurrentPassword('');
      setNewPassword('');
      setConfirmNewPassword('');
      notify('Password updated and previous refresh sessions revoked.');
    } catch (err) {
      notify((err as Error).message, true);
    } finally {
      setPwSaving(false);
    }
  }

  if (!session) {
    return <LoginPage theme={theme} onToggleTheme={toggleTheme} onLoggedIn={handleLoggedIn} />;
  }

  const isGuest = Boolean(session.user.isGuest || session.guestMode?.readOnly);
  const unreadCount = notifications.filter((n) => !n.isRead).length;
  const role = activeWorkspace?.role || 'STAFF';
  const isReadOnlyMode = isGuest || activeWorkspace?.status === 'ARCHIVED';
  const canWriteCatalog = !isReadOnlyMode && ['OWNER', 'ADMIN', 'MANAGER'].includes(role) && activeWorkspace?.status === 'ACTIVE';

  return (
    <div className="app-shell">
      <aside className="glass-sidebar" aria-label="Primary Navigation">
        <div>
          <div style={{ fontWeight: 800, fontSize: '1.14rem', letterSpacing: '-0.02em' }}>Smart Inventory</div>
          <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>Liquid Glass Web Admin</div>
        </div>

        <label className="field-label" style={{ marginTop: 8 }}>
          Active Workspace
          <select
            className="glass-select"
            value={activeWorkspaceId || ''}
            onChange={(e) => setActiveWorkspaceId(e.target.value)}
            aria-label="Select Workspace"
          >
            {session.workspaces.map((w) => (
              <option key={w.id} value={w.id}>
                {w.name} ({isGuest ? 'GUEST READ-ONLY' : w.role} • {w.status})
              </option>
            ))}
          </select>
        </label>

        <nav style={{ display: 'flex', flexDirection: 'column', gap: 6, marginTop: 8 }}>
          <button type="button" className={`nav-item ${nav === 'dashboard' ? 'active' : ''}`} onClick={() => setNav('dashboard')}>
            <span>Dashboard & Reports</span>
          </button>
          <button type="button" className={`nav-item ${nav === 'catalog' ? 'active' : ''}`} onClick={() => setNav('catalog')}>
            <span>Catalog & Warehouses</span>
          </button>
          <button type="button" className={`nav-item ${nav === 'operations' ? 'active' : ''}`} onClick={() => setNav('operations')}>
            <span>Inventory & Transfers</span>
          </button>
          <button type="button" className={`nav-item ${nav === 'governance' ? 'active' : ''}`} onClick={() => setNav('governance')}>
            <span>Team, Audit & Alerts</span>
            {unreadCount > 0 && <StatusChip label={String(unreadCount)} tone="danger" />}
          </button>
        </nav>

        <div style={{ marginTop: 'auto', display: 'flex', flexDirection: 'column', gap: 8, paddingTop: 12, borderTop: '1px solid var(--glass-border-outer)' }}>
          <div style={{ fontSize: '0.82rem' }}>
            <strong>{session.user.displayName}</strong>
            <div style={{ color: 'var(--text-muted)', fontSize: '0.75rem' }}>{session.user.email}</div>
          </div>
          {!isGuest && (
            <button type="button" className="glass-btn" onClick={() => setPwModalOpen(true)}>
              Change Password
            </button>
          )}
          <button type="button" className="glass-btn" onClick={toggleTheme}>
            {theme === 'light' ? 'Switch to Dark Glass' : 'Switch to Light Glass'}
          </button>
          <button type="button" className="glass-btn danger" onClick={handleLogout}>
            {isGuest ? 'Exit Guest Demo' : 'Sign Out'}
          </button>
        </div>
      </aside>

      <main className="main-content">
        <header className="glass-header">
          <div>
            <h1 style={{ margin: 0, fontSize: '1.22rem' }}>{activeWorkspace?.name || 'Workspace'}</h1>
            <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
              API: <code>{API_BASE_URL}</code> • Role: <strong>{isGuest ? 'GUEST (READ-ONLY)' : role}</strong>
              {lastSyncedAt ? ` • Synced ${lastSyncedAt}` : ''}
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
            {isGuest && <StatusChip label="GUEST DEMO • READ-ONLY" tone="warning" />}
            <StatusChip label={activeWorkspace?.status || 'UNKNOWN'} tone={activeWorkspace?.status === 'ACTIVE' ? 'success' : 'warning'} />
            <button
              type="button"
              className="glass-btn"
              title="Refresh live workspace data (Alt+R)"
              onClick={() => void reloadWorkspaceData()}
              disabled={loading}
            >
              {loading ? 'Syncing…' : 'Refresh Live Data'}
            </button>
          </div>
        </header>

        {isGuest && (
          <div className="alert-banner warning" role="status">
            <span>
              <strong>Guest Demo Mode (Read-Only):</strong> You are exploring an isolated Demo Workspace with sample inventory data. Create a free account or sign in to manage your own workspace.
            </span>
            <button type="button" className="glass-btn primary" onClick={() => void handleLogout()}>
              Create Account / Sign In
            </button>
          </div>
        )}

        {!isGuest && activeWorkspace?.status === 'ARCHIVED' && (
          <div className="alert-banner warning" role="status">
            <span>This workspace is ARCHIVED (HTTP 423 Read-Only). Write mutations are disabled on the server.</span>
          </div>
        )}

        {banner && (
          <div className={`alert-banner ${banner.isError ? 'error' : 'success'}`} role="alert">
            <span>{banner.text}</span>
            <button type="button" className="glass-btn" onClick={() => setBanner(null)}>Dismiss</button>
          </div>
        )}

        {nav === 'dashboard' && (
          <DashboardPage
            report={report}
            onRefresh={() => void reloadWorkspaceData()}
            onExportCsv={handleExportCsv}
            loading={loading}
          />
        )}
        {nav === 'catalog' && (
          <CatalogPage
            products={products}
            categories={categories}
            units={units}
            conversions={conversions}
            packaging={packaging}
            warehouses={warehouses}
            locations={locations}
            canWrite={canWriteCatalog}
            onReload={reloadWorkspaceData}
            onNotify={notify}
          />
        )}
        {nav === 'operations' && (
          <InventoryOperationsPage
            balances={balances}
            batches={batches}
            transactions={transactions}
            reservations={reservations}
            transfers={transfers}
            products={products}
            locations={locations}
            role={role}
            isArchived={isReadOnlyMode}
            onReload={reloadWorkspaceData}
            onNotify={notify}
            onExportCsv={handleExportCsv}
          />
        )}
        {nav === 'governance' && activeWorkspace && (
          <AdminGovernancePage
            workspace={activeWorkspace}
            members={members}
            customRoles={customRoles}
            auditLogs={auditLogs}
            notifications={notifications}
            isArchived={isReadOnlyMode}
            isGuest={isGuest}
            onReload={reloadWorkspaceData}
            onNotify={notify}
            onExportAuditCsv={() => void handleExportCsv('audit')}
          />
        )}

        <GlassDialog open={pwModalOpen && !isGuest} title="Change Account Password" onClose={() => setPwModalOpen(false)}>
          <form onSubmit={handleChangePassword} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            <label className="field-label">
              Current Password
              <input
                type="password"
                className="glass-input"
                value={currentPassword}
                onChange={(e) => setCurrentPassword(e.target.value)}
                required
                maxLength={128}
                autoComplete="current-password"
              />
            </label>
            <label className="field-label">
              New Password (min 8 chars)
              <input
                type="password"
                className="glass-input"
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                required
                minLength={8}
                maxLength={128}
                autoComplete="new-password"
              />
            </label>
            <label className="field-label">
              Confirm New Password
              <input
                type="password"
                className="glass-input"
                value={confirmNewPassword}
                onChange={(e) => setConfirmNewPassword(e.target.value)}
                required
                maxLength={128}
                autoComplete="new-password"
              />
            </label>
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 8 }}>
              <button type="button" className="glass-btn" onClick={() => setPwModalOpen(false)}>
                Cancel
              </button>
              <button type="submit" className="glass-btn primary" disabled={pwSaving}>
                {pwSaving ? 'Updating…' : 'Update Password'}
              </button>
            </div>
          </form>
        </GlassDialog>
      </main>
    </div>
  );
}
