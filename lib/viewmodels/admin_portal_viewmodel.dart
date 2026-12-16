/// Mobile Admin Portal ViewModel communicating exclusively with the Independent
/// Admin Backend (port 4001, JWT audience `smart-inventory-admin`).
/// Supports Dashboard/Oversight, Inventory & FEFO Expiration Monitoring,
/// Catalog & Warehouse Management, User/Role/Governance Controls, Audit Logs,
/// and CSV Exports — always respecting server-side RBAC enforcement.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../services/http_rest_api_service.dart';
import 'error_formatter.dart';

class AdminPortalViewModel extends ChangeNotifier {
  final HttpRestApiService? _adminHttpApi;

  String? _workspaceId;
  bool _isLoading = false;
  String? _errorMessage;
  String? _statusMessage;

  Map<String, dynamic> _overview = const {};
  Map<String, dynamic> _dashboard = const {};
  List<Map<String, dynamic>> _balances = const [];
  List<Map<String, dynamic>> _batches = const [];
  List<Map<String, dynamic>> _products = const [];
  List<Map<String, dynamic>> _warehouses = const [];
  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _customRoles = const [];
  List<Map<String, dynamic>> _auditLogs = const [];
  List<Map<String, dynamic>> _uoms = const [];
  List<Map<String, dynamic>> _categories = const [];

  AdminPortalViewModel({HttpRestApiService? adminHttpApi})
    : _adminHttpApi = adminHttpApi;

  bool get isLoading => _isLoading;
  bool get isConnectedToAdminBackend => _adminHttpApi != null;
  String? get workspaceId => _workspaceId;
  String? get errorMessage => _errorMessage;
  String? get statusMessage => _statusMessage;

  Map<String, dynamic> get overview => _overview;
  Map<String, dynamic> get dashboard => _dashboard;
  List<Map<String, dynamic>> get balances => _balances;
  List<Map<String, dynamic>> get batches => _batches;
  List<Map<String, dynamic>> get products => _products;
  List<Map<String, dynamic>> get warehouses => _warehouses;
  List<Map<String, dynamic>> get members => _members;
  List<Map<String, dynamic>> get customRoles => _customRoles;
  List<Map<String, dynamic>> get auditLogs => _auditLogs;
  List<Map<String, dynamic>> get uoms => _uoms;
  List<Map<String, dynamic>> get categories => _categories;

  void clearMessages() {
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  Future<void> bindWorkspace(
    String? workspaceId, {
    bool canReadGovernance = true,
  }) async {
    _workspaceId = workspaceId;
    if (workspaceId == null) {
      _overview = const {};
      _dashboard = const {};
      _balances = const [];
      _batches = const [];
      _products = const [];
      _warehouses = const [];
      _members = const [];
      _customRoles = const [];
      _auditLogs = const [];
      _uoms = const [];
      _categories = const [];
      _errorMessage = null;
      notifyListeners();
      return;
    }
    await refreshAll(canReadGovernance: canReadGovernance);
  }

  Future<void> refreshAll({bool canReadGovernance = true}) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Operational oversight endpoints (available to OWNER, ADMIN, MANAGER)
      final dashJson = await api.get(
        workspaceId: wsId,
        path: '/reports/dashboard',
      );
      _dashboard = Map<String, dynamic>.from(dashJson);

      final results = await Future.wait([
        api.get(workspaceId: wsId, path: '/inventory/balances'),
        api.get(workspaceId: wsId, path: '/batches'),
        api.get(workspaceId: wsId, path: '/products'),
        api.get(workspaceId: wsId, path: '/warehouses'),
        api.get(workspaceId: wsId, path: '/units'),
        api.get(workspaceId: wsId, path: '/categories'),
      ]);

      _balances = _extractList(results[0], 'balances');
      _batches = _extractList(results[1], 'batches');
      _products = _extractList(results[2], 'products');
      _warehouses = _extractList(results[3], 'warehouses');
      _uoms = _extractList(results[4], 'units')
          .where((u) => '${u['dimension'] ?? ''}'.toUpperCase() != 'PACKAGING')
          .toList(growable: false);
      _categories = _extractList(results[5], 'categories');

      // Governance & Audit endpoints (OWNER / ADMIN / audit:read — backend enforces 403)
      if (canReadGovernance) {
        try {
          final ov = await api.get(workspaceId: wsId, path: '/admin/overview');
          _overview = Map<String, dynamic>.from(ov);
        } catch (_) {
          _overview = const {};
        }
        try {
          final mem = await api.get(
            workspaceId: wsId,
            path: '/workspaces/$wsId/members',
          );
          _members = _extractList(mem, 'members');
        } catch (_) {
          _members = const [];
        }
        try {
          final roles = await api.get(
            workspaceId: wsId,
            path: '/workspaces/$wsId/custom-roles',
          );
          _customRoles = _extractList(roles, 'customRoles');
        } catch (_) {
          _customRoles = const [];
        }
        try {
          final audits = await api.get(workspaceId: wsId, path: '/audit-logs');
          _auditLogs = _extractList(audits, 'auditLogs');
        } catch (_) {
          _auditLogs = const [];
        }
      } else {
        _overview = const {};
        _members = const [];
        _customRoles = const [];
        _auditLogs = const [];
      }
    } catch (e) {
      _errorMessage = formatUserError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createWarehouse({
    required String code,
    required String name,
    String address = '',
  }) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    try {
      await api.postJson(
        path: '/warehouses',
        workspaceId: wsId,
        requireAuth: true,
        body: {
          'code': code.trim(),
          'name': name.trim(),
          'address': address.trim(),
        },
      );
      _statusMessage = 'Warehouse "$name" created on Admin Backend.';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createProduct({
    required String sku,
    required String name,
    required String baseUnitId,
    String? categoryId,
    bool isExpirable = true,
  }) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    var resolvedCategoryId =
        categoryId ??
        (_categories.isNotEmpty ? _categories.first['id'] as String? : null);
    if (resolvedCategoryId == null || resolvedCategoryId.isEmpty) {
      try {
        final createdCat = await api.postJson(
          path: '/categories',
          workspaceId: wsId,
          requireAuth: true,
          body: const {'name': 'General'},
        );
        final catMap = createdCat['category'];
        if (catMap is Map && catMap['id'] is String) {
          resolvedCategoryId = catMap['id'] as String;
        }
      } catch (e) {
        return formatUserError(e);
      }
    }
    if (resolvedCategoryId == null || resolvedCategoryId.isEmpty) {
      return 'A product category is required before creating products.';
    }
    try {
      await api.postJson(
        path: '/products',
        workspaceId: wsId,
        requireAuth: true,
        body: {
          'sku': sku.trim(),
          'name': name.trim(),
          'categoryId': resolvedCategoryId,
          'baseUnitId': baseUnitId,
          'batchTrackingEnabled': isExpirable,
        },
      );
      _statusMessage = 'Product "$sku" created on Admin Backend.';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> inviteMember({
    required String email,
    required String displayName,
    required String role,
  }) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    try {
      await api.postJson(
        path: '/workspaces/$wsId/members',
        workspaceId: wsId,
        requireAuth: true,
        body: {
          'email': email.trim().toLowerCase(),
          'displayName': displayName.trim(),
          'role': role.toUpperCase(),
        },
      );
      _statusMessage = 'Invited $email as $role (audited).';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> updateMember({
    required String membershipId,
    String? role,
    String? status,
  }) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    try {
      final body = <String, Object?>{};
      if (role != null) body['role'] = role.toUpperCase();
      if (status != null) body['status'] = status.toUpperCase();
      await api.patchJson(
        path: '/workspaces/$wsId/members/$membershipId',
        workspaceId: wsId,
        requireAuth: true,
        body: body,
      );
      _statusMessage = 'Member membership updated and audited.';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createCustomRole({
    required String name,
    required String description,
    required List<String> permissions,
  }) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    try {
      await api.postJson(
        path: '/workspaces/$wsId/custom-roles',
        workspaceId: wsId,
        requireAuth: true,
        body: {
          'name': name.trim(),
          'description': description.trim(),
          'permissions': permissions,
        },
      );
      _statusMessage = 'Custom role "$name" created (audited).';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> updateWorkspaceStatus(String status) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) return 'Admin backend not connected.';
    try {
      await api.patchJson(
        path: '/workspaces/$wsId/status',
        workspaceId: wsId,
        requireAuth: true,
        body: {'status': status.toUpperCase()},
      );
      _statusMessage = 'Workspace status changed to ${status.toUpperCase()}.';
      await refreshAll();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<({String? filePath, String? preview, String? error})> exportCsv(
    String type,
  ) async {
    final wsId = _workspaceId;
    final api = _adminHttpApi;
    if (wsId == null || api == null) {
      return (
        filePath: null,
        preview: null,
        error: 'Admin backend not connected.',
      );
    }
    try {
      final downloaded = await api.downloadCsv(workspaceId: wsId, type: type);
      Directory outDir;
      try {
        outDir = await getApplicationDocumentsDirectory();
      } catch (_) {
        outDir = Directory.systemTemp;
      }
      final safeName = downloaded.filename.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final outFile = File(
        '${outDir.path}${Platform.pathSeparator}$safeName',
      );
      await outFile.writeAsString(downloaded.csv, flush: true);
      final previewLines = downloaded.csv
          .split(RegExp(r'\r?\n'))
          .take(8)
          .join('\n');
      _statusMessage =
          'Exported $safeName (${downloaded.csv.length} bytes) from Admin Backend.';
      notifyListeners();
      return (filePath: outFile.path, preview: previewLines, error: null);
    } catch (e) {
      return (filePath: null, preview: null, error: formatUserError(e));
    }
  }

  static List<Map<String, dynamic>> _extractList(
    Map<String, Object?> json,
    String key,
  ) {
    final raw = json[key];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }
}
