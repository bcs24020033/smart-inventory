"""Liquid Glass Soft Blue visual theme matching Smart Inventory's design tokens."""

from __future__ import annotations

import streamlit as st

LIQUID_GLASS_CSS = """
<style>
  /* Soft Blue Liquid Glass Canvas */
  .stApp {
    background: linear-gradient(135deg, #f0f9ff 0%, #e0f2fe 48%, #dbeafe 100%);
  }

  section[data-testid="stSidebar"] {
    background: linear-gradient(180deg, rgba(240, 249, 255, 0.92) 0%, rgba(224, 242, 254, 0.92) 100%);
    border-right: 1px solid rgba(2, 132, 199, 0.16);
  }

  /* Glass metric / KPI cards */
  .si-glass-card {
    background: rgba(255, 255, 255, 0.78);
    backdrop-filter: blur(16px);
    -webkit-backdrop-filter: blur(16px);
    border: 1px solid rgba(255, 255, 255, 0.92);
    box-shadow: 0 8px 24px rgba(15, 23, 42, 0.06);
    border-radius: 16px;
    padding: 16px 18px;
    margin-bottom: 12px;
  }

  .si-kpi-label {
    font-size: 0.78rem;
    font-weight: 600;
    letter-spacing: 0.04em;
    text-transform: uppercase;
    color: #475569;
    margin-bottom: 4px;
  }

  .si-kpi-value {
    font-size: 1.65rem;
    font-weight: 700;
    color: #0f172a;
    line-height: 1.2;
  }

  .si-kpi-sub {
    font-size: 0.8rem;
    color: #64748b;
    margin-top: 4px;
  }

  .si-header-banner {
    background: rgba(255, 255, 255, 0.82);
    backdrop-filter: blur(18px);
    border: 1px solid rgba(2, 132, 199, 0.18);
    border-radius: 18px;
    padding: 18px 22px;
    margin-bottom: 18px;
    box-shadow: 0 10px 26px rgba(2, 132, 199, 0.08);
  }

  .si-badge {
    display: inline-block;
    padding: 3px 10px;
    border-radius: 999px;
    font-size: 0.74rem;
    font-weight: 600;
    letter-spacing: 0.03em;
  }
  .si-badge-info { background: rgba(2, 132, 199, 0.14); color: #0369a1; }
  .si-badge-success { background: rgba(16, 185, 129, 0.15); color: #047857; }
  .si-badge-warning { background: rgba(245, 158, 11, 0.18); color: #b45309; }
  .si-badge-danger { background: rgba(239, 68, 68, 0.16); color: #b91c1c; }

  .si-login-hero {
    background: rgba(255, 255, 255, 0.84);
    backdrop-filter: blur(20px);
    border: 1px solid rgba(255, 255, 255, 0.95);
    border-radius: 22px;
    padding: 28px 30px;
    box-shadow: 0 16px 40px rgba(15, 23, 42, 0.10);
  }
</style>
"""


def inject_theme() -> None:
    st.markdown(LIQUID_GLASS_CSS, unsafe_allow_html=True)
