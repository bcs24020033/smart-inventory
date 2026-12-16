# Smart Inventory — Authentication Report

- **Date:** 2026-12-16
- **Scope:** Full-Stack Authentication across Backend API, React Web Admin, and Flutter Mobile

## 1. Three Mandatory Authentication Entry Options

All three required entry modes are implemented end-to-end and verified with automated tests and live execution:

| Entry Mode | Backend Endpoint | Web Admin UI | Flutter Mobile UI | Live Verified |
| --- | --- | --- | --- | --- |
| **User Login** | `POST /api/v1/auth/login` | `LoginPage` ("Sign In" tab) | `LoginView` ("Sign In" segment) | PASS (Backend, Web, E2E) |
| **User Registration** | `POST /api/v1/auth/register` | `LoginPage` ("Create Account" tab) | `LoginView` ("Register" segment) | PASS (Backend, Web, E2E, Android 17 Emulator `201`) |
| **Guest Access** | `POST /api/v1/auth/guest` | `LoginPage` ("Continue as Guest") | `LoginView` ("Continue as Guest") | PASS (Backend, Web, E2E, Android 17 Emulator `200`) |

## 2. Registration Workflow Verification
- **Required Fields:** Full Name, Email, Password, Confirm Password.
- **Validation Rules:**
  - Full Name trimmed length `>= 2`.
  - Valid email format; normalized lowercase; case-insensitive duplicate check returns `409 EMAIL_EXISTS`.
  - Password length `>= 8` characters.
  - Confirm Password must match Password exactly.
- **Password Security:** Salted `scrypt` password hashing (`crypto.scryptSync`, `N=16384`), timing-safe comparison (`crypto.timingSafeEqual`). No plaintext passwords persisted or returned in API payloads.
- **Workspace Provisioning:** Registration atomically provisions a personal `ACTIVE` workspace (`<FirstName>'s Workspace` or `<Name>'s Workspace`), assigns `OWNER` membership, seeds starter warehouse `WH-01`, storage location `LOC-01`, and category `General Inventory`, records an audit log entry, and posts a welcome notification so the user can transact immediately.

## 3. Session Lifecycle, Token Security & Password Rotation
- **Access & Refresh Tokens:** Signed HMAC-SHA256 JWT access tokens + opaque refresh tokens stored hashed in SQLite (`refresh_tokens`).
- **Token Refresh Rotation:** `POST /api/v1/auth/refresh` rotates refresh tokens, revokes used tokens, and preserves `isGuest` status.
- **Logout:** `POST /api/v1/auth/logout` revokes active refresh tokens and clears client secure storage (`FlutterSecureStorage` on Mobile, session storage/state on Web Admin).
- **Self-Service Password Change:** `POST /api/v1/auth/change-password` accessible from Web Admin sidebar and Flutter Mobile Account & Security Settings (`_ChangePasswordSheet`); verifies current password, enforces `>= 8` character strength, updates hash, and revokes prior refresh tokens. Blocked for Guest accounts (`403 GUEST_READ_ONLY`).

## 4. Known Scope Boundaries
- Enterprise SSO / OAuth / email-verification SMTP delivery are out of local demo scope; credentials are local email/password backed by scrypt + SQLite.
- Production JWT secret & CORS origin fail-fast validation is enforced when `NODE_ENV=production` (verified in `backend/test/`).
