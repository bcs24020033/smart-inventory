"""Pytest fixtures providing an isolated Smart Inventory SQLite DB with full schema parity."""

from __future__ import annotations

import sqlite3
from pathlib import Path
from typing import Any

import pytest

from streamlit_admin.auth.rbac import GUEST_USER_ID, LoginRateLimiter
from streamlit_admin.config.settings import AppSettings
from streamlit_admin.services.admin_service import AdminService
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.catalog_service import CatalogService
from streamlit_admin.services.container import ServiceContainer
from streamlit_admin.services.inventory_service import InventoryService
from streamlit_admin.services.report_service import ReportService
from streamlit_admin.services.supabase_client import DatabaseClient
from streamlit_admin.utils.crypto import hash_password, utc_now_iso

TEST_SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE users (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL,
  display_name TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE UNIQUE INDEX idx_users_email_lower ON users (LOWER(email));

CREATE TABLE refresh_tokens (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT NOT NULL UNIQUE,
  expires_at TEXT NOT NULL,
  revoked_at TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE workspaces (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL CHECK (status IN ('ACTIVE', 'ARCHIVED', 'DELETED')),
  version INTEGER NOT NULL DEFAULT 1,
  created_by_user_id TEXT NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE custom_roles (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  permissions_json TEXT NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE (workspace_id, name)
);

CREATE TABLE workspace_memberships (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('OWNER', 'ADMIN', 'MANAGER', 'STAFF')),
  custom_role_id TEXT REFERENCES custom_roles(id),
  status TEXT NOT NULL CHECK (status IN ('ACTIVE', 'REVOKED')),
  invited_by_user_id TEXT REFERENCES users(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE units_of_measure (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  dimension TEXT NOT NULL,
  unit_category TEXT NOT NULL DEFAULT 'PHYSICAL'
);

CREATE TABLE unit_conversions (
  id TEXT PRIMARY KEY,
  source_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  target_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  ratio_numerator INTEGER NOT NULL,
  ratio_denominator INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE (source_unit_id, target_unit_id)
);

CREATE TABLE warehouses (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  address TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (workspace_id, code)
);

CREATE TABLE storage_locations (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  warehouse_id TEXT NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  zone TEXT NOT NULL DEFAULT 'GENERAL',
  latitude REAL,
  longitude REAL,
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (workspace_id, code)
);

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (workspace_id, name)
);

CREATE TABLE products (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL REFERENCES categories(id),
  sku TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  barcode TEXT,
  base_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  allow_fractional INTEGER NOT NULL DEFAULT 0,
  max_decimal_places INTEGER NOT NULL DEFAULT 0,
  batch_tracking_enabled INTEGER NOT NULL DEFAULT 0,
  low_stock_threshold_scaled INTEGER NOT NULL DEFAULT 10000000,
  image_url TEXT,
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (workspace_id, sku)
);

CREATE TABLE product_packaging_configurations (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  packaging_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  conversion_numerator INTEGER NOT NULL,
  conversion_denominator INTEGER NOT NULL,
  version INTEGER NOT NULL DEFAULT 1,
  is_active INTEGER NOT NULL DEFAULT 1,
  effective_from TEXT NOT NULL,
  effective_to TEXT
);

CREATE TABLE physical_batches (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  batch_number TEXT NOT NULL,
  manufactured_date TEXT,
  expiry_date TEXT,
  is_quarantined INTEGER NOT NULL DEFAULT 0,
  quarantine_reason TEXT,
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (workspace_id, product_id, batch_number)
);

CREATE TABLE inventory_balances (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  location_id TEXT NOT NULL REFERENCES storage_locations(id),
  product_id TEXT NOT NULL REFERENCES products(id),
  physical_batch_id TEXT REFERENCES physical_batches(id),
  on_hand_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (on_hand_quantity_scaled >= 0),
  reserved_quantity_scaled INTEGER NOT NULL DEFAULT 0 CHECK (reserved_quantity_scaled >= 0),
  version INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL,
  CHECK (reserved_quantity_scaled <= on_hand_quantity_scaled)
);

CREATE TABLE inventory_reservations (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  balance_id TEXT NOT NULL REFERENCES inventory_balances(id),
  product_id TEXT NOT NULL REFERENCES products(id),
  location_id TEXT NOT NULL REFERENCES storage_locations(id),
  physical_batch_id TEXT REFERENCES physical_batches(id),
  quantity_scaled INTEGER NOT NULL CHECK (quantity_scaled > 0),
  status TEXT NOT NULL,
  created_by_user_id TEXT NOT NULL REFERENCES users(id),
  reason TEXT NOT NULL DEFAULT '',
  expires_at TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE stock_transactions (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  transaction_type TEXT NOT NULL,
  status TEXT NOT NULL,
  location_id TEXT NOT NULL REFERENCES storage_locations(id),
  product_id TEXT NOT NULL REFERENCES products(id),
  physical_batch_id TEXT REFERENCES physical_batches(id),
  quantity_delta_scaled INTEGER NOT NULL,
  original_quantity_scaled INTEGER NOT NULL CHECK (original_quantity_scaled > 0),
  unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  packaging_config_id TEXT REFERENCES product_packaging_configurations(id),
  reason_code TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  reference_id TEXT,
  created_by_user_id TEXT NOT NULL REFERENCES users(id),
  approved_by_user_id TEXT REFERENCES users(id),
  created_at TEXT NOT NULL,
  posted_at TEXT
);

CREATE TRIGGER trg_stock_tx_no_update_posted
BEFORE UPDATE ON stock_transactions
WHEN OLD.status = 'POSTED'
BEGIN
  SELECT RAISE(ABORT, 'POSTED stock_transactions are immutable (D07).');
END;

CREATE TRIGGER trg_stock_tx_no_delete
BEFORE DELETE ON stock_transactions
BEGIN
  SELECT RAISE(ABORT, 'stock_transactions cannot be deleted (D07).');
END;

CREATE TABLE transaction_unit_snapshots (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  transaction_id TEXT NOT NULL UNIQUE REFERENCES stock_transactions(id),
  entered_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  base_unit_id TEXT NOT NULL REFERENCES units_of_measure(id),
  packaging_config_id TEXT REFERENCES product_packaging_configurations(id),
  conversion_numerator INTEGER NOT NULL,
  conversion_denominator INTEGER NOT NULL,
  entered_quantity_scaled INTEGER NOT NULL,
  canonical_quantity_scaled INTEGER NOT NULL,
  created_at TEXT NOT NULL
);

CREATE TABLE transaction_reversals (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  original_transaction_id TEXT NOT NULL REFERENCES stock_transactions(id),
  reversal_transaction_id TEXT NOT NULL REFERENCES stock_transactions(id),
  reversed_quantity_scaled INTEGER NOT NULL,
  reason TEXT NOT NULL,
  created_by_user_id TEXT NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL
);

CREATE TABLE stock_transfers (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  product_id TEXT NOT NULL REFERENCES products(id),
  physical_batch_id TEXT REFERENCES physical_batches(id),
  source_location_id TEXT NOT NULL REFERENCES storage_locations(id),
  destination_location_id TEXT NOT NULL REFERENCES storage_locations(id),
  requested_quantity_scaled INTEGER NOT NULL,
  shipped_quantity_scaled INTEGER NOT NULL DEFAULT 0,
  received_quantity_scaled INTEGER NOT NULL DEFAULT 0,
  variance_quantity_scaled INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  variance_reason TEXT,
  created_by_user_id TEXT NOT NULL REFERENCES users(id),
  approved_by_user_id TEXT REFERENCES users(id),
  version INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE audit_logs (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id),
  actor_user_id TEXT NOT NULL REFERENCES users(id),
  actor_role TEXT NOT NULL,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  summary TEXT NOT NULL,
  metadata_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL
);

CREATE TRIGGER trg_audit_no_update
BEFORE UPDATE ON audit_logs
BEGIN
  SELECT RAISE(ABORT, 'audit_logs are append-only.');
END;

CREATE TRIGGER trg_audit_no_delete
BEFORE DELETE ON audit_logs
BEGIN
  SELECT RAISE(ABORT, 'audit_logs cannot be deleted.');
END;

CREATE TABLE notifications (
  id TEXT PRIMARY KEY,
  workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  severity TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  entity_type TEXT,
  entity_id TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE notification_reads (
  notification_id TEXT NOT NULL REFERENCES notifications(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  read_at TEXT NOT NULL,
  PRIMARY KEY (notification_id, user_id)
);
"""


def seed_sqlite_db(db_path: Path) -> dict[str, Any]:
    now = utc_now_iso()
    conn = sqlite3.connect(str(db_path))
    conn.executescript(TEST_SCHEMA_SQL)

    pw_hash = hash_password("TestPass!2026")
    users = [
        ("usr_owner", "owner@test.local", "Owner Alice", pw_hash, 1),
        ("usr_admin", "admin@test.local", "Admin Bob", pw_hash, 1),
        ("usr_manager", "manager@test.local", "Manager Carol", pw_hash, 1),
        ("usr_staff", "staff@test.local", "Staff Dan", pw_hash, 1),
        (GUEST_USER_ID, "guest@test.local", "Guest Demo", pw_hash, 1),
        ("usr_disabled", "disabled@test.local", "Disabled Eve", pw_hash, 0),
    ]
    for u in users:
        conn.execute(
            "INSERT INTO users (id, email, display_name, password_hash, is_active, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)",
            (*u, now, now),
        )

    conn.execute(
        "INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at) VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)",
        ("ws_alpha", "Alpha Depot", "Primary warehouse workspace", "usr_owner", now, now),
    )
    conn.execute(
        "INSERT INTO workspaces (id, name, description, status, version, created_by_user_id, created_at, updated_at) VALUES (?, ?, ?, 'ACTIVE', 1, ?, ?, ?)",
        ("ws_beta", "Beta Clinic", "Secondary isolated workspace", "usr_owner", now, now),
    )

    memberships = [
        ("mem_1", "ws_alpha", "usr_owner", "OWNER", "ACTIVE"),
        ("mem_2", "ws_alpha", "usr_admin", "ADMIN", "ACTIVE"),
        ("mem_3", "ws_alpha", "usr_manager", "MANAGER", "ACTIVE"),
        ("mem_4", "ws_alpha", "usr_staff", "STAFF", "ACTIVE"),
        ("mem_5", "ws_beta", "usr_owner", "OWNER", "ACTIVE"),
    ]
    for m in memberships:
        conn.execute(
            "INSERT INTO workspace_memberships (id, workspace_id, user_id, role, custom_role_id, status, invited_by_user_id, created_at, updated_at) VALUES (?, ?, ?, ?, NULL, ?, 'usr_owner', ?, ?)",
            (*m, now, now),
        )

    uoms = [
        ("uom_ea", "EA", "Each", "COUNT", "PHYSICAL"),
        ("uom_kg", "KG", "Kilogram", "MASS", "PHYSICAL"),
        ("uom_g", "G", "Gram", "MASS", "PHYSICAL"),
        ("uom_box", "BOX", "Box", "PACKAGING", "PACKAGING"),
    ]
    for u in uoms:
        conn.execute(
            "INSERT INTO units_of_measure (id, code, name, dimension, unit_category) VALUES (?, ?, ?, ?, ?)",
            u,
        )
    conn.execute(
        "INSERT INTO unit_conversions (id, source_unit_id, target_unit_id, ratio_numerator, ratio_denominator, created_at) VALUES ('conv_kg_g', 'uom_kg', 'uom_g', 1000, 1, ?)",
        (now,),
    )

    conn.execute(
        "INSERT INTO warehouses (id, workspace_id, code, name, address, status, version, created_at, updated_at) VALUES ('wh_1', 'ws_alpha', 'WH-01', 'Central Hub', 'Kuala Lumpur', 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at) VALUES ('loc_a', 'ws_alpha', 'wh_1', 'A-01', 'Cold Room A', 'COLD', 3.139, 101.6869, 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO storage_locations (id, workspace_id, warehouse_id, code, name, zone, latitude, longitude, status, version, created_at, updated_at) VALUES ('loc_b', 'ws_alpha', 'wh_1', 'B-01', 'Ambient Rack B', 'AMBIENT', 3.14, 101.69, 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO categories (id, workspace_id, name, description, status, version, created_at, updated_at) VALUES ('cat_dairy', 'ws_alpha', 'Dairy', 'Refrigerated dairy', 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO products (id, workspace_id, category_id, sku, name, description, barcode, base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled, low_stock_threshold_scaled, status, version, created_at, updated_at) VALUES ('prd_milk', 'ws_alpha', 'cat_dairy', 'MILK-01', 'Fresh Milk 1L', 'Whole milk', '1234567890', 'uom_ea', 0, 0, 1, 5000000, 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO products (id, workspace_id, category_id, sku, name, description, barcode, base_unit_id, allow_fractional, max_decimal_places, batch_tracking_enabled, low_stock_threshold_scaled, status, version, created_at, updated_at) VALUES ('prd_flour', 'ws_alpha', 'cat_dairy', 'FLOUR-01', 'Baker Flour', 'Bulk flour', '9876543210', 'uom_g', 1, 2, 0, 2000000, 'ACTIVE', 1, ?, ?)",
        (now, now),
    )
    conn.execute(
        "INSERT INTO physical_batches (id, workspace_id, product_id, batch_number, manufactured_date, expiry_date, is_quarantined, quarantine_reason, version, created_at, updated_at) VALUES ('bat_1', 'ws_alpha', 'prd_milk', 'LOT-2026-01', '2026-01-01', '2027-01-01', 0, NULL, 1, ?, ?)",
        (now, now),
    )
    conn.commit()
    conn.close()
    return {
        "db_path": db_path,
        "ws_alpha": "ws_alpha",
        "ws_beta": "ws_beta",
        "owner": "usr_owner",
        "admin": "usr_admin",
        "manager": "usr_manager",
        "staff": "usr_staff",
        "guest": GUEST_USER_ID,
        "disabled": "usr_disabled",
    }


@pytest.fixture()
def env(tmp_path: Path) -> tuple[ServiceContainer, dict[str, Any]]:
    db_path = tmp_path / "test_smart_inventory.sqlite"
    ids = seed_sqlite_db(db_path)
    settings = AppSettings(database_url="", sqlite_path=str(db_path), app_env="test")
    db = DatabaseClient(settings)
    auth = AuthService(db, rate_limiter=LoginRateLimiter(max_attempts=5, window_seconds=60))
    container = ServiceContainer(
        settings=settings,
        db=db,
        auth=auth,
        catalog=CatalogService(db, auth),
        inventory=InventoryService(db, auth),
        admin=AdminService(db, auth),
        reports=ReportService(db, auth),
    )
    return container, ids
