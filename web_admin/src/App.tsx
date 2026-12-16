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
import { StatusChip } from './components/GlassUI';
import { LoginPage } from './pages/LoginPage';
import { DashboardPage } from './pages/DashboardPage';
import { CatalogPage } from './pages/CatalogPage';
import { InventoryOperationsPage } from './pages/InventoryOperationsPage';
import { AdminGovernancePage } from './pages/AdminGovernancePage';

type NavSection = 'dashboard' | 'catalog' | 'operations' | 'governance';

const THEME_KEY = 'smart_inventory_theme';
const SESSION_STORAGE_KEY = 'smart_inventory_session_v1';

function readStoredSession(): { session: AuthSession; workspaceId: string | null } | null {
  try {
    const raw = sessionStorage.getItem(SESSION_STORAGE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw);
    if (parsed?.session?.accessToken && parsed?.session?.user?.id) {
      return {
        session: parsed.session as AuthSession,
        workspaceId: typeof parsed.workspaceId === 'string' ? parsed.workspaceId : null,
      };
    }
  } catch {
    // ignore storage errors
  }
  return null;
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
    const saved = localStorage.getItem(THEME_KEY);
    return saved === 'dark' ? 'dark' : 'light';
  });
  const [initialStored] = useState(() => readStoredSession());
  const [session, setSession] = useState<AuthSession | null>(() => initialStored?.session ?? null);
  const [activeWorkspaceId, setActiveWorkspaceId] = useState<string | null>(() => initialStored?.workspaceId ?? null);
  const [nav, setNav] = useState<NavSection>('dashboard');
  const [loading, setLoading] = useState(false);
  const [lastSyncedAt, setLastSyncedAt] = useState<string | null>(null);
  const [banner, setBanner] = useState<{ text: string; isError: boolean } | null>(null);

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
    localStorage.setItem(THEME_KEY, theme);
  }, [theme]);

  useEffect(() => {
    try {
      if (session) {
        sessionStorage.setItem(
          SESSION_STORAGE_KEY,
          JSON.stringify({ session, workspaceId: activeWorkspaceId }),
        );
      } else {
        sessionStorage.removeItem(SESSION_STORAGE_KEY);
      }
    } catch {
      // ignore storage errors
    }
  }, [session, activeWorkspaceId]);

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
    setSession(null);
    setActiveWorkspaceId(null);
    setLastSyncedAt(null);
  }

  if (!session) {
    return <LoginPage theme={theme} onToggleTheme={toggleTheme} onLoggedIn={handleLoggedIn} />;
  }

  const unreadCount = notifications.filter((n) => !n.isRead).length;
  const role = activeWorkspace?.role || 'STAFF';
  const canWriteCatalog = ['OWNER', 'ADMIN', 'MANAGER'].includes(role) && activeWorkspace?.status === 'ACTIVE';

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
                {w.name} ({w.role} • {w.status})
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
          <button type="button" className="glass-btn" onClick={toggleTheme}>
            {theme === 'light' ? 'Switch to Dark Glass' : 'Switch to Light Glass'}
          </button>
          <button type="button" className="glass-btn danger" onClick={handleLogout}>
            Sign Out
          </button>
        </div>
      </aside>

      <main className="main-content">
        <header className="glass-header">
          <div>
            <h1 style={{ margin: 0, fontSize: '1.22rem' }}>{activeWorkspace?.name || 'Workspace'}</h1>
            <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
              API: <code>{API_BASE_URL}</code> • Role: <strong>{role}</strong>
              {lastSyncedAt ? ` • Synced ${lastSyncedAt}` : ''}
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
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

        {activeWorkspace?.status === 'ARCHIVED' && (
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
            isArchived={activeWorkspace?.status === 'ARCHIVED'}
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
            isArchived={activeWorkspace.status === 'ARCHIVED'}
            onReload={reloadWorkspaceData}
            onNotify={notify}
            onExportAuditCsv={() => void handleExportCsv('audit')}
          />
        )}
      </main>
    </div>
  );
}
