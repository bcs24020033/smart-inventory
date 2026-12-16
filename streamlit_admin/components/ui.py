"""Shared Streamlit UI helpers: KPI cards, badges, banners, pagination, and safe error display."""

from __future__ import annotations

import html
from typing import Any, Callable, Sequence

import pandas as pd
import streamlit as st

from streamlit_admin.utils.pagination import paginate_sequence
from streamlit_admin.utils.quantity_math import DomainError


def render_page_header(title: str, subtitle: str, badge_text: str = "") -> None:
    safe_title = html.escape(title)
    safe_sub = html.escape(subtitle)
    badge_html = (
        f'<span class="si-badge si-badge-info" style="float:right;">{html.escape(badge_text)}</span>'
        if badge_text
        else ""
    )
    st.markdown(
        f"""
        <div class="si-header-banner">
          {badge_html}
          <div style="font-size:1.35rem;font-weight:700;color:#0f172a;">{safe_title}</div>
          <div style="font-size:0.9rem;color:#475569;margin-top:3px;">{safe_sub}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )


def render_kpi_card(label: str, value: str | int | float, subtext: str = "", tone: str = "info") -> None:
    tone_colors = {
        "info": "#0284c7",
        "success": "#059669",
        "warning": "#d97706",
        "danger": "#dc2626",
    }
    accent = tone_colors.get(tone, "#0284c7")
    st.markdown(
        f"""
        <div class="si-glass-card" style="border-left: 4px solid {accent};">
          <div class="si-kpi-label">{html.escape(str(label))}</div>
          <div class="si-kpi-value">{html.escape(str(value))}</div>
          <div class="si-kpi-sub">{html.escape(str(subtext))}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )


def status_badge_html(status: str) -> str:
    s = (status or "").upper()
    if s in ("ACTIVE", "POSTED", "COMPLETED", "HEALTHY", "OWNER"):
        cls = "si-badge-success"
    elif s in ("PENDING_APPROVAL", "WARNING_30D", "IN_TRANSIT", "PARTIALLY_SHIPPED", "PARTIALLY_RECEIVED", "ADMIN", "MANAGER"):
        cls = "si-badge-warning"
    elif s in ("EXPIRED", "CRITICAL_7D", "QUARANTINED", "DELETED", "REVOKED", "REJECTED", "VARIANCE_PENDING_APPROVAL"):
        cls = "si-badge-danger"
    else:
        cls = "si-badge-info"
    return f'<span class="si-badge {cls}">{html.escape(s)}</span>'


def handle_action_error(exc: Exception) -> None:
    """Display safe, user-friendly error messages without leaking stack traces or DB secrets."""
    if isinstance(exc, DomainError):
        if exc.status_code == 403:
            st.error(f"Access Denied ({exc.code}): {exc.message}")
        elif exc.status_code == 409:
            st.warning(f"Conflict ({exc.code}): {exc.message}")
        elif exc.status_code == 429:
            st.warning(f"Rate Limited: {exc.message}")
        else:
            st.error(f"{exc.code}: {exc.message}")
    else:
        st.error(
            "An unexpected error occurred while communicating with the database. "
            "Please retry or check system diagnostics."
        )


def render_paginated_dataframe(
    rows: Sequence[dict[str, Any]],
    *,
    key_prefix: str,
    columns: Sequence[str] | None = None,
    empty_message: str = "No records match the current filters.",
    default_page_size: int = 15,
) -> None:
    if not rows:
        st.info(empty_message)
        return

    c1, c2, c3 = st.columns([2, 1, 1])
    with c2:
        page_size = st.selectbox(
            "Rows / page",
            options=[10, 15, 25, 50, 100],
            index=[10, 15, 25, 50, 100].index(default_page_size)
            if default_page_size in (10, 15, 25, 50, 100)
            else 1,
            key=f"{key_prefix}_page_size",
        )
    prelim = paginate_sequence(rows, page=1, page_size=page_size)
    with c3:
        page = st.number_input(
            f"Page (1–{prelim.total_pages})",
            min_value=1,
            max_value=prelim.total_pages,
            value=1,
            step=1,
            key=f"{key_prefix}_page_num",
        )
    sliced = paginate_sequence(rows, page=int(page), page_size=int(page_size))
    with c1:
        st.caption(
            f"Showing **{sliced.start_index}–{sliced.end_index}** of **{sliced.total}** record(s)"
        )

    df = pd.DataFrame(sliced.items)
    if columns:
        present = [c for c in columns if c in df.columns]
        df = df[present]
    st.dataframe(df, width="stretch", hide_index=True)


def run_safe_action(action_fn: Callable[[], Any], success_message: str) -> bool:
    """Execute a write action with uniform DomainError handling and toast feedback."""
    try:
        action_fn()
        st.success(success_message)
        return True
    except Exception as exc:
        handle_action_error(exc)
        return False
