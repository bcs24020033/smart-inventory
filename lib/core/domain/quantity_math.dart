/// Confirmed Unit, Dimension, Exact Rational Conversion & Scaled Quantity Math.
/// Aligned to Smart Inventory Revision 12A.3 Decisions D12, D13, D14, D15, D16, D21.
library;

/// Confirmed physical unit dimensions (D12).
///
/// `PACKAGE` is explicitly excluded as a physical dimension; packaging belongs
/// to product-specific packaging configurations (D13).
/// Cross-dimension conversions (e.g., MASS <-> VOLUME) are prohibited (D12).
enum UnitDimension {
  count,
  mass,
  volume;

  /// Returns true only when [other] is the exact same physical dimension (D12).
  bool canConvertTo(UnitDimension other) => this == other;
}

/// Exact positive rational ratio (D14).
class RationalRatio {
  final int numerator;
  final int denominator;

  const RationalRatio._(this.numerator, this.denominator);

  factory RationalRatio({required int numerator, required int denominator}) {
    if (numerator <= 0 || denominator <= 0) {
      throw ArgumentError(
        'RationalRatio numerator ($numerator) and denominator ($denominator) '
        'must both be strictly positive integers (D14).',
      );
    }
    final divisor = _gcd(numerator, denominator);
    return RationalRatio._(numerator ~/ divisor, denominator ~/ divisor);
  }

  static const RationalRatio identity = RationalRatio._(1, 1);

  static int _gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x == 0 ? 1 : x;
  }

  @override
  bool operator ==(Object other) =>
      other is RationalRatio &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => '$numerator/$denominator';
}

/// Product-level fractional quantity permission and precision policy (D21).
class ProductFractionalPolicy {
  final bool allowFractional;
  final int maxDecimalPlaces;

  const ProductFractionalPolicy({
    required this.allowFractional,
    int maxDecimalPlaces = 6,
  }) : maxDecimalPlaces = allowFractional ? maxDecimalPlaces : 0,
       assert(
         maxDecimalPlaces >= 0 && maxDecimalPlaces <= QuantityMath.scaleDecimals,
         'maxDecimalPlaces must be within 0..6 (D15, D21).',
       );

  static const ProductFractionalPolicy wholeUnitsOnly = ProductFractionalPolicy(
    allowFractional: false,
    maxDecimalPlaces: 0,
  );
}

abstract class QuantityInvariantException implements Exception {
  final String code;
  final String message;

  const QuantityInvariantException(this.code, this.message);

  @override
  String toString() => '$code: $message';
}

class CrossDimensionConversionException extends QuantityInvariantException {
  CrossDimensionConversionException(UnitDimension from, UnitDimension to)
    : super(
        'CROSS_DIMENSION_CONVERSION_PROHIBITED',
        'Cannot convert across physical dimensions (${from.name} -> ${to.name}) (D12).',
      );
}

class InexactUnitConversionException extends QuantityInvariantException {
  const InexactUnitConversionException(String detail)
    : super('NON_EXACT_UNIT_CONVERSION', detail);
}

class QuantityOverflowException extends QuantityInvariantException {
  const QuantityOverflowException(String detail)
    : super('QUANTITY_INT64_OVERFLOW', detail);
}

class FractionalQuantityException extends QuantityInvariantException {
  const FractionalQuantityException(String detail)
    : super('FRACTIONAL_QUANTITY_NOT_ALLOWED', detail);
}

/// Authoritative scaled-integer quantity math engine (D12, D14, D15, D16, D21).
abstract class QuantityMath {
  /// Confirmed canonical integer scale factor: `1,000,000` (6 decimal places, D15).
  static const int scaleFactor = 1000000;
  static const int scaleDecimals = 6;

  static final BigInt _minInt64 = BigInt.parse('-9223372036854775808');
  static final BigInt _maxInt64 = BigInt.parse('9223372036854775807');

  static const List<int> _stepByDecimalPlaces = [
    1000000,
    100000,
    10000,
    1000,
    100,
    10,
    1,
  ];

  static int fromWholeUnits(int wholeUnits) {
    final scaled = BigInt.from(wholeUnits) * BigInt.from(scaleFactor);
    return _checkedInt64(scaled, 'fromWholeUnits($wholeUnits)');
  }

  static int parseExactDecimal(String decimalText) {
    final trimmed = decimalText.trim();
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid exact decimal quantity: "$decimalText"');
    }
    final isNegative = match.group(1) == '-';
    final intPart = BigInt.parse(match.group(2)!);
    final fracRaw = match.group(3) ?? '';

    if (fracRaw.length > scaleDecimals) {
      final extra = fracRaw.substring(scaleDecimals);
      if (RegExp(r'[1-9]').hasMatch(extra)) {
        throw InexactUnitConversionException(
          'Decimal "$decimalText" exceeds canonical 6-decimal scale ($scaleFactor); '
          'silent rounding is prohibited (D15, D16).',
        );
      }
    }

    final fracPadded = (fracRaw.length >= scaleDecimals)
        ? fracRaw.substring(0, scaleDecimals)
        : fracRaw.padRight(scaleDecimals, '0');
    final fracPart = BigInt.parse(fracPadded);

    var combined = intPart * BigInt.from(scaleFactor) + fracPart;
    if (isNegative) {
      combined = -combined;
    }
    return _checkedInt64(combined, 'parseExactDecimal("$decimalText")');
  }

  static int convertExact({
    required int scaledQuantity,
    required UnitDimension sourceDimension,
    required UnitDimension targetDimension,
    required RationalRatio ratio,
  }) {
    if (!sourceDimension.canConvertTo(targetDimension)) {
      throw CrossDimensionConversionException(sourceDimension, targetDimension);
    }

    final product = BigInt.from(scaledQuantity) * BigInt.from(ratio.numerator);
    final denominator = BigInt.from(ratio.denominator);
    final remainder = product.remainder(denominator);

    if (remainder != BigInt.zero) {
      throw InexactUnitConversionException(
        'Converting scaled quantity $scaledQuantity by ratio $ratio leaves '
        'non-zero remainder $remainder; silent rounding is prohibited (D16).',
      );
    }

    final quotient = product ~/ denominator;
    return _checkedInt64(quotient, 'convertExact($scaledQuantity * $ratio)');
  }

  static int addChecked(int a, int b) {
    return _checkedInt64(BigInt.from(a) + BigInt.from(b), 'addChecked($a, $b)');
  }

  static int subtractChecked(int a, int b) {
    return _checkedInt64(
      BigInt.from(a) - BigInt.from(b),
      'subtractChecked($a, $b)',
    );
  }

  static void validateFractionalPolicy({
    required int scaledQuantity,
    required ProductFractionalPolicy policy,
  }) {
    if (!policy.allowFractional) {
      if (scaledQuantity % scaleFactor != 0) {
        throw FractionalQuantityException(
          'Product disallows fractional quantities, but received scaled value '
          '$scaledQuantity (D21).',
        );
      }
      return;
    }

    final step = _stepByDecimalPlaces[policy.maxDecimalPlaces];
    if (scaledQuantity % step != 0) {
      throw FractionalQuantityException(
        'Scaled quantity $scaledQuantity exceeds product precision limit of '
        '${policy.maxDecimalPlaces} decimal place(s) (D21).',
      );
    }
  }

  static int _checkedInt64(BigInt value, String operation) {
    if (value < _minInt64 || value > _maxInt64) {
      throw QuantityOverflowException(
        '$operation produced $value, exceeding signed 64-bit integer range (D15).',
      );
    }
    return value.toInt();
  }
}
