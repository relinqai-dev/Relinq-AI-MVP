-- ============================================================================
-- Sample Data Seed Script
-- Smart Inventory Forecasting - Retail Stores & Gas Stations
-- ============================================================================
-- This script creates sample data for testing and demonstration
-- NOTE: Replace 'YOUR_USER_ID' with actual user IDs from auth.users
-- ============================================================================

-- ============================================================================
-- SAMPLE STORES
-- ============================================================================

-- Example: Insert a hybrid store (gas station + convenience store)
-- Replace 'YOUR_USER_ID' with actual user_id from auth.users
/*
INSERT INTO stores (user_id, name, store_type, address, city, state, zip_code, phone, email, tax_rate, timezone)
VALUES 
  (
    'YOUR_USER_ID',
    'Main Street Gas & Convenience',
    'hybrid',
    '123 Main Street',
    'Springfield',
    'IL',
    '62701',
    '(217) 555-0100',
    'mainstreet@example.com',
    0.0825,
    'America/Chicago'
  ),
  (
    'YOUR_USER_ID',
    'Downtown Retail Store',
    'retail',
    '456 Commerce Blvd',
    'Springfield',
    'IL',
    '62701',
    '(217) 555-0101',
    'downtown@example.com',
    0.0825,
    'America/Chicago'
  );
*/

-- ============================================================================
-- SAMPLE PRODUCT CATEGORIES
-- ============================================================================

/*
-- Get store_id from above insert, then:
INSERT INTO product_categories (user_id, name, description, display_order)
VALUES 
  ('YOUR_USER_ID', 'Beverages', 'Soft drinks, water, juices', 1),
  ('YOUR_USER_ID', 'Snacks', 'Chips, candy, nuts', 2),
  ('YOUR_USER_ID', 'Tobacco', 'Cigarettes, cigars', 3),
  ('YOUR_USER_ID', 'Automotive', 'Motor oil, wiper fluid', 4),
  ('YOUR_USER_ID', 'Food', 'Sandwiches, hot food', 5);

-- Subcategories (example)
INSERT INTO product_categories (user_id, parent_id, name, description, display_order)
SELECT 
  'YOUR_USER_ID',
  id,
  'Soda',
  'Carbonated beverages',
  1
FROM product_categories 
WHERE user_id = 'YOUR_USER_ID' AND name = 'Beverages';
*/

-- ============================================================================
-- SAMPLE FUEL TYPES (for gas stations)
-- ============================================================================

/*
-- Get store_id from stores table
INSERT INTO fuel_types (user_id, store_id, name, octane_rating, color_code)
SELECT 
  'YOUR_USER_ID',
  id,
  'Regular',
  87,
  '#FF0000'
FROM stores 
WHERE user_id = 'YOUR_USER_ID' AND store_type IN ('gas_station', 'hybrid')
LIMIT 1;

INSERT INTO fuel_types (user_id, store_id, name, octane_rating, color_code)
SELECT 
  'YOUR_USER_ID',
  id,
  'Premium',
  93,
  '#0000FF'
FROM stores 
WHERE user_id = 'YOUR_USER_ID' AND store_type IN ('gas_station', 'hybrid')
LIMIT 1;

INSERT INTO fuel_types (user_id, store_id, name, octane_rating, color_code)
SELECT 
  'YOUR_USER_ID',
  id,
  'Diesel',
  NULL,
  '#808080'
FROM stores 
WHERE user_id = 'YOUR_USER_ID' AND store_type IN ('gas_station', 'hybrid')
LIMIT 1;
*/

-- ============================================================================
-- SAMPLE FUEL TANKS
-- ============================================================================

/*
-- Get store_id and fuel_type_id from above inserts
INSERT INTO fuel_tanks (user_id, store_id, fuel_type_id, tank_number, capacity_gallons, current_level_gallons, low_level_threshold, critical_level_threshold)
SELECT 
  'YOUR_USER_ID',
  s.id,
  ft.id,
  'Tank 1',
  10000.00,
  7500.00,
  2000.00,
  1000.00
FROM stores s
CROSS JOIN fuel_types ft
WHERE s.user_id = 'YOUR_USER_ID' 
  AND ft.user_id = 'YOUR_USER_ID'
  AND ft.name = 'Regular'
  AND s.store_type IN ('gas_station', 'hybrid')
LIMIT 1;
*/

-- ============================================================================
-- SAMPLE FUEL PUMPS
-- ============================================================================

/*
INSERT INTO fuel_pumps (user_id, store_id, fuel_type_id, tank_id, pump_number)
SELECT 
  'YOUR_USER_ID',
  s.id,
  ft.id,
  t.id,
  'Pump 1'
FROM stores s
CROSS JOIN fuel_types ft
CROSS JOIN fuel_tanks t
WHERE s.user_id = 'YOUR_USER_ID' 
  AND ft.user_id = 'YOUR_USER_ID'
  AND t.user_id = 'YOUR_USER_ID'
  AND ft.name = 'Regular'
  AND t.tank_number = 'Tank 1'
  AND s.store_type IN ('gas_station', 'hybrid')
LIMIT 1;
*/

-- ============================================================================
-- SAMPLE FUEL PRICING
-- ============================================================================

/*
INSERT INTO fuel_pricing (user_id, store_id, fuel_type_id, price_per_gallon, effective_date, is_active)
SELECT 
  'YOUR_USER_ID',
  s.id,
  ft.id,
  3.499,
  NOW(),
  TRUE
FROM stores s
CROSS JOIN fuel_types ft
WHERE s.user_id = 'YOUR_USER_ID' 
  AND ft.user_id = 'YOUR_USER_ID'
  AND ft.name = 'Regular'
  AND s.store_type IN ('gas_station', 'hybrid')
LIMIT 1;
*/

-- ============================================================================
-- SAMPLE SUPPLIERS
-- ============================================================================

/*
INSERT INTO suppliers (user_id, name, contact_email, contact_phone, address, lead_time_days, supplier_type)
VALUES 
  (
    'YOUR_USER_ID',
    'Beverage Distributor Co',
    'orders@beveragedist.com',
    '(555) 123-4567',
    '789 Distribution Way',
    3,
    'beverage'
  ),
  (
    'YOUR_USER_ID',
    'Fuel Supplier Inc',
    'deliveries@fuelsupplier.com',
    '(555) 234-5678',
    '456 Fuel Terminal Rd',
    1,
    'fuel'
  ),
  (
    'YOUR_USER_ID',
    'Snack Foods Wholesale',
    'sales@snackfoods.com',
    '(555) 345-6789',
    '321 Warehouse Blvd',
    5,
    'food'
  );
*/

-- ============================================================================
-- SAMPLE INVENTORY ITEMS
-- ============================================================================

/*
-- Get store_id, category_id, and supplier_id from above inserts
INSERT INTO inventory_items (
  user_id, 
  store_id, 
  sku, 
  name, 
  category_id,
  current_stock, 
  supplier_id, 
  unit_cost, 
  selling_price,
  reorder_point,
  reorder_quantity,
  unit_of_measure
)
SELECT 
  'YOUR_USER_ID',
  s.id,
  'BEV-001',
  'Coca-Cola 12oz Can',
  pc.id,
  120,
  sup.id,
  0.50,
  1.25,
  24,
  48,
  'unit'
FROM stores s
CROSS JOIN product_categories pc
CROSS JOIN suppliers sup
WHERE s.user_id = 'YOUR_USER_ID' 
  AND pc.user_id = 'YOUR_USER_ID'
  AND sup.user_id = 'YOUR_USER_ID'
  AND pc.name = 'Beverages'
  AND sup.name = 'Beverage Distributor Co'
LIMIT 1;
*/

-- ============================================================================
-- SAMPLE EMPLOYEES
-- ============================================================================

/*
INSERT INTO employees (user_id, store_id, employee_code, first_name, last_name, email, phone, position, hire_date, hourly_rate)
SELECT 
  'YOUR_USER_ID',
  id,
  'EMP001',
  'John',
  'Doe',
  'john.doe@example.com',
  '(217) 555-0102',
  'Manager',
  CURRENT_DATE - INTERVAL '6 months',
  18.50
FROM stores 
WHERE user_id = 'YOUR_USER_ID'
LIMIT 1;
*/

-- ============================================================================
-- NOTES FOR IMPLEMENTATION
-- ============================================================================

/*
1. Replace 'YOUR_USER_ID' with actual UUIDs from auth.users table
2. Uncomment the sections you need for your testing
3. Adjust values to match your business needs
4. Run migrations in order: 001, 002, 003, then this seed file
5. For production, remove or secure this seed file
*/

