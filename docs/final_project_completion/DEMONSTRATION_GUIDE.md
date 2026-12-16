# Smart Inventory — Live Demonstration Guide

- **Date:** 2026-12-16
- **Demonstration Readiness:** **READY** (Local Backend + React Web Admin + Flutter Mobile on Android Emulator)

## 1. Prerequisites
- Node.js (`v22+` / `v26+` with `node:sqlite`)
- Flutter SDK & Android Emulator (`emulator-5554` or any Android AVD)
- Ports `4000` (Backend API) and `5173` (Web Admin Vite dev server) free

## 2. Start Services Locally

### Step 1 — Start Backend API
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\backend
node src/server.js
```
Confirm health: `http://127.0.0.1:4000/api/v1/health` returns `200 OK`.

### Step 2 — Start React Web Admin
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory\web_admin
npm run dev
```
Open `http://localhost:5173`.

### Step 3 — Launch Flutter Mobile (Android Emulator)
```powershell
cd C:\Users\Ling\StudioProjects\smart_inventory
adb install -r build\app\outputs\flutter-apk\app-debug.apk
adb shell am start -n com.smartinventory.smart_inventory/.MainActivity
```
*Note: The default Android emulator API URL is preconfigured to `http://10.0.2.2:4000/api/v1` and can be customized anytime via **Configure Server URL** on the Login screen or Account Settings.*

## 3. Recommended 5-Minute Live Demo Script

1. **Guest Access (Zero Friction, Isolated Read-Only):**
   - On Mobile or Web Admin login screen, click **Continue as Guest**.
   - Show immediate entry into **`Demo Logistics Sandbox` (`ws_guest_demo`)** populated with sample SKUs, low-stock alerts, active transfer, and batch alerts.
   - Highlight the **Guest Demo Mode (Read-Only)** warning banner and disabled write buttons.
   - Click **Sign In** (Mobile) or **Create Account / Sign In** (Web Admin) to return cleanly to the entry screen.
2. **User Registration & Personal Workspace Provisioning:**
   - Switch to **Register** / **Create Account**.
   - Enter Full Name, Email, Password (`>= 8` chars), and Confirm Password -> submit.
   - Show automatic entry into `<Name>'s Workspace` (`OWNER`) with starter warehouse (`WH-01`), location (`LOC-01`), category (`General Inventory`), and welcome notification.
   - Create a product and post a `STOCK_IN` movement; observe live KPI updates and exact balance calculation.
3. **Offline-First & Synchronization:**
   - Open Mobile **Sync** tab -> show server pull / outbox queue status and manual **Sync Now**.
4. **Account Security & Liquid Glass Theme:**
   - Open Mobile **Admin** tab (or Web Admin sidebar) -> show **Change Password** modal and toggle **Light / Dark Mode** to demonstrate Balanced Liquid Glass contrast in both themes.
5. **Cross-Platform Real-Time Sync:**
   - Sign in with the same newly registered account on React Web Admin -> confirm the product and stock balance created on Mobile appear live in Web Admin Dashboard, Catalog, and CSV reports.

## 4. Clean Teardown
- Press `Ctrl+C` in the Backend and Web Admin terminals to stop local servers and free ports `4000` / `5173`.
