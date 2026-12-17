# Smart Inventory — Screenshot & Visual Evidence Checklist

**Audit Date:** `2026-12-17`  
**Capture Environment (Streamlit):** Local `streamlit_admin/app.py` (`Streamlit 1.52.2`) against an isolated temporary SQLite demo database (`STREAMLIT_SQLITE_PATH`, synthetic test data only; zero production credentials or production Supabase data accessed).  
**Capture Environment (Flutter Mobile):** No Android Emulator or physical Android device was attached (`adb devices` returned 0 devices) during this documentation pass. Zero artificial mockups were generated.

---

## 1. Complete Screenshot Evidence Checklist

| # | Screenshot Name | Required Screen / Feature | Existing File Location | Status | Missing Evidence Instructions |
|---|---|---|---|---|---|
| 1 | `mobile_01_login.png` | Mobile Login (User Login `:4000` vs Admin Login `:4001` portal selector) | *(Not present)* | **MISSING** | Boot Android Emulator or device (`flutter run` or install `app-debug.apk`), capture `LoginView` showing User/Admin portal toggle and Sign In / Register / Guest controls. |
| 2 | `mobile_02_dashboard.png` | Mobile User Dashboard (MVVM KPIs, FEFO expiry alerts, Light/Dark theme) | *(Not present)* | **MISSING** | Sign in as a workspace user (or Guest Demo) and capture `DashboardView` with KPI cards and FEFO urgency chips (`EXPIRED` / `Exp in Xd`). |
| 3 | `mobile_03_inventory.png` | Mobile Inventory Management (SKU search, balances, filters) | *(Not present)* | **MISSING** | Navigate to the **Inventory** tab (`InventoryView`) and capture SKU listing with stock levels and filter chips. |
| 4 | `mobile_04_product_detail.png` | Mobile Product Details (batches, packaging, balances) | *(Not present)* | **MISSING** | Tap any SKU card to open `ProductDetailSheet` showing batch/lot details and balances, then capture. |
| 5 | `mobile_05_camera_submission.png` | Camera / Gallery Data Submission & Validation | *(Not present)* | **MISSING** | Tap **Add SKU** (`CatalogFormSheets`), show validation feedback and attached Camera/Gallery image preview, then capture. |
| 6 | `mobile_06_gps_facility_map.png` | Location-Aware Nearest Facility GPS Map | *(Not present)* | **MISSING** | Set emulator GPS (`adb emu geo fix 101.6869 3.1390`), tap **Nearest Facility** on Dashboard to open `FacilityLocatorSheet` with `#1 NEAREST` Haversine ranking, then capture. |
| 7 | `mobile_07_offline_sync.png` | Offline Functionality & Sync Queue Monitor | *(Not present)* | **MISSING** | Toggle airplane mode / offline, queue a stock movement, open **Sync** tab (`SyncMonitorView`) showing pending FIFO queue items / reconnect ACK, then capture. |
| 8 | `mobile_08_notifications.png` | Asynchronous Notifications (In-App Liquid Glass SnackBar + Android Alert) | *(Not present)* | **MISSING** | Trigger reconnect/sync completion or expiry alert to capture the floating in-app SnackBar and/or Android notification shade (`smart_inventory_alerts` channel). |
| 9 | `streamlit_01_login.png` | Streamlit Web Admin Login (Role-gated OWNER/ADMIN/MANAGER portal) | `docs/final_handover/screenshots/streamlit_01_login.png` (`1440x920`, `287 KB`) | **CAPTURED (REAL)** | — |
| 10 | `streamlit_02_dashboard.png` | Streamlit Admin Dashboard Overview (KPIs, workspace switcher, charts) | `docs/final_handover/screenshots/streamlit_02_dashboard.png` (`1440x920`, `310 KB`) | **CAPTURED (REAL)** | — |
| 11 | `streamlit_03_inventory.png` | Streamlit Inventory Management (Balances, locations, batch quantities) | `docs/final_handover/screenshots/streamlit_03_inventory.png` (`1440x920`, `318 KB`) | **CAPTURED (REAL)** | — |
| 12 | `streamlit_04_users_roles.png` | Streamlit User & Role Management (RBAC roles, active memberships) | `docs/final_handover/screenshots/streamlit_04_users_roles.png` (`1440x920`, `328 KB`) | **CAPTURED (REAL)** | — |
| 13 | `streamlit_05_workspaces.png` | Streamlit Workspace & Governance Management | `docs/final_handover/screenshots/streamlit_05_workspaces.png` (`1440x920`, `337 KB`) | **CAPTURED (REAL)** | — |
| 14 | `streamlit_06_reports.png` | Streamlit Reports & Formula-Safe CSV Exports | `docs/final_handover/screenshots/streamlit_06_reports.png` (`1440x920`, `331 KB`) | **CAPTURED (REAL)** | — |
| 15 | `streamlit_07_audit_logs.png` | Streamlit Immutable Audit Logs (OWNER/ADMIN gated) | `docs/final_handover/screenshots/streamlit_07_audit_logs.png` (`1440x920`, `307 KB`) | **CAPTURED (REAL)** | — |

---

## 2. Visual Evidence Summary

- **Streamlit Web Admin Screenshots:** **`7 / 7` CAPTURED (100% REAL)** — embedded directly in `docs/final_handover/MAD_TECHNICAL_REPORT.md` and `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf`.
- **Flutter Android Mobile Screenshots:** **`0 / 8` CAPTURED (`8` MISSING)** — explicitly marked as pending owner capture in the Technical Report; no legacy React screenshots or fabricated mockups were substituted.

### Quick Owner Capture Command for Missing Mobile Screenshots
```powershell
# 1. Start Android Emulator and local dual backends (or SQLite demo backend)
# 2. Install & launch app-debug.apk
adb install -r build/app/outputs/flutter-apk/app-debug.apk
# 3. Capture each screen cleanly into docs/final_handover/screenshots/
adb exec-out screencap -p > docs/final_handover/screenshots/mobile_01_login.png
```
After capturing the `8` mobile PNGs into `docs/final_handover/screenshots/`, embed them in Section 6.1 of `docs/final_handover/MAD_TECHNICAL_REPORT.md` and regenerate `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf`.
