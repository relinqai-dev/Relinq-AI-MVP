-- ============================================================================
-- Comprehensive Database Schema for Retail Stores & Gas Stations
-- Smart Inventory Forecasting System
-- ============================================================================
-- This migration extends the base schema with features for:
-- - Multi-store management
-- - Gas station operations (fuel tanks, pumps, pricing)
-- - Enhanced product categorization
-- - Employee management
-- - Transactions and receipts
-- - Stock transfers
-- - Price management
-- - Tax configuration
-- ============================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- For fuzzy text search

-- ============================================================================
-- STORE MANAGEMENT (Enhanced)
-- ============================================================================

-- Store types: retail, gas_station, convenience_store, hybrid
ALTER TABLE stores ADD COLUMN IF NOT EXISTS store_type TEXT DEFAULT 'retail' 
  CHECK (store_type IN ('retail', 'gas_station', 'convenience_store', 'hybrid'));
ALTER TABLE stores ADD COLUMN IF NOT EXISTS phone TEXT;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS email TEXT;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS city TEXT;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS state TEXT;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS zip_code TEXT;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS country TEXT DEFAULT 'US';
ALTER TABLE stores ADD COLUMN IF NOT EXISTS timezone TEXT DEFAULT 'America/New_York';
ALTER TABLE stores ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS tax_rate DECIMAL(5,4) DEFAULT 0.00;
ALTER TABLE stores ADD COLUMN IF NOT EXISTS currency TEXT DEFAULT 'USD';

-- ============================================================================
-- PRODUCT CATEGORIES
-- ============================================================================

CREATE TABLE IF NOT EXISTS product_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  parent_id UUID REFERENCES product_categories(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, name, parent_id)
);

-- ============================================================================
-- ENHANCED INVENTORY ITEMS
-- ============================================================================

-- Add new columns to inventory_items
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS store_id UUID REFERENCES stores(id) ON DELETE SET NULL;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS category_id UUID REFERENCES product_categories(id) ON DELETE SET NULL;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS barcode TEXT;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS description TEXT;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS brand TEXT;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS unit_of_measure TEXT DEFAULT 'unit' 
  CHECK (unit_of_measure IN ('unit', 'case', 'pack', 'box', 'gallon', 'liter', 'pound', 'kg'));
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS reorder_point INTEGER DEFAULT 10;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS reorder_quantity INTEGER;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS max_stock INTEGER;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS selling_price DECIMAL(10,2);
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS tax_exempt BOOLEAN DEFAULT FALSE;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS location TEXT; -- Warehouse/shelf location
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS image_url TEXT;
ALTER TABLE inventory_items ADD COLUMN IF NOT EXISTS notes TEXT;

-- Update unique constraint to include store_id
DROP INDEX IF EXISTS idx_inventory_items_sku;
CREATE UNIQUE INDEX idx_inventory_items_sku_store ON inventory_items(user_id, sku, COALESCE(store_id, '00000000-0000-0000-0000-000000000000'::uuid));

-- ============================================================================
-- FUEL MANAGEMENT (Gas Station Specific)
-- ============================================================================

-- Fuel types (Regular, Premium, Diesel, etc.)
CREATE TABLE IF NOT EXISTS fuel_types (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  name TEXT NOT NULL, -- Regular, Premium, Diesel, E85, etc.
  octane_rating INTEGER,
  color_code TEXT, -- Hex color for UI display
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(store_id, name)
);

-- Fuel tanks (underground storage tanks)
CREATE TABLE IF NOT EXISTS fuel_tanks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  fuel_type_id UUID REFERENCES fuel_types(id) ON DELETE CASCADE,
  tank_number TEXT NOT NULL, -- Tank 1, Tank 2, etc.
  capacity_gallons DECIMAL(10,2) NOT NULL,
  current_level_gallons DECIMAL(10,2) DEFAULT 0,
  low_level_threshold DECIMAL(10,2), -- Alert when below this
  critical_level_threshold DECIMAL(10,2), -- Critical alert
  last_delivery_date TIMESTAMP WITH TIME ZONE,
  last_reading_date TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT TRUE,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(store_id, tank_number)
);

-- Fuel pumps
CREATE TABLE IF NOT EXISTS fuel_pumps (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  pump_number TEXT NOT NULL, -- Pump 1, Pump 2, etc.
  fuel_type_id UUID REFERENCES fuel_types(id) ON DELETE CASCADE,
  tank_id UUID REFERENCES fuel_tanks(id) ON DELETE SET NULL,
  is_active BOOLEAN DEFAULT TRUE,
  last_maintenance_date TIMESTAMP WITH TIME ZONE,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(store_id, pump_number)
);

-- Fuel pricing
CREATE TABLE IF NOT EXISTS fuel_pricing (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  fuel_type_id UUID REFERENCES fuel_types(id) ON DELETE CASCADE,
  price_per_gallon DECIMAL(6,3) NOT NULL, -- e.g., 3.499
  effective_date TIMESTAMP WITH TIME ZONE NOT NULL,
  expires_at TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT TRUE,
  created_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(store_id, fuel_type_id, effective_date)
);

-- Fuel deliveries
CREATE TABLE IF NOT EXISTS fuel_deliveries (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  tank_id UUID REFERENCES fuel_tanks(id) ON DELETE CASCADE,
  delivery_date TIMESTAMP WITH TIME ZONE NOT NULL,
  gallons_delivered DECIMAL(10,2) NOT NULL,
  cost_per_gallon DECIMAL(6,3),
  total_cost DECIMAL(10,2),
  supplier_name TEXT,
  delivery_ticket_number TEXT,
  driver_name TEXT,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Fuel sales transactions
CREATE TABLE IF NOT EXISTS fuel_sales (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  pump_id UUID REFERENCES fuel_pumps(id) ON DELETE SET NULL,
  fuel_type_id UUID REFERENCES fuel_types(id) ON DELETE CASCADE,
  transaction_date TIMESTAMP WITH TIME ZONE NOT NULL,
  gallons_sold DECIMAL(10,3) NOT NULL,
  price_per_gallon DECIMAL(6,3) NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL,
  payment_method TEXT CHECK (payment_method IN ('cash', 'credit', 'debit', 'fleet_card', 'other')),
  receipt_number TEXT,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- EMPLOYEE MANAGEMENT
-- ============================================================================

CREATE TABLE IF NOT EXISTS employees (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE, -- Store owner/manager
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  employee_code TEXT, -- Employee ID number
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  email TEXT,
  phone TEXT,
  position TEXT, -- Manager, Cashier, Attendant, etc.
  hire_date DATE,
  is_active BOOLEAN DEFAULT TRUE,
  hourly_rate DECIMAL(8,2),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(store_id, employee_code)
);

-- Employee shifts
CREATE TABLE IF NOT EXISTS employee_shifts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  employee_id UUID REFERENCES employees(id) ON DELETE CASCADE,
  shift_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME,
  hours_worked DECIMAL(4,2),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- TRANSACTIONS & SALES
-- ============================================================================

-- Sales transactions (retail items)
CREATE TABLE IF NOT EXISTS sales_transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  transaction_number TEXT NOT NULL,
  transaction_date TIMESTAMP WITH TIME ZONE NOT NULL,
  employee_id UUID REFERENCES employees(id) ON DELETE SET NULL,
  subtotal DECIMAL(10,2) NOT NULL,
  tax_amount DECIMAL(10,2) DEFAULT 0,
  discount_amount DECIMAL(10,2) DEFAULT 0,
  total_amount DECIMAL(10,2) NOT NULL,
  payment_method TEXT CHECK (payment_method IN ('cash', 'credit', 'debit', 'check', 'other')),
  payment_reference TEXT, -- Check number, card last 4, etc.
  customer_email TEXT,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, transaction_number)
);

-- Sales transaction line items
CREATE TABLE IF NOT EXISTS sales_transaction_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  transaction_id UUID REFERENCES sales_transactions(id) ON DELETE CASCADE,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE SET NULL,
  sku TEXT NOT NULL,
  item_name TEXT NOT NULL,
  quantity INTEGER NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  discount_amount DECIMAL(10,2) DEFAULT 0,
  tax_amount DECIMAL(10,2) DEFAULT 0,
  line_total DECIMAL(10,2) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- STOCK MANAGEMENT
-- ============================================================================

-- Stock adjustments (manual corrections, damage, theft, etc.)
CREATE TABLE IF NOT EXISTS stock_adjustments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE CASCADE,
  adjustment_type TEXT NOT NULL CHECK (adjustment_type IN ('increase', 'decrease', 'correction')),
  quantity INTEGER NOT NULL,
  reason TEXT NOT NULL CHECK (reason IN ('damage', 'theft', 'expired', 'correction', 'return', 'found', 'other')),
  notes TEXT,
  employee_id UUID REFERENCES employees(id) ON DELETE SET NULL,
  adjustment_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Stock transfers between stores
CREATE TABLE IF NOT EXISTS stock_transfers (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  from_store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  to_store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  transfer_number TEXT NOT NULL,
  transfer_date TIMESTAMP WITH TIME ZONE NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'in_transit', 'received', 'cancelled')),
  notes TEXT,
  created_by UUID REFERENCES auth.users(id),
  received_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, transfer_number)
);

-- Stock transfer line items
CREATE TABLE IF NOT EXISTS stock_transfer_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  transfer_id UUID REFERENCES stock_transfers(id) ON DELETE CASCADE,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE CASCADE,
  sku TEXT NOT NULL,
  item_name TEXT NOT NULL,
  quantity INTEGER NOT NULL,
  quantity_received INTEGER DEFAULT 0,
  unit_cost DECIMAL(10,2),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- PRICING & PROMOTIONS
-- ============================================================================

-- Price history (track price changes)
CREATE TABLE IF NOT EXISTS price_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE CASCADE,
  old_price DECIMAL(10,2),
  new_price DECIMAL(10,2) NOT NULL,
  effective_date TIMESTAMP WITH TIME ZONE NOT NULL,
  reason TEXT,
  changed_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Discounts and promotions
CREATE TABLE IF NOT EXISTS discounts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT,
  discount_type TEXT NOT NULL CHECK (discount_type IN ('percentage', 'fixed_amount', 'buy_x_get_y')),
  discount_value DECIMAL(10,2), -- Percentage or fixed amount
  applicable_to TEXT CHECK (applicable_to IN ('all', 'category', 'product', 'fuel')),
  category_id UUID REFERENCES product_categories(id) ON DELETE SET NULL,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE SET NULL,
  fuel_type_id UUID REFERENCES fuel_types(id) ON DELETE SET NULL,
  start_date TIMESTAMP WITH TIME ZONE NOT NULL,
  end_date TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT TRUE,
  min_purchase_amount DECIMAL(10,2),
  max_discount_amount DECIMAL(10,2),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- TAX CONFIGURATION
-- ============================================================================

CREATE TABLE IF NOT EXISTS tax_rates (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  name TEXT NOT NULL, -- State Tax, Local Tax, etc.
  rate DECIMAL(5,4) NOT NULL, -- e.g., 0.0825 for 8.25%
  applies_to TEXT DEFAULT 'all' CHECK (applies_to IN ('all', 'category', 'product', 'fuel')),
  category_id UUID REFERENCES product_categories(id) ON DELETE SET NULL,
  is_active BOOLEAN DEFAULT TRUE,
  effective_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- ENHANCED SUPPLIERS
-- ============================================================================

-- Add columns to suppliers table
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS account_number TEXT;
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS payment_terms TEXT; -- Net 30, COD, etc.
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS tax_id TEXT;
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS website TEXT;
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS notes TEXT;
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;
ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS supplier_type TEXT DEFAULT 'general' 
  CHECK (supplier_type IN ('general', 'fuel', 'food', 'beverage', 'tobacco', 'other'));

-- ============================================================================
-- ENHANCED PURCHASE ORDERS
-- ============================================================================

-- Add columns to purchase_orders
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS store_id UUID REFERENCES stores(id) ON DELETE SET NULL;
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS expected_delivery_date DATE;
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS received_date DATE;
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS notes TEXT;
ALTER TABLE purchase_orders ADD COLUMN IF NOT EXISTS created_by UUID REFERENCES auth.users(id);

-- ============================================================================
-- INVENTORY ALERTS & NOTIFICATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS inventory_alerts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  inventory_item_id UUID REFERENCES inventory_items(id) ON DELETE CASCADE,
  alert_type TEXT NOT NULL CHECK (alert_type IN ('low_stock', 'out_of_stock', 'overstock', 'expiring_soon', 'expired')),
  severity TEXT NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  resolved BOOLEAN DEFAULT FALSE,
  resolved_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Fuel tank alerts
CREATE TABLE IF NOT EXISTS fuel_tank_alerts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  tank_id UUID REFERENCES fuel_tanks(id) ON DELETE CASCADE,
  alert_type TEXT NOT NULL CHECK (alert_type IN ('low_level', 'critical_level', 'leak_detected', 'maintenance_due')),
  severity TEXT NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  message TEXT NOT NULL,
  current_level_gallons DECIMAL(10,2),
  is_read BOOLEAN DEFAULT FALSE,
  resolved BOOLEAN DEFAULT FALSE,
  resolved_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================================
-- REPORTS & ANALYTICS
-- ============================================================================

-- Daily sales summaries (for performance)
CREATE TABLE IF NOT EXISTS daily_sales_summaries (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  store_id UUID REFERENCES stores(id) ON DELETE CASCADE,
  summary_date DATE NOT NULL,
  total_transactions INTEGER DEFAULT 0,
  total_retail_sales DECIMAL(10,2) DEFAULT 0,
  total_fuel_sales DECIMAL(10,2) DEFAULT 0,
  total_sales DECIMAL(10,2) DEFAULT 0,
  total_tax DECIMAL(10,2) DEFAULT 0,
  total_discounts DECIMAL(10,2) DEFAULT 0,
  gallons_sold DECIMAL(10,2) DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, store_id, summary_date)
);

-- ============================================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================================

-- Product categories
CREATE INDEX IF NOT EXISTS idx_product_categories_user_id ON product_categories(user_id);
CREATE INDEX IF NOT EXISTS idx_product_categories_parent_id ON product_categories(parent_id);

-- Inventory items
CREATE INDEX IF NOT EXISTS idx_inventory_items_store_id ON inventory_items(store_id);
CREATE INDEX IF NOT EXISTS idx_inventory_items_category_id ON inventory_items(category_id);
CREATE INDEX IF NOT EXISTS idx_inventory_items_barcode ON inventory_items(barcode);
CREATE INDEX IF NOT EXISTS idx_inventory_items_active ON inventory_items(user_id, is_active);

-- Fuel management
CREATE INDEX IF NOT EXISTS idx_fuel_types_store_id ON fuel_types(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_tanks_store_id ON fuel_tanks(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_tanks_fuel_type ON fuel_tanks(fuel_type_id);
CREATE INDEX IF NOT EXISTS idx_fuel_pumps_store_id ON fuel_pumps(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_pricing_store_id ON fuel_pricing(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_pricing_active ON fuel_pricing(store_id, is_active, effective_date);
CREATE INDEX IF NOT EXISTS idx_fuel_deliveries_store_id ON fuel_deliveries(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_deliveries_date ON fuel_deliveries(delivery_date);
CREATE INDEX IF NOT EXISTS idx_fuel_sales_store_id ON fuel_sales(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_sales_date ON fuel_sales(transaction_date);

-- Employees
CREATE INDEX IF NOT EXISTS idx_employees_store_id ON employees(store_id);
CREATE INDEX IF NOT EXISTS idx_employee_shifts_store_id ON employee_shifts(store_id);
CREATE INDEX IF NOT EXISTS idx_employee_shifts_date ON employee_shifts(shift_date);

-- Transactions
CREATE INDEX IF NOT EXISTS idx_sales_transactions_store_id ON sales_transactions(store_id);
CREATE INDEX IF NOT EXISTS idx_sales_transactions_date ON sales_transactions(transaction_date);
CREATE INDEX IF NOT EXISTS idx_sales_transactions_number ON sales_transactions(transaction_number);
CREATE INDEX IF NOT EXISTS idx_sales_transaction_items_transaction ON sales_transaction_items(transaction_id);

-- Stock management
CREATE INDEX IF NOT EXISTS idx_stock_adjustments_store_id ON stock_adjustments(store_id);
CREATE INDEX IF NOT EXISTS idx_stock_adjustments_date ON stock_adjustments(adjustment_date);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_from_store ON stock_transfers(from_store_id);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_to_store ON stock_transfers(to_store_id);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_status ON stock_transfers(status);

-- Pricing
CREATE INDEX IF NOT EXISTS idx_price_history_item_id ON price_history(inventory_item_id);
CREATE INDEX IF NOT EXISTS idx_discounts_store_id ON discounts(store_id);
CREATE INDEX IF NOT EXISTS idx_discounts_active ON discounts(store_id, is_active, start_date, end_date);

-- Tax
CREATE INDEX IF NOT EXISTS idx_tax_rates_store_id ON tax_rates(store_id);
CREATE INDEX IF NOT EXISTS idx_tax_rates_active ON tax_rates(store_id, is_active);

-- Alerts
CREATE INDEX IF NOT EXISTS idx_inventory_alerts_store_id ON inventory_alerts(store_id);
CREATE INDEX IF NOT EXISTS idx_inventory_alerts_unread ON inventory_alerts(user_id, is_read, resolved);
CREATE INDEX IF NOT EXISTS idx_fuel_tank_alerts_store_id ON fuel_tank_alerts(store_id);
CREATE INDEX IF NOT EXISTS idx_fuel_tank_alerts_unread ON fuel_tank_alerts(user_id, is_read, resolved);

-- Reports
CREATE INDEX IF NOT EXISTS idx_daily_sales_summaries_store_date ON daily_sales_summaries(store_id, summary_date);

-- Full-text search indexes
CREATE INDEX IF NOT EXISTS idx_inventory_items_name_trgm ON inventory_items USING gin(name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_inventory_items_sku_trgm ON inventory_items USING gin(sku gin_trgm_ops);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all new tables
ALTER TABLE product_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_tanks ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_pumps ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_pricing ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_deliveries ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_sales ENABLE ROW LEVEL SECURITY;
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE employee_shifts ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales_transaction_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_adjustments ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_transfers ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_transfer_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE price_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE discounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE tax_rates ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_tank_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_sales_summaries ENABLE ROW LEVEL SECURITY;

-- RLS Policies - Users can only access their own data
CREATE POLICY "Users can manage their own product_categories" ON product_categories
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_types" ON fuel_types
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_tanks" ON fuel_tanks
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_pumps" ON fuel_pumps
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_pricing" ON fuel_pricing
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_deliveries" ON fuel_deliveries
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_sales" ON fuel_sales
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own employees" ON employees
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own employee_shifts" ON employee_shifts
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own sales_transactions" ON sales_transactions
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage sales_transaction_items for their transactions" ON sales_transaction_items
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM sales_transactions 
      WHERE sales_transactions.id = sales_transaction_items.transaction_id 
      AND sales_transactions.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can manage their own stock_adjustments" ON stock_adjustments
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own stock_transfers" ON stock_transfers
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage stock_transfer_items for their transfers" ON stock_transfer_items
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM stock_transfers 
      WHERE stock_transfers.id = stock_transfer_items.transfer_id 
      AND stock_transfers.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can manage their own price_history" ON price_history
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own discounts" ON discounts
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own tax_rates" ON tax_rates
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own inventory_alerts" ON inventory_alerts
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own fuel_tank_alerts" ON fuel_tank_alerts
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own daily_sales_summaries" ON daily_sales_summaries
  FOR ALL USING (auth.uid() = user_id);

-- ============================================================================
-- TRIGGERS FOR UPDATED_AT
-- ============================================================================

-- Add updated_at triggers to new tables
CREATE TRIGGER update_product_categories_updated_at BEFORE UPDATE ON product_categories
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_fuel_types_updated_at BEFORE UPDATE ON fuel_types
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_fuel_tanks_updated_at BEFORE UPDATE ON fuel_tanks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_fuel_pumps_updated_at BEFORE UPDATE ON fuel_pumps
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_fuel_deliveries_updated_at BEFORE UPDATE ON fuel_deliveries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employees_updated_at BEFORE UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employee_shifts_updated_at BEFORE UPDATE ON employee_shifts
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_stock_transfers_updated_at BEFORE UPDATE ON stock_transfers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_discounts_updated_at BEFORE UPDATE ON discounts
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tax_rates_updated_at BEFORE UPDATE ON tax_rates
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_daily_sales_summaries_updated_at BEFORE UPDATE ON daily_sales_summaries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- FUNCTIONS FOR AUTOMATED OPERATIONS
-- ============================================================================

-- Function to update inventory stock after sale
CREATE OR REPLACE FUNCTION update_inventory_after_sale()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE inventory_items
    SET current_stock = current_stock - NEW.quantity,
        updated_at = NOW()
    WHERE id = NEW.inventory_item_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to update inventory when sales transaction item is created
CREATE TRIGGER update_inventory_on_sale
    AFTER INSERT ON sales_transaction_items
    FOR EACH ROW
    WHEN (NEW.inventory_item_id IS NOT NULL)
    EXECUTE FUNCTION update_inventory_after_sale();

-- Function to update fuel tank level after delivery
CREATE OR REPLACE FUNCTION update_tank_level_after_delivery()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE fuel_tanks
    SET current_level_gallons = current_level_gallons + NEW.gallons_delivered,
        last_delivery_date = NEW.delivery_date,
        updated_at = NOW()
    WHERE id = NEW.tank_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to update tank level when delivery is recorded
CREATE TRIGGER update_tank_on_delivery
    AFTER INSERT ON fuel_deliveries
    FOR EACH ROW
    EXECUTE FUNCTION update_tank_level_after_delivery();

-- Function to check and create low stock alerts
CREATE OR REPLACE FUNCTION check_low_stock_alerts()
RETURNS TRIGGER AS $$
BEGIN
    -- Check if stock is below reorder point
    IF NEW.current_stock <= NEW.reorder_point AND NEW.current_stock > 0 THEN
        INSERT INTO inventory_alerts (user_id, store_id, inventory_item_id, alert_type, severity, message)
        VALUES (
            NEW.user_id,
            NEW.store_id,
            NEW.id,
            'low_stock',
            CASE 
                WHEN NEW.current_stock = 0 THEN 'critical'
                WHEN NEW.current_stock <= (NEW.reorder_point * 0.5) THEN 'high'
                ELSE 'medium'
            END,
            'Low stock alert: ' || NEW.name || ' has ' || NEW.current_stock || ' units remaining (reorder point: ' || NEW.reorder_point || ')'
        )
        ON CONFLICT DO NOTHING;
    END IF;
    
    -- Check if out of stock
    IF NEW.current_stock = 0 THEN
        INSERT INTO inventory_alerts (user_id, store_id, inventory_item_id, alert_type, severity, message)
        VALUES (
            NEW.user_id,
            NEW.store_id,
            NEW.id,
            'out_of_stock',
            'critical',
            'Out of stock: ' || NEW.name || ' has 0 units'
        )
        ON CONFLICT DO NOTHING;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to check stock levels
CREATE TRIGGER check_stock_levels
    AFTER UPDATE OF current_stock ON inventory_items
    FOR EACH ROW
    WHEN (OLD.current_stock IS DISTINCT FROM NEW.current_stock)
    EXECUTE FUNCTION check_low_stock_alerts();

-- Function to check fuel tank levels
CREATE OR REPLACE FUNCTION check_fuel_tank_levels()
RETURNS TRIGGER AS $$
BEGIN
    -- Check low level threshold
    IF NEW.current_level_gallons <= NEW.low_level_threshold AND NEW.current_level_gallons > NEW.critical_level_threshold THEN
        INSERT INTO fuel_tank_alerts (user_id, store_id, tank_id, alert_type, severity, message, current_level_gallons)
        VALUES (
            NEW.user_id,
            NEW.store_id,
            NEW.id,
            'low_level',
            'medium',
            'Low fuel level in ' || NEW.tank_number || ': ' || NEW.current_level_gallons || ' gallons remaining',
            NEW.current_level_gallons
        )
        ON CONFLICT DO NOTHING;
    END IF;
    
    -- Check critical level
    IF NEW.current_level_gallons <= NEW.critical_level_threshold THEN
        INSERT INTO fuel_tank_alerts (user_id, store_id, tank_id, alert_type, severity, message, current_level_gallons)
        VALUES (
            NEW.user_id,
            NEW.store_id,
            NEW.id,
            'critical_level',
            'critical',
            'CRITICAL: Fuel tank ' || NEW.tank_number || ' is critically low: ' || NEW.current_level_gallons || ' gallons remaining',
            NEW.current_level_gallons
        )
        ON CONFLICT DO NOTHING;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to check fuel tank levels
CREATE TRIGGER check_tank_levels
    AFTER UPDATE OF current_level_gallons ON fuel_tanks
    FOR EACH ROW
    WHEN (OLD.current_level_gallons IS DISTINCT FROM NEW.current_level_gallons)
    EXECUTE FUNCTION check_fuel_tank_levels();

-- ============================================================================
-- VIEWS FOR COMMON QUERIES
-- ============================================================================

-- View for current inventory with category and store info
CREATE OR REPLACE VIEW v_current_inventory AS
SELECT 
    i.id,
    i.user_id,
    i.store_id,
    s.name AS store_name,
    i.sku,
    i.name,
    i.category_id,
    pc.name AS category_name,
    i.current_stock,
    i.reorder_point,
    i.unit_cost,
    i.selling_price,
    i.supplier_id,
    sup.name AS supplier_name,
    i.is_active,
    CASE 
        WHEN i.current_stock = 0 THEN 'out_of_stock'
        WHEN i.current_stock <= i.reorder_point THEN 'low_stock'
        ELSE 'in_stock'
    END AS stock_status
FROM inventory_items i
LEFT JOIN stores s ON i.store_id = s.id
LEFT JOIN product_categories pc ON i.category_id = pc.id
LEFT JOIN suppliers sup ON i.supplier_id = sup.id;

-- View for fuel tank status
CREATE OR REPLACE VIEW v_fuel_tank_status AS
SELECT 
    t.id,
    t.user_id,
    t.store_id,
    s.name AS store_name,
    t.tank_number,
    ft.name AS fuel_type,
    t.capacity_gallons,
    t.current_level_gallons,
    ROUND((t.current_level_gallons / t.capacity_gallons * 100)::numeric, 2) AS fill_percentage,
    t.low_level_threshold,
    t.critical_level_threshold,
    CASE 
        WHEN t.current_level_gallons <= t.critical_level_threshold THEN 'critical'
        WHEN t.current_level_gallons <= t.low_level_threshold THEN 'low'
        ELSE 'ok'
    END AS status
FROM fuel_tanks t
JOIN stores s ON t.store_id = s.id
JOIN fuel_types ft ON t.fuel_type_id = ft.id
WHERE t.is_active = TRUE;

-- View for current fuel pricing
CREATE OR REPLACE VIEW v_current_fuel_pricing AS
SELECT DISTINCT ON (fp.store_id, fp.fuel_type_id)
    fp.id,
    fp.store_id,
    s.name AS store_name,
    fp.fuel_type_id,
    ft.name AS fuel_type,
    fp.price_per_gallon,
    fp.effective_date,
    fp.is_active
FROM fuel_pricing fp
JOIN stores s ON fp.store_id = s.id
JOIN fuel_types ft ON fp.fuel_type_id = ft.id
WHERE fp.is_active = TRUE
    AND (fp.expires_at IS NULL OR fp.expires_at > NOW())
ORDER BY fp.store_id, fp.fuel_type_id, fp.effective_date DESC;

-- ============================================================================
-- COMMENTS FOR DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE stores IS 'Store locations - supports retail stores, gas stations, and hybrid locations';
COMMENT ON TABLE product_categories IS 'Product categorization with hierarchical support (parent/child categories)';
COMMENT ON TABLE fuel_types IS 'Fuel types available at gas stations (Regular, Premium, Diesel, etc.)';
COMMENT ON TABLE fuel_tanks IS 'Underground fuel storage tanks with capacity and level tracking';
COMMENT ON TABLE fuel_pumps IS 'Fuel pumps connected to tanks';
COMMENT ON TABLE fuel_pricing IS 'Historical and current fuel pricing with effective dates';
COMMENT ON TABLE fuel_deliveries IS 'Fuel delivery records for tank refills';
COMMENT ON TABLE fuel_sales IS 'Individual fuel sale transactions';
COMMENT ON TABLE employees IS 'Employee/staff management';
COMMENT ON TABLE sales_transactions IS 'Retail sales transactions';
COMMENT ON TABLE stock_adjustments IS 'Manual stock corrections (damage, theft, found items, etc.)';
COMMENT ON TABLE stock_transfers IS 'Inter-store inventory transfers';
COMMENT ON TABLE price_history IS 'Price change history for audit trail';
COMMENT ON TABLE discounts IS 'Promotions and discounts';
COMMENT ON TABLE tax_rates IS 'Tax configuration per store/category';
COMMENT ON TABLE inventory_alerts IS 'Automated alerts for low stock, out of stock, etc.';
COMMENT ON TABLE fuel_tank_alerts IS 'Automated alerts for fuel tank levels';
COMMENT ON TABLE daily_sales_summaries IS 'Daily aggregated sales data for reporting';

