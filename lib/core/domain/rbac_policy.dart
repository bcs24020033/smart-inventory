/// Confirmed RBAC Built-In Roles & Permission Policy Evaluator.
/// Aligned to Smart Inventory Revision 12A.3 Decisions D08, D18, D20,
/// RBAC-01, RBAC-02, and RBAC-03.
///
/// Only confirmed built-in roles and confirmed permission rules are encoded here;
/// unresolved custom-role and undecided policy questions remain OPEN.
library;

import 'lifecycle_models.dart';

/// Built-in Workspace roles protected from deletion (D18).
enum WorkspaceRole {
  owner,
  admin,
  manager,
  staff;

  bool get isBuiltIn => true;

  bool get isOwner => this == WorkspaceRole.owner;

  bool get isManagerOrHigher =>
      this == WorkspaceRole.owner ||
      this == WorkspaceRole.admin ||
      this == WorkspaceRole.manager;

  bool get isAdminOrHigher =>
      this == WorkspaceRole.owner || this == WorkspaceRole.admin;
}

/// Confirmed permission gates derived strictly from D08, D18, D20, RBAC-01..03.
enum ConfirmedPermission {
  /// Read-only operational inspection (allowed in ACTIVE & ARCHIVED workspaces).
  operationalRead(isWriteOperation: false),

  /// Archive or delete a Workspace — OWNER exclusive (RBAC-01).
  workspaceArchiveOrDelete(isWriteOperation: true),

  /// Submit a formal Disposal Request — STAFF and higher (RBAC-02).
  disposalRequestSubmit(isWriteOperation: true),

  /// Approve and execute a formal Disposal movement — MANAGER and higher (RBAC-02).
  disposalApproveAndExecute(isWriteOperation: true),

  /// Authorize resolution of a Transfer Variance — MANAGER and higher (D20).
  transferVarianceResolve(isWriteOperation: true),

  /// Read independent AuditLog records — OWNER and ADMIN (D02, RBAC-03).
  auditLogRead(isWriteOperation: false);

  final bool isWriteOperation;
  const ConfirmedPermission({required this.isWriteOperation});
}

/// Deterministic authorization decision result (RBAC-03).
class RbacDecision {
  final bool allowed;
  final String? denialReason;

  const RbacDecision.allow() : allowed = true, denialReason = null;
  const RbacDecision.deny(this.denialReason) : allowed = false;
}

/// Authoritative RBAC evaluator enforcing confirmed D08, D18, D20, RBAC-01..03.
abstract class RbacPolicy {
  /// Evaluates whether an actor with [role] and [isMembershipActive] may perform
  /// [permission] within a workspace in [workspaceState].
  static RbacDecision evaluate({
    required WorkspaceRole role,
    required bool isMembershipActive,
    required WorkspaceOperationalState workspaceState,
    required ConfirmedPermission permission,
  }) {
    if (!isMembershipActive) {
      return const RbacDecision.deny(
        'Workspace membership is not active (RBAC-03).',
      );
    }

    if (workspaceState == WorkspaceOperationalState.deleted) {
      return const RbacDecision.deny(
        'Workspace is DELETED and cannot be accessed operationally (D08).',
      );
    }

    if (permission.isWriteOperation && !workspaceState.allowsOperationalWrites) {
      return RbacDecision.deny(
        'Workspace state "${workspaceState.name}" does not permit operational writes (D08).',
      );
    }

    switch (permission) {
      case ConfirmedPermission.operationalRead:
        return const RbacDecision.allow();
      case ConfirmedPermission.workspaceArchiveOrDelete:
        return role.isOwner
            ? const RbacDecision.allow()
            : const RbacDecision.deny(
                'Only OWNER may archive or delete a Workspace (RBAC-01).',
              );
      case ConfirmedPermission.disposalRequestSubmit:
        return const RbacDecision.allow();
      case ConfirmedPermission.disposalApproveAndExecute:
        return role.isManagerOrHigher
            ? const RbacDecision.allow()
            : const RbacDecision.deny(
                'STAFF may only submit Disposal Requests; MANAGER or higher '
                'must approve and execute disposals (RBAC-02).',
              );
      case ConfirmedPermission.transferVarianceResolve:
        return role.isManagerOrHigher
            ? const RbacDecision.allow()
            : const RbacDecision.deny(
                'Transfer variance resolution requires authorized MANAGER or '
                'higher approval (D20).',
              );
      case ConfirmedPermission.auditLogRead:
        return role.isAdminOrHigher
            ? const RbacDecision.allow()
            : const RbacDecision.deny(
                'AuditLog inspection requires OWNER or ADMIN role (D02, RBAC-03).',
              );
    }
  }
}
