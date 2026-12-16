# 10 — Remaining Blockers & Explicit Governance Gates

This report transparently documents every item that remains gated or requires human/operator action outside autonomous local development. Zero blockers are hidden or glossed over.

---

## 1. Formal Governance Blocker — Flutter Drift F2.2 Database Layer

- **Status:** **`BLOCKED — AWAITING FORMAL F2.1 HUMAN GATE SIGN-OFF`**
- **Reason:** Project governance prohibits editing `lib/services/database_service.dart`, editing `pubspec.yaml`, or generating Drift `.g.dart` table files until human stakeholders formally sign off on **F2.1 Gate 1** and **Tier-2 Gate 2** (Revision 12A.6).
- **Mitigation Delivered Today:**
  - `LocalFileInventoryRepository` (`lib/data/repositories/local_file_inventory_repository.dart`) implements the exact async `IInventoryRepository` contract with crash-safe atomic JSON disk persistence (`tmp -> rename`), providing full offline durability across app restarts right now.
  - All 6 ViewModels and `OfflineSyncEngine` depend solely on `IInventoryRepository`, so dropping in `DriftInventoryRepository` after F2.1 sign-off requires zero UI or ViewModel refactoring.
- **Unblock Action:** Human approval of Revision 12A.6 F2.1 Gate 1 + Tier-2 Gate 2 -> run Drift codegen and wire `DriftInventoryRepository` into `lib/main.dart`.

---

## 2. Environment & Release Items Requiring Operator Execution

| # | Item | Current State | Operator Action Needed |
|---|---|---|---|
| 1 | **Physical Device / Emulator Visual Walkthrough** | `app-debug.apk` built cleanly (`exitCode = 0`); widget tests verify UI trees and Light/Dark themes | Boot Android Emulator or connect physical Android device and run `flutter run` (or `adb install build/app/outputs/flutter-apk/app-debug.apk`) to verify native Camera/GPS hardware interactively |
| 2 | **Android Release Signing Keystore** | Debug signing only | Generate private keystore and configure `android/key.properties` before Play Store AAB upload |
| 3 | **Cloud Hosting Provisioning** | `backend/Dockerfile`, `render.yaml`, `.env.example`, and `docs/DEPLOYMENT_GUIDE.md` ready | Deploy via Render Blueprint / Docker when ready; inject production `JWT_SECRET` and strict `CORS_ORIGIN` |
| 4 | **Cloud Free-Tier Durable DB** | Central SQLite (`node:sqlite`) verified locally and in Docker volume | If deploying to Render Free Tier (ephemeral filesystem), attach a persistent disk or connect free-tier managed PostgreSQL (Neon/Supabase) |
| 5 | **Demo Account Cleanup** | 4 seeded accounts (`SmartInv2026!`) active for technical demonstration | Disable seeding or rotate credentials prior to real customer onboarding |
