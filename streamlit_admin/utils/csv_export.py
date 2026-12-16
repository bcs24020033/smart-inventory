"""Formula-injection-safe CSV export utility matching `backend/src/routes/reportRoutes.js`."""

from __future__ import annotations

import csv
import io
from typing import Iterable, Mapping, Sequence


_FORMULA_PREFIXES = ("=", "+", "-", "@", "\t", "\r")


def sanitize_csv_cell(value: object) -> str:
    """Neutralize spreadsheet formula injection payloads (`=`, `+`, `-`, `@`, tab, CR)."""
    if value is None:
        return ""
    text = str(value)
    if text and text[0] in _FORMULA_PREFIXES:
        return f"'{text}"
    return text


def rows_to_safe_csv(
    rows: Iterable[Mapping[str, object]],
    columns: Sequence[str] | None = None,
) -> str:
    """Serialize row mappings into a formula-safe UTF-8 CSV string."""
    row_list = list(rows)
    if columns is None:
        if not row_list:
            return ""
        columns = list(row_list[0].keys())

    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\n")
    writer.writerow([sanitize_csv_cell(col) for col in columns])
    for row in row_list:
        writer.writerow([sanitize_csv_cell(row.get(col, "")) for col in columns])
    return buffer.getvalue()
