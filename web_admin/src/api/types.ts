export interface UserProfile {
  id: string;
  email: string;
  displayName: string;
  isGuest?: boolean;
}

export interface WorkspaceSummary {
  id: string;
  name: string;
  description: string;
  status: 'ACTIVE' | 'ARCHIVED' | 'DELETED';
  version: number;
  role: 'OWNER' | 'ADMIN' | 'MANAGER' | 'STAFF';
  custom_role_id?: string | null;
}

export interface AuthSession {
  user: UserProfile;
  accessToken: string;
  refreshToken: string;
  workspaces: WorkspaceSummary[];
  guestMode?: {
    readOnly: boolean;
    demoWorkspaceId: string;
  };
}

export interface UnitOfMeasure {
  id: string;
  code: string;
  name: string;
  dimension: string;
}

export interface UnitConversion {
  id: string;
  source_unit_id: string;
  target_unit_id: string;
  ratio_numerator: number;
  ratio_denominator: number;
}

export interface Warehouse {
  id: string;
  code: string;
  name: string;
  address: string;
  status: string;
}

export interface StorageLocation {
  id: string;
  warehouse_id: string;
  code: string;
  name: string;
  zone: string;
  latitude: number | null;
  longitude: number | null;
  status: string;
}

export interface Category {
  id: string;
  name: string;
  description: string;
  status: 'ACTIVE' | 'ARCHIVED';
  version: number;
}

export interface Product {
  id: string;
  category_id: string;
  sku: string;
  name: string;
  description: string;
  barcode: string | null;
  base_unit_id: string;
  allow_fractional: number;
  max_decimal_places: number;
  batch_tracking_enabled: number;
  low_stock_threshold_scaled: number;
  image_url: string | null;
  status: 'ACTIVE' | 'ARCHIVED';
  version: number;
}

export interface PackagingConfig {
  id: string;
  product_id: string;
  packaging_unit_id: string;
  conversion_numerator: number;
  conversion_denominator: number;
  version: number;
  is_active: number;
}

export interface PhysicalBatch {
  id: string;
  product_id: string;
  batch_number: string;
  manufactured_date: string | null;
  expiry_date: string | null;
  is_quarantined: number;
  quarantine_reason: string | null;
}

export interface InventoryBalance {
  id: string;
  location_id: string;
  product_id: string;
  physical_batch_id: string | null;
  on_hand_quantity_scaled: number;
  reserved_quantity_scaled: number;
  available_quantity_scaled: number;
  sku: string;
  product_name: string;
  base_unit_code: string;
  location_code: string;
  location_name: string;
  batch_number: string | null;
  expiry_date: string | null;
  is_quarantined: number | null;
}

export interface StockTransaction {
  id: string;
  transaction_type: string;
  status: 'POSTED' | 'PENDING_APPROVAL' | 'REJECTED';
  location_id: string;
  product_id: string;
  physical_batch_id: string | null;
  quantity_delta_scaled: number;
  original_quantity_scaled: number;
  reversed_quantity_scaled: number;
  sku: string;
  product_name: string;
  location_code: string;
  batch_number: string | null;
  unit_code: string;
  reason_code: string;
  notes: string;
  created_by_name: string | null;
  approved_by_name: string | null;
  created_at: string;
}

export interface InventoryReservation {
  id: string;
  product_id: string;
  location_id: string;
  physical_batch_id: string | null;
  quantity_scaled: number;
  status: string;
  reason: string;
  expires_at: string;
  sku: string;
  product_name: string;
  location_code: string;
  batch_number: string | null;
}

export interface StockTransfer {
  id: string;
  product_id: string;
  physical_batch_id: string | null;
  source_location_id: string;
  destination_location_id: string;
  requested_quantity_scaled: number;
  shipped_quantity_scaled: number;
  received_quantity_scaled: number;
  variance_quantity_scaled: number;
  status: string;
  notes: string;
  variance_reason: string | null;
  sku: string;
  product_name: string;
  batch_number: string | null;
  source_location_code: string;
  destination_location_code: string;
}

export interface WorkspaceMember {
  id: string;
  user_id: string;
  email: string;
  display_name: string;
  role: 'OWNER' | 'ADMIN' | 'MANAGER' | 'STAFF';
  custom_role_id: string | null;
  custom_role_name?: string | null;
  status: 'ACTIVE' | 'REVOKED';
}

export interface CustomRole {
  id: string;
  name: string;
  description: string;
  permissions: string[];
}

export interface AuditLog {
  id: string;
  actor_email: string | null;
  actor_name: string | null;
  actor_role: string;
  action: string;
  entity_type: string;
  entity_id: string;
  summary: string;
  created_at: string;
}

export interface NotificationItem {
  id: string;
  type: string;
  severity: 'INFO' | 'WARNING' | 'CRITICAL';
  title: string;
  body: string;
  isRead: boolean;
  created_at: string;
}

export interface DashboardReport {
  kpis: {
    totalProducts: number;
    totalWarehouses: number;
    totalLocations: number;
    totalMembers: number;
    totalOnHandScaled: number;
    totalReservedScaled: number;
    lowStockCount: number;
    expiringBatchCount: number;
    quarantinedBatchCount: number;
    pendingDisposals: number;
    activeTransfers: number;
  };
  lowStockItems: Array<{ id: string; sku: string; name: string; total_on_hand_scaled: number; low_stock_threshold_scaled: number; unit_code: string }>;
  expiringBatches: Array<{ id: string; batch_number: string; product_name: string; expiry_date: string }>;
  quarantinedBatches: Array<{ id: string; batch_number: string; product_name: string; quarantine_reason: string | null }>;
  movementBreakdown: Array<{ transaction_type: string; count: number; total_quantity_scaled: number }>;
  categoryStock: Array<{ category_name: string; on_hand_scaled: number }>;
}
