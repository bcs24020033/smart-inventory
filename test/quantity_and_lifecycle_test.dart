import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/domain/lifecycle_models.dart';
import 'package:smart_inventory/core/domain/quantity_math.dart';

void main() {
  group('QuantityMath & RationalRatio (D12-D16, D21)', () {
    test('scaleFactor is 1,000,000 and whole/decimal parsing is exact', () {
      expect(QuantityMath.scaleFactor, equals(1000000));
      expect(QuantityMath.fromWholeUnits(5), equals(5000000));
      expect(QuantityMath.parseExactDecimal('12.345678'), equals(12345678));
      expect(QuantityMath.parseExactDecimal('-0.5'), equals(-500000));
      expect(QuantityMath.parseExactDecimal('3.25000000'), equals(3250000));
    });

    test('parseExactDecimal rejects >6 non-zero fractional digits without rounding', () {
      expect(
        () => QuantityMath.parseExactDecimal('1.0000001'),
        throwsA(isA<InexactUnitConversionException>()),
      );
    });

    test('RationalRatio normalizes by GCD and rejects non-positive terms', () {
      final ratio = RationalRatio(numerator: 1000, denominator: 250);
      expect(ratio.numerator, equals(4));
      expect(ratio.denominator, equals(1));
      expect(() => RationalRatio(numerator: 0, denominator: 1), throwsArgumentError);
      expect(() => RationalRatio(numerator: 1, denominator: -2), throwsArgumentError);
    });

    test('convertExact allows exact same-dimension conversions (D12, D14, D16)', () {
      final grams = QuantityMath.convertExact(
        scaledQuantity: QuantityMath.parseExactDecimal('1.5'),
        sourceDimension: UnitDimension.mass,
        targetDimension: UnitDimension.mass,
        ratio: RationalRatio(numerator: 1000, denominator: 1),
      );
      expect(grams, equals(1500000000));
    });

    test('convertExact prohibits cross-dimension conversion (D12)', () {
      expect(
        () => QuantityMath.convertExact(
          scaledQuantity: 1000000,
          sourceDimension: UnitDimension.mass,
          targetDimension: UnitDimension.volume,
          ratio: RationalRatio.identity,
        ),
        throwsA(isA<CrossDimensionConversionException>()),
      );
    });

    test('convertExact rejects non-exact division without silent rounding (D16)', () {
      expect(
        () => QuantityMath.convertExact(
          scaledQuantity: 1000000,
          sourceDimension: UnitDimension.count,
          targetDimension: UnitDimension.count,
          ratio: RationalRatio(numerator: 1, denominator: 3),
        ),
        throwsA(isA<InexactUnitConversionException>()),
      );
    });

    test('checked arithmetic and scaling detect signed 64-bit overflow (D15)', () {
      const maxInt64 = 9223372036854775807;
      expect(
        () => QuantityMath.addChecked(maxInt64, 1),
        throwsA(isA<QuantityOverflowException>()),
      );
      expect(
        () => QuantityMath.fromWholeUnits(9223372036855),
        throwsA(isA<QuantityOverflowException>()),
      );
    });

    test('validateFractionalPolicy enforces whole-only and maxDecimalPlaces (D21)', () {
      QuantityMath.validateFractionalPolicy(
        scaledQuantity: 3000000,
        policy: ProductFractionalPolicy.wholeUnitsOnly,
      );
      expect(
        () => QuantityMath.validateFractionalPolicy(
          scaledQuantity: 3500000,
          policy: ProductFractionalPolicy.wholeUnitsOnly,
        ),
        throwsA(isA<FractionalQuantityException>()),
      );

      const twoDecimals = ProductFractionalPolicy(
        allowFractional: true,
        maxDecimalPlaces: 2,
      );
      QuantityMath.validateFractionalPolicy(
        scaledQuantity: 1250000,
        policy: twoDecimals,
      );
      expect(
        () => QuantityMath.validateFractionalPolicy(
          scaledQuantity: 1255000,
          policy: twoDecimals,
        ),
        throwsA(isA<FractionalQuantityException>()),
      );
    });
  });

  group('Lifecycle Axes, Batch Quarantine, Reservations & Cleanup (D05, D06, D08, D26-D30)', () {
    test('Three Independent Lifecycle Axes enforce Axis 1/2/3 separation (D08)', () {
      expect(WorkspaceOperationalState.active.allowsOperationalWrites, isTrue);
      expect(WorkspaceOperationalState.archived.allowsOperationalWrites, isFalse);
      expect(WorkspaceOperationalState.archived.allowsOperationalReads, isTrue);
      expect(WorkspaceOperationalState.archived.isReadOnly, isTrue);
      expect(WorkspaceOperationalState.deleted.allowsOperationalReads, isFalse);
      expect(AuditRetentionState.retained.isAuditAccessible, isTrue);
    });

    test('PhysicalBatchStatus enforces quarantine non-allocatability (D05)', () {
      expect(PhysicalBatchStatus.active.isAllocatable, isTrue);
      expect(PhysicalBatchStatus.quarantined.isAllocatable, isFalse);
      expect(PhysicalBatchStatus.quarantined.isQuarantined, isTrue);
      expect(PhysicalBatchStatus.depleted.isAllocatable, isFalse);
      expect(PhysicalBatchStatus.disposed.isAllocatable, isFalse);
    });

    test('InventoryReservationConstants enforces 5-minute lease timeout (D06)', () {
      final created = DateTime.utc(2026, 12, 11, 10, 0, 0);
      final expires = InventoryReservationConstants.computeDefaultExpiry(created);
      expect(expires, equals(DateTime.utc(2026, 12, 11, 10, 5, 0)));
      expect(
        InventoryReservationConstants.isExpired(
          expiresAt: expires,
          now: DateTime.utc(2026, 12, 11, 10, 4, 59),
        ),
        isFalse,
      );
      expect(
        InventoryReservationConstants.isExpired(
          expiresAt: expires,
          now: DateTime.utc(2026, 12, 11, 10, 5, 0),
        ),
        isTrue,
      );
    });

    test('SyncHttpClassifier maps HTTP status codes per D27', () {
      expect(SyncHttpClassifier.classify(isNetworkError: true), equals(SyncFailureDisposition.retryWithBackoff));
      expect(SyncHttpClassifier.classify(statusCode: 429), equals(SyncFailureDisposition.retryWithBackoff));
      expect(SyncHttpClassifier.classify(statusCode: 503), equals(SyncFailureDisposition.retryWithBackoff));
      expect(SyncHttpClassifier.classify(statusCode: 400), equals(SyncFailureDisposition.terminalFailure));
      expect(SyncHttpClassifier.classify(statusCode: 403), equals(SyncFailureDisposition.terminalFailure));
      expect(SyncHttpClassifier.classify(statusCode: 422), equals(SyncFailureDisposition.terminalFailure));
      expect(SyncHttpClassifier.classify(statusCode: 423), equals(SyncFailureDisposition.pauseWorkspaceSync));
      expect(SyncHttpClassifier.classify(statusCode: 410), equals(SyncFailureDisposition.stopWorkspaceSync));
      expect(SyncHttpClassifier.classify(statusCode: 409), equals(SyncFailureDisposition.conflictRequiresResolution));
    });

    test('SyncCleanupPolicy enforces embedded ACK & zero-unsynced local purge (D26, D29, D30)', () {
      expect(
        SyncCleanupPolicy.canDeleteSyncQueueItem(
          status: SyncOperationStatus.acknowledged,
          hasEmbeddedServerAck: true,
        ),
        isTrue,
      );
      expect(
        SyncCleanupPolicy.canDeleteSyncQueueItem(
          status: SyncOperationStatus.acknowledged,
          hasEmbeddedServerAck: false,
        ),
        isFalse,
      );
      expect(
        SyncCleanupPolicy.canPurgeLocalWorkspace(
          operationalState: WorkspaceOperationalState.deleted,
          localState: LocalDeviceLifecycleState.stoppedPendingDrain,
          unsynchronizedOperationCount: 1,
          isServerDeletionConfirmed: true,
        ),
        isFalse,
      );
      expect(
        SyncCleanupPolicy.canPurgeLocalWorkspace(
          operationalState: WorkspaceOperationalState.deleted,
          localState: LocalDeviceLifecycleState.eligibleForLocalPurge,
          unsynchronizedOperationCount: 0,
          isServerDeletionConfirmed: true,
        ),
        isTrue,
      );
    });
  });
}