import type { AuthSession } from './types';

const viteEnv = (import.meta as unknown as { env?: Record<string, string> }).env;
export const API_BASE_URL =
  viteEnv?.VITE_ADMIN_API_BASE_URL ||
  viteEnv?.VITE_API_BASE_URL ||
  'http://localhost:4001/api/v1';

export class ApiError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export class SmartInventoryApiClient {
  private accessToken: string | null = null;
  private refreshToken: string | null = null;
  private workspaceId: string | null = null;
  private onTokensUpdated?: (accessToken: string, refreshToken: string) => void;
  private onUnauthorized?: () => void;
  private refreshInFlight: Promise<boolean> | null = null;

  configure(opts: {
    accessToken: string | null;
    refreshToken: string | null;
    workspaceId: string | null;
    onTokensUpdated?: (accessToken: string, refreshToken: string) => void;
    onUnauthorized?: () => void;
  }) {
    this.accessToken = opts.accessToken;
    this.refreshToken = opts.refreshToken;
    this.workspaceId = opts.workspaceId;
    this.onTokensUpdated = opts.onTokensUpdated;
    this.onUnauthorized = opts.onUnauthorized;
  }

  private buildUrl(path: string): string {
    const cleanBase = API_BASE_URL.replace(/\/+$/, '');
    const cleanPath = path.startsWith('/') ? path : `/${path}`;
    return `${cleanBase}${cleanPath}`;
  }

  async request<T>(
    method: string,
    path: string,
    body?: unknown,
    extraHeaders: Record<string, string> = {},
    allowRefresh = true,
  ): Promise<T> {
    const headers: Record<string, string> = {
      Accept: 'application/json',
      ...extraHeaders,
    };
    if (body !== undefined) {
      headers['Content-Type'] = 'application/json';
    }
    if (this.accessToken) {
      headers.Authorization = `Bearer ${this.accessToken}`;
    }
    if (this.workspaceId) {
      headers['X-Workspace-Id'] = this.workspaceId;
    }

    const res = await fetch(this.buildUrl(path), {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });

    if (res.status === 401 && allowRefresh && this.refreshToken && !path.includes('/auth/')) {
      const refreshed = await this.tryRefresh();
      if (refreshed) {
        return this.request<T>(method, path, body, extraHeaders, false);
      }
      this.onUnauthorized?.();
    }

    const text = await res.text();
    let json: Record<string, unknown> = {};
    if (text) {
      try {
        json = JSON.parse(text);
      } catch {
        json = { message: text };
      }
    }
    if (!res.ok) {
      throw new ApiError(
        res.status,
        String(json.error || 'API_ERROR'),
        String(json.message || `Request failed with HTTP ${res.status}`),
      );
    }
    return json as T;
  }

  private async tryRefresh(): Promise<boolean> {
    if (!this.refreshToken) return false;
    // Deduplicate concurrent refresh attempts so single-use rotated refresh tokens
    // do not race and log out the user during Promise.all workspace reloads.
    if (this.refreshInFlight) {
      return this.refreshInFlight;
    }
    const tokenToUse = this.refreshToken;
    this.refreshInFlight = (async () => {
      try {
        const res = await fetch(this.buildUrl('/auth/refresh'), {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ refreshToken: tokenToUse }),
        });
        if (!res.ok) return false;
        const data = await res.json();
        if (data.accessToken && data.refreshToken) {
          this.accessToken = data.accessToken;
          this.refreshToken = data.refreshToken;
          this.onTokensUpdated?.(data.accessToken, data.refreshToken);
          return true;
        }
        return false;
      } catch {
        return false;
      } finally {
        this.refreshInFlight = null;
      }
    })();
    return this.refreshInFlight;
  }

  async downloadCsv(
    type: 'balances' | 'transactions' | 'audit',
    allowRefresh = true,
  ): Promise<{ csv: string; filename: string }> {
    const headers: Record<string, string> = { Accept: 'text/csv' };
    if (this.accessToken) headers.Authorization = `Bearer ${this.accessToken}`;
    if (this.workspaceId) headers['X-Workspace-Id'] = this.workspaceId;

    const res = await fetch(this.buildUrl(`/reports/export?type=${encodeURIComponent(type)}`), {
      method: 'GET',
      headers,
    });

    if (res.status === 401 && allowRefresh && this.refreshToken) {
      const refreshed = await this.tryRefresh();
      if (refreshed) {
        return this.downloadCsv(type, false);
      }
      this.onUnauthorized?.();
    }

    const body = await res.text();
    if (!res.ok) {
      let msg = `Export failed with HTTP ${res.status}`;
      let code = 'EXPORT_ERROR';
      try {
        const parsed = JSON.parse(body);
        if (parsed.message) msg = String(parsed.message);
        if (parsed.error) code = String(parsed.error);
      } catch {
        // plain text
      }
      throw new ApiError(res.status, code, msg);
    }

    const cd = res.headers?.get?.('content-disposition') || '';
    const match = /filename="([^"]+)"/.exec(cd);
    const filename = match?.[1] || `smart_inventory_${type}.csv`;
    return { csv: body, filename };
  }

  async login(email: string, password: string): Promise<AuthSession> {
    return this.request<AuthSession>('POST', '/auth/login', { email, password }, {}, false);
  }

  async register(
    fullName: string,
    email: string,
    password: string,
    confirmPassword: string,
  ): Promise<AuthSession> {
    return this.request<AuthSession>(
      'POST',
      '/auth/register',
      { fullName, email, password, confirmPassword },
      {},
      false,
    );
  }

  async continueAsGuest(): Promise<AuthSession> {
    return this.request<AuthSession>('POST', '/auth/guest', {}, {}, false);
  }

  async changePassword(
    currentPassword: string,
    newPassword: string,
  ): Promise<{ ok: boolean; accessToken: string; refreshToken: string; user: AuthSession['user'] }> {
    return this.request('POST', '/auth/change-password', { currentPassword, newPassword });
  }

  async logout(): Promise<void> {
    if (!this.refreshToken && !this.accessToken) return;
    try {
      await this.request(
        'POST',
        '/auth/logout',
        this.refreshToken ? { refreshToken: this.refreshToken } : {},
        {},
        false,
      );
    } catch {
      // best effort
    }
  }

  async uploadImageBase64(filename: string, base64: string): Promise<{ file: { id: string; url: string; mimeType: string; byteSize: number } }> {
    return this.request('POST', '/uploads/images', { filename, base64 });
  }
}

export const apiClient = new SmartInventoryApiClient();
