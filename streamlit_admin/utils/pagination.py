"""Search, filtering, and pagination helpers for Streamlit admin tables."""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Sequence, TypeVar

T = TypeVar("T")


@dataclass(frozen=True)
class PageSlice:
    items: list
    total: int
    page: int
    page_size: int
    total_pages: int
    start_index: int
    end_index: int


def paginate_sequence(items: Sequence[T], page: int = 1, page_size: int = 20) -> PageSlice:
    total = len(items)
    safe_size = max(1, min(200, int(page_size)))
    total_pages = max(1, math.ceil(total / safe_size))
    safe_page = max(1, min(total_pages, int(page)))
    start = (safe_page - 1) * safe_size
    end = min(total, start + safe_size)
    return PageSlice(
        items=list(items[start:end]),
        total=total,
        page=safe_page,
        page_size=safe_size,
        total_pages=total_pages,
        start_index=start + 1 if total > 0 else 0,
        end_index=end,
    )
