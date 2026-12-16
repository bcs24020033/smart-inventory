-- =============================================================================
-- Smart Inventory — Idempotent Global Reference Seed Data (PostgreSQL 17)
-- Seeds global physical/packaging units and exact rational conversion factors.
-- Contains ZERO user passwords or production secrets.
-- =============================================================================

INSERT INTO units_of_measure (id, code, name, dimension, unit_category) VALUES
  ('uom_ea',   'EA',   'Each',      'COUNT',     'PHYSICAL'),
  ('uom_kg',   'KG',   'Kilogram',  'MASS',      'PHYSICAL'),
  ('uom_g',    'G',    'Gram',      'MASS',      'PHYSICAL'),
  ('uom_l',    'L',    'Liter',     'VOLUME',    'PHYSICAL'),
  ('uom_ml',   'ML',   'Milliliter','VOLUME',    'PHYSICAL'),
  ('uom_box',  'BOX',  'Box',       'PACKAGING', 'PACKAGING'),
  ('uom_case', 'CASE', 'Case',      'PACKAGING', 'PACKAGING')
ON CONFLICT (id) DO NOTHING;

INSERT INTO unit_conversions (id, source_unit_id, target_unit_id, ratio_numerator, ratio_denominator) VALUES
  ('conv_kg_g',  'uom_kg', 'uom_g',  1000, 1),
  ('conv_g_kg',  'uom_g',  'uom_kg', 1,    1000),
  ('conv_l_ml',  'uom_l',  'uom_ml', 1000, 1),
  ('conv_ml_l',  'uom_ml', 'uom_l',  1,    1000)
ON CONFLICT (source_unit_id, target_unit_id) DO NOTHING;
