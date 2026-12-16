"""Stateless service container wiring all domain services to a DatabaseClient.

Note: `ServiceContainer` holds NO per-user authentication state. Every service method
takes explicit `user_id` and `workspace_id` from the caller's isolated `st.session_state`
and re-validates active membership + RBAC inside each database transaction.
"""

from __future__ import annotations

from dataclasses import dataclass

from streamlit_admin.config.settings import AppSettings, load_settings
from streamlit_admin.services.admin_service import AdminService
from streamlit_admin.services.auth_service import AuthService
from streamlit_admin.services.catalog_service import CatalogService
from streamlit_admin.services.inventory_service import InventoryService
from streamlit_admin.services.report_service import ReportService
from streamlit_admin.services.supabase_client import DatabaseClient


@dataclass(frozen=True)
class ServiceContainer:
    settings: AppSettings
    db: DatabaseClient
    auth: AuthService
    catalog: CatalogService
    inventory: InventoryService
    admin: AdminService
    reports: ReportService


def build_services(settings: AppSettings | None = None) -> ServiceContainer:
    cfg = settings or load_settings()
    db = DatabaseClient(cfg)
    auth = AuthService(db)
    return ServiceContainer(
        settings=cfg,
        db=db,
        auth=auth,
        catalog=CatalogService(db, auth),
        inventory=InventoryService(db, auth),
        admin=AdminService(db, auth),
        reports=ReportService(db, auth),
    )
