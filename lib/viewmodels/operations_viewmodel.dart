/// Inventory Operations ViewModel: Stock Movements, RBAC-02 Disposal Approvals,
/// Partial/Full Reversals (D07), and Multi-Event Stock Transfers (D09/D19/D20).
/// Remediates AUD-CRIT-02 (async repo) and AUD-MED-01 (explicit sourceDimension).
library;

import 'package:flutter/foundation.dart';

import '../core/domain/quantity_math.dart';
import '../core/domain/rbac_policy.dart';
import '../data/repositories/inventory_repository_contract.dart';
import '../models/domain_entities.dart';
import 'error_formatter.dart';

class OperationsViewModel extends ChangeNotifier {
  final IInventoryRepository _repository;
  String? _workspaceId;

  List<StockTransactionRecord> _transactions = const [];
  List<ReversalRecord> _reversals = const [];
  List<StockTransferRecord> _transfers = const [];
  Map<String, int> _reversedTotals = const {};

  OperationsViewModel({required IInventoryRepository repository})
    : _repository = repository;

  String? get workspaceId => _workspaceId;

  Future<void> bindWorkspace(String? workspaceId) async {
    if (_workspaceId == workspaceId) return;
    _workspaceId = workspaceId;
    await refresh();
  }

  Future<void> refresh() async {
    final wsId = _workspaceId;
    if (wsId == null) {
      _transactions = const [];
      _reversals = const [];
      _transfers = const [];
      _reversedTotals = const {};
    } else {
      _transactions = await _repository.getTransactions(wsId);
      _reversals = await _repository.getReversals(wsId);
      _transfers = await _repository.getTransfers(wsId);
      final totals = <String, int>{};
      for (final r in _reversals) {
        totals[r.originalTransactionId] = QuantityMath.addChecked(
          totals[r.originalTransactionId] ?? 0,
          r.reversedQuantityScaled,
        );
      }
      _reversedTotals = totals;
    }
    notifyListeners();
  }

  List<StockTransactionRecord> get transactions => _transactions;

  List<StockTransactionRecord> get pendingDisposals => _transactions
      .where(
        (t) =>
            t.type == StockTransactionType.disposalRequest &&
            t.status == StockTransactionStatus.pendingApproval,
      )
      .toList(growable: false);

  List<ReversalRecord> get reversals => _reversals;

  List<StockTransferRecord> get transfers => _transfers;

  List<StockTransferRecord> get activeTransfers => _transfers
      .where(
        (t) =>
            t.status == TransferLifecycleStatus.approved ||
            t.status == TransferLifecycleStatus.inTransit ||
            t.status == TransferLifecycleStatus.partiallyReceived,
      )
      .toList(growable: false);

  int alreadyReversedScaled(String originalTxId) =>
      _reversedTotals[originalTxId] ?? 0;

  /// Live exact preview of entered decimal quantity converted to canonical base units.
  /// Uses [MovementUnitChoice.sourceDimension] when provided (AUD-MED-01).
  int? previewCanonicalScaled({
    required String decimalInput,
    required ProductItem product,
    required MovementUnitChoice unitChoice,
  }) {
    try {
      final entered = QuantityMath.parseExactDecimal(decimalInput);
      final converted = QuantityMath.convertExact(
        scaledQuantity: entered.abs(),
        sourceDimension:
            unitChoice.sourceDimension ?? product.unitConfig.dimension,
        targetDimension: product.unitConfig.dimension,
        ratio: unitChoice.ratio,
      );
      QuantityMath.validateFractionalPolicy(
        scaledQuantity: converted,
        policy: product.fractionalPolicy,
      );
      return entered < 0 ? -converted : converted;
    } catch (_) {
      return null;
    }
  }

  Future<String?> postMovement({
    required StockTransactionType type,
    required String locationId,
    required String productId,
    String? physicalBatchId,
    required String decimalQuantityText,
    required MovementUnitChoice unitChoice,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
    required String reason,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final enteredScaled = QuantityMath.parseExactDecimal(decimalQuantityText);
      await _repository.postStockMovement(
        workspaceId: wsId,
        type: type,
        locationId: locationId,
        productId: productId,
        physicalBatchId: physicalBatchId,
        enteredQuantityScaled: enteredScaled,
        unitChoice: unitChoice,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
        reason: reason,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> approveDisposal({
    required String transactionId,
    String? approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.approveDisposalRequest(
        workspaceId: wsId,
        transactionId: transactionId,
        approverUserId: approverUserId,
        approverDisplayName: approverDisplayName,
        approverRole: approverRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> rejectDisposal({
    required String transactionId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
    String notes = '',
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.rejectDisposalRequest(
        workspaceId: wsId,
        transactionId: transactionId,
        approverDisplayName: approverDisplayName,
        approverRole: approverRole,
        notes: notes,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> postReversal({
    required String originalTransactionId,
    required String decimalQuantityText,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
    required String reason,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final scaled = QuantityMath.parseExactDecimal(decimalQuantityText);
      await _repository.postReversal(
        workspaceId: wsId,
        originalTransactionId: originalTransactionId,
        requestedReversalScaled: scaled,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
        reason: reason,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> createTransfer({
    required String sourceLocationId,
    required String destinationLocationId,
    required String productId,
    String? physicalBatchId,
    required String decimalQuantityText,
    required String actorDisplayName,
    WorkspaceRole actorRole = WorkspaceRole.manager,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final scaled = QuantityMath.parseExactDecimal(decimalQuantityText);
      await _repository.createTransfer(
        workspaceId: wsId,
        sourceLocationId: sourceLocationId,
        destinationLocationId: destinationLocationId,
        productId: productId,
        physicalBatchId: physicalBatchId,
        requestedQuantityScaled: scaled,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> shipTransfer({
    required String transferId,
    required String decimalQuantityText,
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final scaled = QuantityMath.parseExactDecimal(decimalQuantityText);
      await _repository.shipTransfer(
        workspaceId: wsId,
        transferId: transferId,
        shipQuantityScaled: scaled,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> receiveTransfer({
    required String transferId,
    required String receiveDecimalText,
    String varianceDecimalText = '0',
    String varianceReason = '',
    required String actorUserId,
    required String actorDisplayName,
    required WorkspaceRole actorRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      final receiveScaled = receiveDecimalText.trim().isEmpty
          ? 0
          : QuantityMath.parseExactDecimal(receiveDecimalText);
      final varianceScaled = varianceDecimalText.trim().isEmpty
          ? 0
          : QuantityMath.parseExactDecimal(varianceDecimalText);
      await _repository.receiveTransfer(
        workspaceId: wsId,
        transferId: transferId,
        receiveQuantityScaled: receiveScaled,
        varianceQuantityScaled: varianceScaled,
        varianceReason: varianceReason,
        actorUserId: actorUserId,
        actorDisplayName: actorDisplayName,
        actorRole: actorRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }

  Future<String?> approveTransferVariance({
    required String transferId,
    required String varianceId,
    required String approverUserId,
    required String approverDisplayName,
    required WorkspaceRole approverRole,
  }) async {
    final wsId = _workspaceId;
    if (wsId == null) return 'No active workspace.';
    try {
      await _repository.approveTransferVariance(
        workspaceId: wsId,
        transferId: transferId,
        varianceId: varianceId,
        approverUserId: approverUserId,
        approverDisplayName: approverDisplayName,
        approverRole: approverRole,
      );
      await refresh();
      return null;
    } catch (e) {
      return formatUserError(e);
    }
  }
}
