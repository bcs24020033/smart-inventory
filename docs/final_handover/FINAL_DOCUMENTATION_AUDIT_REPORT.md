# Smart Inventory — Final Documentation & Submission Package Audit Report

**Audit Date:** `2026-12-17`  
**Course:** CSS3344 Mobile Application Development (SEP 2025/2026)  
**Project:** Smart Inventory — Offline-First Inventory & Expiration Tracker  
**Repository:** `https://github.com/bcs24020033/smart-inventory`  
**Verified Git Branch:** `feature/streamlit-web-admin-migration` (local-only; no upstream configured)  
**Verified Git HEAD:** `b1bf23630ecec97c9072854cf85f5b2f7f5f3746`  
**Base `origin/main`:** `7b19f77`

---

## 1. Audit Scope & Governance Compliance

This documentation-only audit transformed the project's verified engineering and security evidence into a cohesive, academically accurate technical report and handover package under strict governance constraints:
- **Zero production Supabase SQL executed** (`proposed_004_grant_app_role.sql` and `proposed_005_workspaces_owner_rls_policy.sql` remain clearly marked **PROPOSED — UNAPPROVED PRODUCTION CHANGE**).
- **Zero public services deployed**, **zero credentials printed or committed**, **zero application source files altered**, and **zero Git write operations** (`commit`, `push`, `merge`, `rebase`, `reset`, `delete`).
- **Historical audit reports preserved intact** as historical evidence; only active final handover and reconciled QA test reports were updated/added.

---

## 2. Assignment Brief & Academic Reference Check

- **Original External Brief (`MAD Group Assignment 2026.docx`):** Verified not present inside `C:\Users\Ling\StudioProjects\smart_inventory` (`*.docx` search returned 0 files).
- **Primary Reference Used:** Cross-referenced the repository's extracted compliance record (`docs/final_handover/MAD_ASSIGNMENT_FINAL_COMPLIANCE_REPORT.md`, `docs/final_handover/FINAL_SUBMISSION_CHECKLIST.md`) and explicit assignment structure (Sections A–L, 6 essential MAD features, multi-tenant shared retail/warehouse scope, Liquid Glass UI, dual auth isolation, and academic integrity rules). This limitation is explicitly disclosed in the Technical Report preamble.

---

## 3. Technical Report (`MAD_TECHNICAL_REPORT.md`) Audit

| Section | Coverage Verdict | Verification Notes |
|---|---|---|
| **Header & Academic Integrity Notice** | **COMPLETE** | Documents accurate Flutter + Dual Node.js + Streamlit + Supabase PG17 + Drift v2 stack, GitHub URL, branch/HEAD transparency, external brief disclosure, and deployment/RLS boundaries. |
| **1. Introduction (Team, Problem, Objectives, Scope)** | **COMPLETE (Team Placeholders Preserved)** | Shared retail/warehouse scope explicitly stated; personal inventory excluded; team member names, IDs, roles, contributions, and peer evaluation preserved as non-fabricated placeholders. |
| **2. Requirements Specification** | **COMPLETE** | Formal `FR-01`..`FR-10`, `NFR-01`..`NFR-05`, and 5-role permissions matrix (`OWNER`, `ADMIN`, `MANAGER`, `STAFF`, `GUEST`). |
| **3. System Architecture** | **COMPLETE** | Accurate Architecture A + Streamlit Web Admin ASCII diagram (replaces outdated React-only diagram), route counts (`54` unique / `98` registrations / `44` workspace-scoped), JWT audience separation, and FIFO offline sync architecture. |
| **4. Database Design** | **COMPLETE** | Entity-relationship diagram + Cloud PG17 (`26` tables) vs Local Drift v2 (`21` tables) parity matrix, Group A/B/C & barcode partial unique indexes, immutability triggers, and RLS coverage. |
| **5. System Implementation** | **COMPLETE** | Detailed source-backed walkthrough of all 6 essential MAD features, Liquid Glass (Balanced Glass, Soft Blue Gradient, Light/Dark) theme, Node.js REST API, and 11-page Streamlit Web Admin. |
| **6. User Interface & Visual Evidence** | **PARTIAL (7 Real Streamlit PNGs / 8 Mobile PNGs Missing)** | Embeds **7 real screenshots** captured live from `streamlit_admin/app.py` on an isolated synthetic SQLite test DB (`Figures 6.1–6.7`). Honestly notes **0 / 8 Flutter mobile screenshots** available in this pass (no ADB device connected; zero mockups fabricated). |
| **7. Testing and Verification** | **COMPLETE (Reconciled)** | Uses reconciled non-overlapping counts (`191` active-stack pass / `1` skip; `212` grand total incl. legacy `web_admin`; `16/16` PG17 RLS scenarios documented as non-additive subset; explicitly resolves `212` vs `228`). |
| **8. Security Architecture & Verification** | **COMPLETE** | Documents Auth, JWT audience separation, RBAC, workspace isolation, RLS (`44` workspace-scoped endpoints), upload authorization tradeoff, immediate session revocation, secret hygiene, and unapproved `proposed_004`/`005` status. |
| **9. Deployment Status & Readiness** | **COMPLETE** | Honest classification (`READY WITH CONDITIONS` / `BLOCKED` / `NOT TESTED`); documents `render.yaml` React mismatch, Streamlit Cloud setup, CORS, Flutter release-signing `TODO`, ephemeral `/tmp/uploads`, and unapproved production RLS. |
| **10. Limitations & Future Improvements** | **COMPLETE** | Transparent engineering, security-governance, deployment, and submission limitations + actionable roadmap. |
| **11. Conclusion** | **COMPLETE** | Clearly separates **engineering completion** from **academic submission readiness**. |
| **12. References** | **COMPLETE** | `11` real official documentation references (Flutter, Dart, Drift, Provider, Fastify, PostgreSQL 17, Supabase, Streamlit, Psycopg 3, OWASP, IETF). |

---

## 4. PDF Verification (`Smart_Inventory_MAD_Technical_Report.pdf`)

Generated directly from `docs/final_handover/MAD_TECHNICAL_REPORT.md` via academic HTML/CSS + headless Google Chrome (`--print-to-pdf`) and independently verified using `pypdf 7.2.0`:
- **File Path:** `docs/final_handover/Smart_Inventory_MAD_Technical_Report.pdf`
- **File Size:** `2,322,860` bytes (`2.22 MB`)
- **Page Count:** **`12` pages** (A4 portrait, running header & `Page X of 12` footer, zero orphan trailing page)
- **Embedded Images:** **`7` PNG images** (`Figures 6.1–6.7` verified inside PDF pages 6–9)
- **Content Parity & Integrity:** `0` missing section/content markers across all 12 sections; diagram blocks scaled (`6.0pt` monospace) to prevent horizontal clipping; tables configured with repeating headers (`thead`) and row break protection (`break-inside: avoid`).
- **Submission Status of PDF:** **READY WITH CONDITIONS** (must be regenerated once owner fills team names/IDs and captures the `8` Flutter mobile screenshots).

---

## 5. Test Count Reconciliation Audit (`212` vs `228`)

Fully reconciled in `docs/final_handover/TEST_COUNT_RECONCILIATION_REPORT.md` and synchronized across `docs/final_qa/SMART_INVENTORY_FINAL_TEST_RESULTS.md`, `docs/final_qa/SMART_INVENTORY_HANDOVER_CHECKLIST.md`, and `docs/final_handover/MAD_TECHNICAL_REPORT.md`:
- **Active Submission Stack (`38` files):** **`191` passed, `0` failed, `1` skipped (`192` declared)** (`116` Flutter + `42` Backend + `33` Streamlit).
- **Superseded Legacy React `web_admin` (`5` files):** **`21` passed, `0` failed, `0` skipped**.
- **All Repository Suites Non-Overlapping Total (`43` files):** **`212` passed, `0` failed, `1` skipped (`213` declared)**.
- **Why `228` Was Invalid:** Summing `212 + 16 = 228` double-counted the `16` isolated PostgreSQL 17 RLS security scenarios, which execute inside `7` Backend `node:test` cases (`rls_runtime_security.test.js` + `rls_complete_remediation.test.js`) and `4` Streamlit `pytest` cases (`test_rls_runtime_security.py`).
