/// Mobile CSV Report Export Service (DEF-04).
///
/// Supports workspace-scoped CSV exports for:
/// - `balances` (requires operational read / `reports:read`)
/// - `transactions` (requires operational read / `reports:read`)
/// - `audit` (requires `auditLogRead` / `audit:read`, blocked for STAFF & GUEST)
///
/// When online with a live [HttpRestApiService], downloads the authoritative
/// backend CSV from `/api/v1/reports/export`. When offline or using simulated
/// transport, generates a read-only local CSV snapshot with identical
/// spreadsheet formula-injection neutralization (`=`, `+`, `-`, `@`, `\t`, `\r`).
library;

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/repositories/inventory_repository_contract.dart';
import '../models/domain_entities.dart';
import 'api_exceptions.dart';
import 'http_rest_api_service.dart';

enum CsvExportType {
  balances('balances', 'Inventory Balances'),
  transactions('transactions', 'Stock Transactions'),
  audit('audit', 'Audit Logs');

  final String apiValue;
  final String displayLabel;
  const CsvExportType(this.apiValue, this.displayLabel);
}

class CsvExportResult {
  final CsvExportType type;
  final String filename;
  final String csvContent;
  final String savedFilePath;
  final bool fromServer;
  final int rowCount;

  const CsvExportResult({
    required this.type,
    required this.filename,
    required this.csvContent,
    required this.savedFilePath,
    required this.fromServer,
    required this.rowCount,
  });
}

class CsvExportService {
  /// Neutralizes spreadsheet formula injection (`=`, `+`, `-`, `@`, `\t`, `\r`)
  /// matching `backend/src/routes/reportRoutes.js`.
  static String sanitizeCsvCell(Object? value) {
    final raw = value == null ? '' : value.toString();
    final startsDangerous =
        raw.isNotEmpty &&
        (raw.startsWith('=') ||
            raw.startsWith('+') ||
            raw.startsWith('-') ||
            raw.startsWith('@') ||
            raw.startsWith('\t') ||
            raw.startsWith('\r'));
    final neutralized = startsDangerous ? "'$raw" : raw;
    return '"${neutralized.replaceAll('"', '""')}"';
  }

  static String formatCsvTable(
    List<String> headers,
    List<List<Object?>> rows,
  ) {
    final lines = <String>[
      headers.map(sanitizeCsvCell).join(','),
      ...rows.map((r) => r.map(sanitizeCsvCell).join(',')),
    ];
    return lines.join('\r\n');
  }

  static Future<Directory> _resolveExportDirectory(Directory? overrideDir) async {
    if (overrideDir != null) return overrideDir;
    try {
      final docs = await getApplicationDocumentsDirectory();
      return Directory('${docs.path}${Platform.pathSeparator}exports');
    } catch (_) {
      return Directory(
        '${Directory.systemTemp.path}${Platform.pathSeparator}smart_inventory_exports',
      );
    }
  }

  static Future<CsvExportResult> exportWorkspaceCsv({
    required String workspaceId,
    required CsvExportType type,
    required IInventoryRepository repository,
    required bool allowAuditExport,
    HttpRestApiService? httpApi,
    bool isOnline = false,
    Directory? exportDirectoryOverride,
  }) async {
    if (type == CsvExportType.audit && !allowAuditExport) {
      throw const AuthorizationApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Audit log CSV export requires OWNER or ADMIN permission.',
      );
    }

    String csv;
    String filename;
    bool fromServer = false;

    if (isOnline && httpApi != null) {
      try {
        final remote = await httpApi.downloadCsv(
          workspaceId: workspaceId,
          type: type.apiValue,
        );
        csv = remote.csv;
        filename = remote.filename;
        fromServer = true;
      } on NetworkApiException {
        // Offline fallback generates a local read-only snapshot without losing data.
        final local = await _buildLocalCsv(workspaceId, type, repository);
        csv = local.csv;
        filename = local.filename;
      }
    } else {
      final local = await _buildLocalCsv(workspaceId, type, repository);
      csv = local.csv;
      filename = local.filename;
    }

    final exportDir = await _resolveExportDirectory(exportDirectoryOverride);
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    final sanitizedFilename = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final outFile = File(
      '${exportDir.path}${Platform.pathSeparator}$sanitizedFilename',
    );
    await outFile.writeAsString(csv, flush: true);

    final lineCount = csv
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .length;

    return CsvExportResult(
      type: type,
      filename: sanitizedFilename,
      csvContent: csv,
      savedFilePath: outFile.path,
      fromServer: fromServer,
      rowCount: lineCount > 0 ? lineCount - 1 : 0,
    );
  }

  static Future<({String csv, String filename})> _buildLocalCsv(
    String workspaceId,
    CsvExportType type,
    IInventoryRepository repository,
  ) async {
    final dateTag = DateTime.now().toUtc().toIso8601String().split('T').first;
    final filename =
        'smart_inventory_${workspaceId}_${type.apiValue}_local_$dateTag.csv';

    switch (type) {
      case CsvExportType.balances:
        final products = {
          for (final p in await repository.getProducts(workspaceId)) p.id: p,
        };
        final locations = {
          for (final l in await repository.getLocations(workspaceId)) l.id: l,
        };
        final batches = {
          for (final b in await repository.getBatches(workspaceId)) b.id: b,
        };
        final balances = await repository.getBalances(workspaceId);
        final rows = balances.map((b) {
          final p = products[b.productId];
          final l = locations[b.locationId];
          final batch = b.physicalBatchId != null
              ? batches[b.physicalBatchId!]
              : null;
          return <Object?>[
            p?.sku ?? b.productId,
            p?.name ?? b.productId,
            l?.code ?? b.locationId,
            l?.name ?? b.locationId,
            batch?.batchNumber ?? '',
            batch?.expiryDate?.toIso8601String().split('T').first ?? '',
            formatScaledQuantity(b.quantityScaled),
            formatScaledQuantity(b.reservedQuantityScaled),
            formatScaledQuantity(b.availableQuantityScaled),
            p?.unitConfig.baseUomCode ?? '',
            b.updatedAt.toIso8601String(),
          ];
        }).toList();
        return (
          csv: formatCsvTable(const [
            'SKU',
            'Product',
            'Location Code',
            'Location Name',
            'Batch',
            'Expiry',
            'On Hand',
            'Reserved',
            'Available',
            'Unit',
            'Updated At',
          ], rows),
          filename: filename,
        );

      case CsvExportType.transactions:
        final products = {
          for (final p in await repository.getProducts(workspaceId)) p.id: p,
        };
        final locations = {
          for (final l in await repository.getLocations(workspaceId)) l.id: l,
        };
        final txs = await repository.getTransactions(workspaceId);
        final rows = txs.map((t) {
          final p = products[t.productId];
          final l = locations[t.locationId];
          return <Object?>[
            t.id,
            t.occurredAt.toIso8601String(),
            t.type.name.toUpperCase(),
            t.status.name.toUpperCase(),
            p?.sku ?? t.productId,
            p?.name ?? t.productId,
            l?.code ?? t.locationId,
            t.physicalBatchId ?? '',
            formatScaledQuantity(t.canonicalQuantityDeltaScaled),
            t.unitSnapshot.baseUomCode,
            t.actorDisplayName,
            t.reason,
          ];
        }).toList();
        return (
          csv: formatCsvTable(const [
            'Transaction ID',
            'Timestamp',
            'Type',
            'Status',
            'SKU',
            'Product',
            'Location',
            'Batch',
            'Quantity Delta',
            'Unit',
            'Actor',
            'Notes',
          ], rows),
          filename: filename,
        );

      case CsvExportType.audit:
        final logs = await repository.getAuditLogs(workspaceId);
        final rows = logs.map((a) {
          return <Object?>[
            a.id,
            a.occurredAt.toIso8601String(),
            a.action,
            a.targetEntityType,
            a.targetEntityId,
            a.actorRoleSnapshot,
            a.actorDisplayName,
            a.summary,
          ];
        }).toList();
        return (
          csv: formatCsvTable(const [
            'Audit ID',
            'Timestamp',
            'Action',
            'Entity Type',
            'Entity ID',
            'Role',
            'Actor',
            'Summary',
          ], rows),
          filename: filename,
        );
    }
  }
}
