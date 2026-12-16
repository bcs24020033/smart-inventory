import React, { useState } from 'react';
import { apiClient } from '../api/client';
import type {
  AuditLog,
  CustomRole,
  NotificationItem,
  WorkspaceMember,
  WorkspaceSummary,
} from '../api/types';
import { GlassCard, GlassConfirmModal, GlassDialog, StatusChip } from '../components/GlassUI';

/**
 * Matches backend VALID_CUSTOM_PERMISSIONS allowlist (FAUD-MED-06).
 * Explicitly excludes OWNER-exclusive '*', 'workspace:archive', and 'role:manage'.
 */
const ASSIGNABLE_CUSTOM_PERMISSIONS = [
  'workspace:read',
  'member:manage',
  'catalog:read',
  'catalog:write',
  'warehouse:write',
  'inventory:read',
  'inventory:move',
  'inventory:reserve',
  'disposal:request',
  'disposal:approve',
  'reversal:post',
  'batch:quarantine',
  'transfer:manage',
  'transfer:variance_approve',
  'audit:read',
  'reports:read',
  'upload:write',
] as const;

export function AdminGovernancePage({
  workspace,
  members,
  customRoles,
  auditLogs,
  notifications,
  isArchived: isArchivedProp,
  isGuest = false,
  onReload,
  onNotify,
  onExportAuditCsv,
}: {
  workspace: WorkspaceSummary;
  members: WorkspaceMember[];
  customRoles: CustomRole[];
  auditLogs: AuditLog[];
  notifications: NotificationItem[];
  isArchived?: boolean;
  isGuest?: boolean;
  onReload: () => Promise<void>;
  onNotify: (msg: string, isError?: boolean) => void;
  onExportAuditCsv?: () => void;
}) {
  const isArchived = isArchivedProp ?? workspace.status === 'ARCHIVED';
  const isOwner = workspace.role === 'OWNER';
  const isAdminOrOwner = ['OWNER', 'ADMIN'].includes(workspace.role);
  const [auditSearch, setAuditSearch] = useState('');

  const [showInvite, setShowInvite] = useState(false);
  const [inviteEmail, setInviteEmail] = useState('');
  const [inviteName, setInviteName] = useState('');
  const [inviteRole, setInviteRole] = useState<'ADMIN' | 'MANAGER' | 'STAFF'>('STAFF');

  const [editingMember, setEditingMember] = useState<WorkspaceMember | null>(null);
  const [editMemberRole, setEditMemberRole] = useState<'OWNER' | 'ADMIN' | 'MANAGER' | 'STAFF'>('STAFF');
  const [editMemberCustomRoleId, setEditMemberCustomRoleId] = useState<string>('');

  const [showRoleModal, setShowRoleModal] = useState(false);
  const [roleName, setRoleName] = useState('');
  const [roleDesc, setRoleDesc] = useState('');
  const [selectedPerms, setSelectedPerms] = useState<string[]>([
    'catalog:read',
    'inventory:read',
    'reports:read',
  ]);

  const [confirmArchive, setConfirmArchive] = useState(false);
  const [revokeTarget, setRevokeTarget] = useState<WorkspaceMember | null>(null);

  function togglePerm(perm: string) {
    setSelectedPerms((prev) =>
      prev.includes(perm) ? prev.filter((p) => p !== perm) : [...prev, perm],
    );
  }

  function openEditMember(m: WorkspaceMember) {
    setEditingMember(m);
    setEditMemberRole(m.role);
    setEditMemberCustomRoleId(m.custom_role_id || '');
  }

  async function handleInvite(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', `/workspaces/${workspace.id}/members`, {
        email: inviteEmail,
        displayName: inviteName,
        role: inviteRole,
      });
      setShowInvite(false);
      setInviteEmail('');
      setInviteName('');
      await onReload();
      onNotify(`Invited ${inviteEmail} as ${inviteRole}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleUpdateMember(e: React.FormEvent) {
    e.preventDefault();
    if (!editingMember) return;
    try {
      await apiClient.request('PATCH', `/workspaces/${workspace.id}/members/${editingMember.id}`, {
        role: editMemberRole,
        customRoleId: editMemberCustomRoleId || null,
      });
      setEditingMember(null);
      await onReload();
      onNotify(`Updated role for ${editingMember.email}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleRevoke(member: WorkspaceMember) {
    try {
      await apiClient.request('PATCH', `/workspaces/${workspace.id}/members/${member.id}`, { status: 'REVOKED' });
      setRevokeTarget(null);
      await onReload();
      onNotify(`Revoked ${member.email}. Active sessions blocked immediately.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateCustomRole(e: React.FormEvent) {
    e.preventDefault();
    if (selectedPerms.length === 0) {
      onNotify('Select at least one permission for the custom role.', true);
      return;
    }
    try {
      await apiClient.request('POST', `/workspaces/${workspace.id}/custom-roles`, {
        name: roleName,
        description: roleDesc,
        permissions: selectedPerms,
      });
      setShowRoleModal(false);
      setRoleName('');
      setRoleDesc('');
      setSelectedPerms(['catalog:read', 'inventory:read', 'reports:read']);
      await onReload();
      onNotify(`Created custom role ${roleName}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleWorkspaceStatus(status: 'ACTIVE' | 'ARCHIVED') {
    try {
      await apiClient.request('PATCH', `/workspaces/${workspace.id}/status`, { status });
      setConfirmArchive(false);
      await onReload();
      onNotify(`Workspace status changed to ${status}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleMarkRead(id: string) {
    try {
      await apiClient.request('POST', `/notifications/${id}/read`, {});
      await onReload();
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      <GlassCard
        title={`Workspace Governance — ${workspace.name}`}
        subtitle={`Your Role: ${isGuest ? 'GUEST (READ-ONLY)' : workspace.role} • Status: ${workspace.status}`}
        actions={
          isOwner && !isGuest ? (
            workspace.status === 'ACTIVE' ? (
              <button type="button" className="glass-btn danger" onClick={() => setConfirmArchive(true)}>
                Archive Workspace (RBAC-01)
              </button>
            ) : workspace.status === 'ARCHIVED' ? (
              <button type="button" className="glass-btn primary" onClick={() => void handleWorkspaceStatus('ACTIVE')}>
                Reactivate Workspace
              </button>
            ) : null
          ) : undefined
        }
      >
        <div className="two-col">
          <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
              <h3 style={{ margin: 0, fontSize: '0.96rem' }}>Team Members (Group C Soft Revocation)</h3>
              {isAdminOrOwner && !isArchived && (
                <button type="button" className="glass-btn primary" onClick={() => setShowInvite(true)}>
                  + Invite
                </button>
              )}
            </div>
            <div className="glass-table-wrap">
              <table className="glass-table">
                <thead><tr><th>User</th><th>Role</th><th>Status</th><th>Action</th></tr></thead>
                <tbody>
                  {members.map((m) => (
                    <tr key={m.id}>
                      <td><strong>{m.display_name}</strong><div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>{m.email}</div></td>
                      <td><StatusChip label={m.role} tone="info" /> {m.custom_role_name ? <StatusChip label={m.custom_role_name} tone="warning" /> : null}</td>
                      <td><StatusChip label={m.status} tone={m.status === 'ACTIVE' ? 'success' : 'danger'} /></td>
                      <td style={{ display: 'flex', gap: 6 }}>
                        {isAdminOrOwner && !isArchived && m.status === 'ACTIVE' && (
                          <>
                            <button type="button" className="glass-btn" onClick={() => openEditMember(m)}>
                              Edit Role
                            </button>
                            <button type="button" className="glass-btn danger" onClick={() => setRevokeTarget(m)}>
                              Revoke
                            </button>
                          </>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
              <h3 style={{ margin: 0, fontSize: '0.96rem' }}>Custom Roles (D04 / D18 / OPEN-WS-07)</h3>
              {isOwner && !isArchived && (
                <button type="button" className="glass-btn" onClick={() => setShowRoleModal(true)}>
                  + Custom Role
                </button>
              )}
            </div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
              {customRoles.length === 0 ? (
                <p className="empty-state">No custom roles configured yet. Built-in workspace roles apply.</p>
              ) : (
                customRoles.map((cr) => (
                  <div key={cr.id} className="glass-card" style={{ padding: 12 }}>
                    <strong>{cr.name}</strong>
                    <p style={{ margin: '4px 0', fontSize: '0.82rem', color: 'var(--text-muted)' }}>{cr.description}</p>
                    <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                      {cr.permissions.map((p) => <StatusChip key={p} label={p} tone="info" />)}
                    </div>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>
      </GlassCard>

      <div className="two-col">
        <GlassCard title="Notifications (D03 Per-User Read Receipts)">
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            {notifications.length === 0 ? (
              <p className="empty-state">No operational notifications for this workspace.</p>
            ) : (
              notifications.map((n) => (
                <div key={n.id} className="glass-card" style={{ padding: 12, opacity: n.isRead ? 0.7 : 1 }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
                    <strong>{n.title}</strong>
                    <StatusChip label={n.isRead ? 'READ' : n.severity} tone={n.isRead ? 'info' : n.severity === 'CRITICAL' ? 'danger' : 'warning'} />
                  </div>
                  <p style={{ margin: '6px 0', fontSize: '0.84rem', color: 'var(--text-secondary)' }}>{n.body}</p>
                  {!n.isRead && !isGuest && (
                    <button type="button" className="glass-btn" onClick={() => void handleMarkRead(n.id)}>Mark Read</button>
                  )}
                </div>
              ))
            )}
          </div>
        </GlassCard>

        <GlassCard
          title="Append-Only Audit Trail"
          subtitle={isAdminOrOwner ? 'Protected by SQLite immutability triggers' : 'Requires OWNER/ADMIN or audit:read'}
          actions={
            onExportAuditCsv && auditLogs.length > 0 ? (
              <button type="button" className="glass-btn" onClick={onExportAuditCsv}>
                Export Audit CSV
              </button>
            ) : undefined
          }
        >
          {auditLogs.length > 0 && (
            <div style={{ marginBottom: 10 }}>
              <input
                type="search"
                className="glass-input"
                aria-label="Filter audit logs"
                placeholder="Filter audit trail by action, actor, or summary..."
                value={auditSearch}
                onChange={(e) => setAuditSearch(e.target.value)}
              />
            </div>
          )}
          {auditLogs.length === 0 ? (
            <p style={{ color: 'var(--text-muted)', fontSize: '0.88rem' }}>No audit entries accessible for your role.</p>
          ) : (() => {
            const q = auditSearch.trim().toLowerCase();
            const filtered = q
              ? auditLogs.filter(
                  (l) =>
                    l.action.toLowerCase().includes(q) ||
                    l.summary.toLowerCase().includes(q) ||
                    (l.actor_email || '').toLowerCase().includes(q) ||
                    (l.actor_name || '').toLowerCase().includes(q),
                )
              : auditLogs;
            if (filtered.length === 0) {
              return <p className="empty-state">No audit entries match &ldquo;{auditSearch}&rdquo;.</p>;
            }
            return (
              <div className="glass-table-wrap">
                <table className="glass-table">
                  <thead><tr><th>Time</th><th>Actor</th><th>Action</th><th>Summary</th></tr></thead>
                  <tbody>
                    {filtered.slice(0, 25).map((log) => (
                      <tr key={log.id}>
                        <td style={{ whiteSpace: 'nowrap', fontSize: '0.78rem' }}>{new Date(log.created_at).toLocaleString()}</td>
                        <td>{log.actor_name || log.actor_email || 'System'} ({log.actor_role})</td>
                        <td><code>{log.action}</code></td>
                        <td>{log.summary}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            );
          })()}
        </GlassCard>
      </div>

      <GlassDialog open={showInvite} title="Invite Workspace Member" onClose={() => setShowInvite(false)}>
        <form onSubmit={handleInvite} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">Email<input type="email" className="glass-input" value={inviteEmail} onChange={(e) => setInviteEmail(e.target.value)} required /></label>
          <label className="field-label">Display Name<input className="glass-input" value={inviteName} onChange={(e) => setInviteName(e.target.value)} required /></label>
          <label className="field-label">
            Role
            <select className="glass-select" value={inviteRole} onChange={(e) => setInviteRole(e.target.value as typeof inviteRole)}>
              <option value="ADMIN">ADMIN</option>
              <option value="MANAGER">MANAGER</option>
              <option value="STAFF">STAFF</option>
            </select>
          </label>
          <button type="submit" className="glass-btn primary">Send Invite</button>
        </form>
      </GlassDialog>

      <GlassDialog
        open={editingMember !== null}
        title={editingMember ? `Edit Member Role — ${editingMember.display_name}` : 'Edit Member Role'}
        onClose={() => setEditingMember(null)}
      >
        <form onSubmit={handleUpdateMember} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Built-In Role
            <select
              className="glass-select"
              value={editMemberRole}
              onChange={(e) => setEditMemberRole(e.target.value as typeof editMemberRole)}
            >
              {isOwner && <option value="OWNER">OWNER</option>}
              <option value="ADMIN">ADMIN</option>
              <option value="MANAGER">MANAGER</option>
              <option value="STAFF">STAFF</option>
            </select>
          </label>
          <label className="field-label">
            Optional Custom Role Override (D04)
            <select
              className="glass-select"
              value={editMemberCustomRoleId}
              onChange={(e) => setEditMemberCustomRoleId(e.target.value)}
            >
              <option value="">None (Use Built-In Role Only)</option>
              {customRoles.map((cr) => (
                <option key={cr.id} value={cr.id}>{cr.name}</option>
              ))}
            </select>
          </label>
          <button type="submit" className="glass-btn primary">Save Member Role</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showRoleModal} title="Create Custom Role (D04 / OWNER Only)" onClose={() => setShowRoleModal(false)}>
        <form onSubmit={handleCreateCustomRole} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">Role Name<input className="glass-input" value={roleName} onChange={(e) => setRoleName(e.target.value)} required /></label>
          <label className="field-label">Description<input className="glass-input" value={roleDesc} onChange={(e) => setRoleDesc(e.target.value)} /></label>
          <div>
            <div className="field-label" style={{ marginBottom: 6 }}>Allowed Permissions (FAUD-MED-06 Allowlist)</div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(185px, 1fr))', gap: 6 }}>
              {ASSIGNABLE_CUSTOM_PERMISSIONS.map((perm) => (
                <label key={perm} style={{ display: 'flex', gap: 6, alignItems: 'center', fontSize: '0.8rem' }}>
                  <input
                    type="checkbox"
                    checked={selectedPerms.includes(perm)}
                    onChange={() => togglePerm(perm)}
                  />
                  <code>{perm}</code>
                </label>
              ))}
            </div>
          </div>
          <button type="submit" className="glass-btn primary">Create Role</button>
        </form>
      </GlassDialog>

      <GlassConfirmModal
        open={confirmArchive}
        title="Archive Workspace (RBAC-01)?"
        message={`Archiving ${workspace.name} places it into HTTP 423 read-only mode and pauses outbound sync. Audit logs remain retained.`}
        confirmLabel="Archive Workspace"
        isDestructive
        onCancel={() => setConfirmArchive(false)}
        onConfirm={() => void handleWorkspaceStatus('ARCHIVED')}
      />

      <GlassConfirmModal
        open={revokeTarget !== null}
        title="Revoke Workspace Membership?"
        message={revokeTarget ? `Soft-revoke ${revokeTarget.display_name} (${revokeTarget.email})? Their active access will be blocked immediately while audit history remains preserved.` : ''}
        confirmLabel="Revoke Membership"
        isDestructive
        onCancel={() => setRevokeTarget(null)}
        onConfirm={() => {
          if (revokeTarget) void handleRevoke(revokeTarget);
        }}
      />
    </div>
  );
}
