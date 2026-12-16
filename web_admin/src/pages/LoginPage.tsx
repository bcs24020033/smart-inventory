import React, { useState } from 'react';
import { apiClient, API_BASE_URL, ApiError } from '../api/client';
import type { AuthSession } from '../api/types';
import { GlassCard, StatusChip } from '../components/GlassUI';

type AuthMode = 'login' | 'register';

export function LoginPage({
  theme,
  onToggleTheme,
  onLoggedIn,
}: {
  theme: 'light' | 'dark';
  onToggleTheme: () => void;
  onLoggedIn: (session: AuthSession) => void;
}) {
  const [mode, setMode] = useState<AuthMode>('login');
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [guestLoading, setGuestLoading] = useState(false);

  function switchMode(next: AuthMode) {
    setMode(next);
    setError(null);
  }

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);

    if (mode === 'register') {
      const trimmedName = fullName.trim();
      const trimmedEmail = email.trim();
      if (trimmedName.length < 2) {
        setError('Full name must be at least 2 characters.');
        return;
      }
      if (!trimmedEmail.includes('@')) {
        setError('Please enter a valid email address.');
        return;
      }
      if (password.length < 8) {
        setError('Password must be at least 8 characters long.');
        return;
      }
      if (password.length > 128) {
        setError('Password must be at most 128 characters.');
        return;
      }
      if (password !== confirmPassword) {
        setError('Password and Confirm Password do not match.');
        return;
      }
    }

    setLoading(true);
    try {
      const session =
        mode === 'login'
          ? await apiClient.login(email.trim(), password)
          : await apiClient.register(fullName.trim(), email.trim(), password, confirmPassword);
      onLoggedIn(session);
    } catch (err) {
      setError(err instanceof ApiError ? `${err.code}: ${err.message}` : 'Unable to reach Smart Inventory API.');
    } finally {
      setLoading(false);
    }
  }

  async function handleGuestAccess() {
    setError(null);
    setGuestLoading(true);
    try {
      const session = await apiClient.continueAsGuest();
      onLoggedIn(session);
    } catch (err) {
      setError(err instanceof ApiError ? `${err.code}: ${err.message}` : 'Unable to start Guest Demo session.');
    } finally {
      setGuestLoading(false);
    }
  }

  return (
    <div className="login-stage">
      <div style={{ width: '100%', maxWidth: 480, display: 'flex', flexDirection: 'column', gap: 16 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <StatusChip label="Smart Inventory • Liquid Glass Admin" tone="info" />
          <button type="button" className="glass-btn" onClick={onToggleTheme}>
            {theme === 'light' ? 'Dark Mode' : 'Light Mode'}
          </button>
        </div>

        <GlassCard
          title={mode === 'login' ? 'Sign in to Smart Inventory' : 'Create Your Smart Inventory Account'}
          subtitle={`Independent Admin Backend (Architecture A): ${API_BASE_URL}`}
        >
          <div style={{ display: 'flex', gap: 8, marginBottom: 16 }} role="tablist" aria-label="Authentication Mode">
            <button
              type="button"
              role="tab"
              aria-selected={mode === 'login'}
              className={`glass-btn ${mode === 'login' ? 'primary' : ''}`}
              style={{ flex: 1 }}
              onClick={() => switchMode('login')}
            >
              Sign In
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={mode === 'register'}
              className={`glass-btn ${mode === 'register' ? 'primary' : ''}`}
              style={{ flex: 1 }}
              onClick={() => switchMode('register')}
            >
              Create Account
            </button>
          </div>

          {error && (
            <div className="alert-banner error" role="alert" style={{ marginBottom: 14 }}>
              <span>{error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            {mode === 'register' && (
              <label className="field-label">
                Full Name
                <input
                  type="text"
                  className="glass-input"
                  placeholder="Jordan Lee"
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  required
                  minLength={2}
                  autoComplete="name"
                />
              </label>
            )}

            <label className="field-label">
              Email Address
              <input
                type="email"
                className="glass-input"
                placeholder="name@smartinventory.app"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                autoComplete={mode === 'login' ? 'username' : 'email'}
              />
            </label>

            <label className="field-label">
              Password
              <input
                type="password"
                className="glass-input"
                placeholder={mode === 'register' ? 'Minimum 8 characters' : 'Enter your password'}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
                minLength={mode === 'register' ? 8 : undefined}
                autoComplete={mode === 'login' ? 'current-password' : 'new-password'}
              />
            </label>

            {mode === 'register' && (
              <label className="field-label">
                Confirm Password
                <input
                  type="password"
                  className="glass-input"
                  placeholder="Re-enter your password"
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  required
                  autoComplete="new-password"
                />
              </label>
            )}

            <button
              type="submit"
              className="glass-btn primary"
              disabled={loading || guestLoading}
              style={{ width: '100%', padding: '12px 16px' }}
            >
              {loading
                ? mode === 'login'
                  ? 'Authenticating…'
                  : 'Creating Account…'
                : mode === 'login'
                  ? 'Sign In'
                  : 'Create Account'}
            </button>
          </form>

          <div
            style={{
              marginTop: 16,
              paddingTop: 14,
              borderTop: '1px solid var(--glass-border-outer)',
              display: 'flex',
              flexDirection: 'column',
              gap: 8,
            }}
          >
            <button
              type="button"
              className="glass-btn"
              disabled={loading || guestLoading}
              onClick={() => void handleGuestAccess()}
              style={{ width: '100%', padding: '10px 16px' }}
            >
              {guestLoading ? 'Opening Demo Workspace…' : 'Continue as Guest (Demo Workspace)'}
            </button>
            <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)', textAlign: 'center' }}>
              Guest Mode opens an isolated, read-only Demo Workspace with sample inventory data. Note: Independent Admin Backend (:4001) enforces OWNER/ADMIN/MANAGER sign-in and rejects Guest/Self-Registration with HTTP 403 unless running in unified demo mode.
            </div>
          </div>
        </GlassCard>

        {((import.meta as unknown as { env?: { DEV?: boolean; VITE_SHOW_DEMO_HINTS?: string } }).env?.DEV ||
          (import.meta as unknown as { env?: { VITE_SHOW_DEMO_HINTS?: string } }).env?.VITE_SHOW_DEMO_HINTS === 'true') && (
          <GlassCard title="Seeded RBAC Demo Accounts" subtitle="Visible only in development/demo mode (FAUD-LOW-03)">
            <div style={{ fontSize: '0.82rem', color: 'var(--text-secondary)', display: 'grid', gap: 6 }}>
              <div><strong>OWNER:</strong> owner@smartinventory.app</div>
              <div><strong>ADMIN:</strong> admin@smartinventory.app</div>
              <div><strong>MANAGER:</strong> manager@smartinventory.app</div>
              <div><strong>STAFF (Mobile User Backend :4000):</strong> staff@smartinventory.app</div>
              <div style={{ color: 'var(--text-muted)', marginTop: 4 }}>
                See <code>docs/final_handover/DEMONSTRATION_GUIDE.md</code> or <code>backend/src/db/seed.js</code> locally.
              </div>
            </div>
          </GlassCard>
        )}
      </div>
    </div>
  );
}
