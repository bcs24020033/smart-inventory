/**
 * Smart Inventory Authoritative Business Policy Configuration.
 *
 * Confirmed Revision 12A.6 constants (D01-D30, RBAC-01..03, CM-01..08, A+B+A)
 * are separated cleanly from PROVISIONAL Tier-2 defaults (12a6_r5) which remain
 * pending formal human Gate 2 approval.
 */
export const CONFIRMED_POLICY = Object.freeze({
  QUANTITY_SCALE: 1_000_000, // D15
  MAX_DECIMAL_PLACES: 6, // D21
  RESERVATION_LEASE_SECONDS: 300, // D06 (5 minutes)
  BUILT_IN_ROLES: Object.freeze(['OWNER', 'ADMIN', 'MANAGER', 'STAFF']), // D18
});

export const PROVISIONAL_TIER2_POLICY = Object.freeze({
  // Explicitly labeled provisional pending formal F2.1 Gate 2 human sign-off (12a6_r5)
  GOVERNANCE_STATUS: 'PROVISIONAL_UNTIL_F21_GATE_2_APPROVAL',
  OPEN_WS_08_PROTECT_SOLE_OWNER: true,
  OPEN_PC_03_04_UNIQUE_BARCODE_PER_WORKSPACE: true,
  OPEN_PC_06_SOFT_ARCHIVE_ONLY: true,
  OPEN_INV_03_UNIQUE_BATCH_PER_PRODUCT: true,
  OPEN_INV_04_ALLOW_PRE_MOVEMENT_BATCH: true,
  OPEN_INV_11_BLOCK_NEGATIVE_STOCK: true,
  OPEN_INV_11_BLOCK_EXPIRED_BATCH_FOR_STAFF: true,
  OPEN_REV_04_BLOCK_CHAINED_REVERSAL: true,
  OPEN_TR_01_REQUIRE_DISTINCT_LOCATIONS: true,
  POLICY_GAP_INV_01_LOCK_BATCH_TRACKING_AFTER_USE: true,
});
