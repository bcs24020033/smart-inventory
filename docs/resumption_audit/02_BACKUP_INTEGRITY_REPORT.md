# 02 — Backup & Protected-File Integrity Report

- **Audit Date:** `2026-12-16 11:20 (+08:00)`
- **Integrity Result:** **PASS — ZERO DISCREPANCIES**

---

## 1. Preserved Backup Snapshots (All Untouched)

| Snapshot | Path | Verification |
| :--- | :--- | :--- |
| **Project Hold Backup (Latest)** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\project_hold_backup_20261216_1100` | Verified present (`146` files); protected SHA-256 hashes match workspace 100%. |
| **Phase 2 Pre-Edit Baseline** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\phase2_baseline_snapshot` | Verified present and unmodified. |
| **Phase 1 Remediation Baseline** | `C:\Users\Ling\.gemini\antigravity-acp\brain\3de020f8-bf2f-45d2-8329-1b4f2018a8f1\scratch\baseline_snapshot` | Verified present and unmodified. |

---

## 2. Protected Governance File SHA-256 Verification

| File | Recorded Hold SHA-256 | Live Workspace SHA-256 | Hold Backup SHA-256 | Status |
| :--- | :--- | :--- | :--- | :---: |
| `lib/services/database_service.dart` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` | `802D6E8A1A6053CE0E9D0EE1422E7A356F0E3A393EFA3BAFC223988FBEE66B1F` | **EXACT MATCH** |
| `pubspec.yaml` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` | `2D1A4CD8063036A42AEA7C4F8AA00DB818D9C86FD4EB8309107CFBCA7F6FE070` | **EXACT MATCH** |
| `android/settings.gradle.kts` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` | `C83DE861FFA4F0BA8F833426CA3256641B4D3FB54E5DDF91B3306E4C5DB4F819` | **EXACT MATCH** |

---

## 3. Git Baseline Initialization (Phase 2)

- Prior state: `NO_GIT_REPOSITORY` (`GIT_EXISTS=False`).
- Action executed prior to any code change:
  - Initialized repository at `C:\Users\Ling\StudioProjects\smart_inventory\.git`.
  - Configured `.git/info/exclude` for `node_modules/`, `web_admin/dist/`, `backend/data/*.db*`, `backend/uploads/*`, `.env*`, and `android/local.properties` so no tracked project file was altered before the initial commit.
  - Committed exact Hold baseline: **`16a735d`** (`235 files`), tagged **`hold-baseline-20261216`**.
- Generated `.g.dart` / `.drift` files in `lib/`: **`0`**.
