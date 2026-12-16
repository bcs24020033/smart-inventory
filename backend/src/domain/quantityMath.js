import { CONFIRMED_POLICY } from '../config/policy.js';

export const SCALE = CONFIRMED_POLICY.QUANTITY_SCALE;

export class DomainError extends Error {
  constructor(statusCode, code, message, extra = {}) {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
    this.extra = extra;
  }
}

export function convertExact({
  scaledQuantity,
  sourceDimension,
  targetDimension,
  ratioNumerator,
  ratioDenominator,
}) {
  if (sourceDimension !== targetDimension) {
    throw new DomainError(
      422,
      'INCOMPATIBLE_UNIT_DIMENSION',
      `Cannot convert across physical dimensions (${sourceDimension} -> ${targetDimension}) (D12).`,
    );
  }
  if (
    !Number.isSafeInteger(scaledQuantity) ||
    !Number.isSafeInteger(ratioNumerator) ||
    !Number.isSafeInteger(ratioDenominator) ||
    ratioNumerator <= 0 ||
    ratioDenominator <= 0
  ) {
    throw new DomainError(
      422,
      'INVALID_QUANTITY_OR_RATIO',
      'Quantity and rational ratio must be valid positive integers (D13-D15).',
    );
  }
  const q = BigInt(scaledQuantity);
  const num = BigInt(ratioNumerator);
  const den = BigInt(ratioDenominator);
  const product = q * num;
  if (product % den !== 0n) {
    throw new DomainError(
      422,
      'INEXACT_CONVERSION',
      `Conversion ${scaledQuantity} * (${ratioNumerator}/${ratioDenominator}) is not exact at 1,000,000 scale (D16).`,
    );
  }
  const result = product / den;
  if (result > BigInt(Number.MAX_SAFE_INTEGER) || result < BigInt(Number.MIN_SAFE_INTEGER)) {
    throw new DomainError(422, 'QUANTITY_OVERFLOW', 'Scaled quantity overflow (D15).');
  }
  return Number(result);
}

export function validateFractionalPolicy({
  scaledQuantity,
  allowFractional,
  maxDecimalPlaces,
}) {
  const abs = Math.abs(scaledQuantity);
  const decimals = allowFractional ? Math.min(Math.max(Number(maxDecimalPlaces) || 0, 0), 6) : 0;
  const step = 10 ** (6 - decimals);
  if (abs % step !== 0) {
    throw new DomainError(
      422,
      'FRACTIONAL_POLICY_VIOLATION',
      allowFractional
        ? `Quantity exceeds maximum ${decimals} decimal place(s) allowed for this product (D21).`
        : 'Fractional quantities are not permitted for this product (D21).',
    );
  }
}

export function validateReversal({
  originalQuantityScaled,
  alreadyReversedScaled,
  requestedReversalScaled,
}) {
  if (!Number.isSafeInteger(requestedReversalScaled) || requestedReversalScaled <= 0) {
    throw new DomainError(422, 'INVALID_REVERSAL_QUANTITY', 'Reversal quantity must be positive (D07).');
  }
  if (alreadyReversedScaled + requestedReversalScaled > originalQuantityScaled) {
    throw new DomainError(
      409,
      'EXCEEDS_REVERSIBLE_QUANTITY',
      `Cumulative reversal (${alreadyReversedScaled + requestedReversalScaled}) exceeds original quantity (${originalQuantityScaled}) (D07).`,
    );
  }
}
