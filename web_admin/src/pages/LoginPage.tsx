import React, { useState } from 'react';
import { apiClient, API_BASE_URL, ApiError } from '../api/client';
import type { AuthSession } from '../api/types';
import { GlassCard, StatusChip } from '../components/GlassUI';

export function LoginPage({
  theme,
  onToggleTheme,
  onLoggedIn,
}: {
  theme: 'light' | 'dark';
  onToggleTheme: () => void;
  onLoggedIn: (session: AuthSession) => void;
}) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const session = await apiClient.login(email.trim(), password);
      onLoggedIn(session);
    } catch (err) {
      setError(err instanceof ApiError ? `${err.code}: ${err.message}` : 'Unable to reach Smart Inventory API.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-stage">
      <div style={{ width: '100%', maxWidth: 460, display: 'flex', flexDirection: 'column', gap: 16 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <StatusChip label="Smart Inventory • Liquid Glass Admin" tone="info" />
          <button type="button" className="glass-btn" onClick={onToggleTheme}>
            {theme === 'light' ? 'Dark Mode' : 'Light Mode'}
          </button>
        </div>

        <GlassCard
          title="Sign in to Smart Inventory"
          subtitle={`Live REST API: ${API_BASE_URL}`}
        >
          {error && (
            <div className="alert-banner error" role="alert" style={{ marginBottom: 14 }}>
              <span>{error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            <label className="field-label">
              Email Address
              <input
                type="email"
                className="glass-input"
                placeholder="name@smartinventory.app"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                autoComplete="username"
              />
            </label>

            <label className="field-label">
              Password
              <input
                type="password"
                className="glass-input"
                placeholder="Enter your password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
                autoComplete="current-password"
              />
            </label>

            <button type="submit" className="glass-btn primary" disabled={loading} style={{ width: '100%', padding: '12px 16px' }}>
              {loading ? 'Authenticating…' : 'Sign In'}
            </button>
          </form>
        </GlassCard>

        {((import.meta as unknown as { env?: { DEV?: boolean; VITE_SHOW_DEMO_HINTS?: string } }).env?.DEV ||
          (import.meta as unknown as { env?: { VITE_SHOW_DEMO_HINTS?: string } }).env?.VITE_SHOW_DEMO_HINTS === 'true') && (
          <GlassCard title="Seeded RBAC Demo Accounts" subtitle="Visible only in development/demo mode (FAUD-LOW-03)">
            <div style={{ fontSize: '0.82rem', color: 'var(--text-secondary)', display: 'grid', gap: 6 }}>
              <div><strong>OWNER:</strong> owner@smartinventory.app</div>
              <div><strong>ADMIN:</strong> admin@smartinventory.app</div>
              <div><strong>MANAGER:</strong> manager@smartinventory.app</div>
              <div><strong>STAFF:</strong> staff@smartinventory.app</div>
              <div style={{ color: 'var(--text-muted)', marginTop: 4 }}>
                See <code>docs/TECHNICAL_PRESENTATION_AND_DEMO_GUIDE.md</code> for demo credentials.
              </div>
            </div>
          </GlassCard>
        )}
      </div>
    </div>
  );
}
