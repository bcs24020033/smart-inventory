"""Exact fixed-point integer quantity arithmetic (SCALE = 1,000,000).

Direct Python port of `backend/src/domain/quantityMath.js` (D13, D14, D15, D21).
"""

from __future__ import annotations

from dataclasses import dataclass
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
from typing import Any


SCALE = 1_000_000


class DomainError(Exception):
    """Structured business rule or authorization error carrying an HTTP-like status & code."""

    def __init__(
        self,
        status_code: int,
        code: str,
        message: str,
        details: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.details = details or {}


def parse_decimal_to_scaled(
    value: int | float | str | Decimal,
    *,
    allow_zero: bool = False,
    allow_negative: bool = False,
    field_name: str = "quantity",
) -> int:
    """Convert a decimal input into an exact 1e6-scaled integer."""
    try:
        dec = Decimal(str(value).strip())
    except (InvalidOperation, ValueError, AttributeError) as exc:
        raise DomainError(
            400, "INVALID_QUANTITY", f"{field_name} must be a valid decimal number."
        ) from exc

    if not dec.is_finite():
        raise DomainError(400, "INVALID_QUANTITY", f"{field_name} must be finite.")

    scaled_dec = (dec * Decimal(SCALE)).quantize(Decimal("1"), rounding=ROUND_HALF_UP)
    if (dec * Decimal(SCALE)) != scaled_dec:
        raise DomainError(
            400,
            "PRECISION_EXCEEDED",
            f"{field_name} supports at most 6 decimal places.",
        )

    scaled = int(scaled_dec)
    if not allow_negative and scaled < 0:
        raise DomainError(400, "INVALID_QUANTITY", f"{field_name} cannot be negative.")
    if not allow_zero and scaled == 0:
        raise DomainError(400, "INVALID_QUANTITY", f"{field_name} must be non-zero.")
    return scaled


def format_scaled(scaled_value: int | None, decimals: int = 3) -> str:
    """Format a 1e6-scaled integer into a clean human-readable decimal string."""
    if scaled_value is None:
        return "0"
    dec = Decimal(int(scaled_value)) / Decimal(SCALE)
    if dec == dec.to_integral_value():
        return str(int(dec))
    formatted = f"{dec:.{max(0, min(6, decimals))}f}".rstrip("0").rstrip(".")
    return formatted or "0"


def scaled_to_float(scaled_value: int | None) -> float:
    return float(Decimal(int(scaled_value or 0)) / Decimal(SCALE))


def convert_exact(
    entered_quantity_scaled: int,
    numerator: int,
    denominator: int,
) -> int:
    """Perform exact rational unit conversion with integer rounding (D13/D14)."""
    if entered_quantity_scaled <= 0:
        raise DomainError(400, "INVALID_QUANTITY", "Entered quantity must be positive.")
    if numerator <= 0 or denominator <= 0:
        raise DomainError(400, "INVALID_CONVERSION", "Conversion ratio must be positive.")
    product = int(entered_quantity_scaled) * int(numerator)
    # Round half up using exact integer math
    canonical = (product + (denominator // 2)) // denominator
    if canonical <= 0:
        raise DomainError(
            400,
            "QUANTITY_UNDERFLOW",
            "Converted canonical quantity is too small (rounds to zero).",
        )
    return int(canonical)


def validate_fractional_policy(
    canonical_quantity_scaled: int,
    allow_fractional: bool | int,
    max_decimal_places: int,
) -> None:
    """Enforce per-product fractional & decimal precision policy (D15)."""
    abs_qty = abs(int(canonical_quantity_scaled))
    if not bool(allow_fractional):
        if abs_qty % SCALE != 0:
            raise DomainError(
                422,
                "FRACTIONAL_NOT_ALLOWED",
                "This product does not allow fractional quantities in its base unit.",
            )
        return

    places = max(0, min(6, int(max_decimal_places or 0)))
    step = 10 ** (6 - places)
    if abs_qty % step != 0:
        raise DomainError(
            422,
            "DECIMAL_PRECISION_EXCEEDED",
            f"Quantity exceeds the product's allowed precision of {places} decimal place(s).",
        )


def validate_reversal(
    original_quantity_scaled: int,
    already_reversed_scaled: int,
    requested_reversal_scaled: int,
) -> None:
    """Ensure cumulative reversals never exceed the original posted quantity (D07)."""
    if requested_reversal_scaled <= 0:
        raise DomainError(400, "INVALID_REVERSAL_QTY", "Reversal quantity must be positive.")
    remaining = abs(int(original_quantity_scaled)) - int(already_reversed_scaled)
    if requested_reversal_scaled > remaining:
        raise DomainError(
            409,
            "REVERSAL_EXCEEDS_ORIGINAL",
            f"Requested reversal ({format_scaled(requested_reversal_scaled)}) exceeds remaining reversible quantity ({format_scaled(remaining)}).",
        )
