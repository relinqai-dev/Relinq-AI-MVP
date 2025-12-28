# Database Design Documentation
## Smart Inventory Forecasting - Retail Stores & Gas Stations

### Overview
This database schema supports comprehensive inventory management for retail stores and gas stations, including multi-store operations, fuel management, employee tracking, sales transactions, and automated forecasting.

---

## Database Architecture

### Core Principles
1. **Multi-Store Support**: All inventory and transactions are store-specific
2. **User Isolation**: Row Level Security (RLS) ensures users only see their own data
3. **Audit Trail**: Timestamps and change tracking on all critical tables
4. **Automated Alerts**: Triggers automatically create alerts for low stock, fuel levels, etc.
5. **Performance**: Comprehensive indexing for fast queries

---

## Table Categories

### 1. Store Management
- **stores**: Store locations with type (retail, gas_station, convenience_store, hybrid)
- Enhanced with location details, tax rates, timezone, currency

### 2. Product Management
- **product_categories**: Hierarchical product categories (parent/child relationships)
- **inventory_items**: Enhanced with categories, barcodes, reorder points, pricing, locations

### 3. Fuel Management (Gas Station Specific)
- **fuel_types**: Fuel types (Regular, Premium, Diesel, E85, etc.)
- **fuel_tanks**: Underground storage tanks with capacity and current levels
- **fuel_pumps**: Pumps connected to tanks
- **fuel_pricing**: Historical and current pricing with effective dates
- **fuel_deliveries**: Delivery records for tank refills
- **fuel_sales**: Individual fuel sale transactions

### 4. Employee Management
- **employees**: Staff information with positions and rates
- **employee_shifts**: Shift tracking and hours worked

### 5. Sales & Transactions
- **sales_transactions**: Retail sales with payment methods
- **sales_transaction_items**: Line items for each transaction
- **daily_sales_summaries**: Aggregated daily sales for reporting

### 6. Stock Management
- **stock_adjustments**: Manual corrections (damage, theft, found items)
- **stock_transfers**: Inter-store inventory transfers
- **stock_transfer_items**: Line items for transfers

### 7. Pricing & Promotions
- **price_history**: Audit trail of price changes
- **discounts**: Promotions and discounts with date ranges

### 8. Tax Configuration
- **tax_rates**: Store and category-specific tax rates

### 9. Alerts & Notifications
- **inventory_alerts**: Automated alerts for stock issues
- **fuel_tank_alerts**: Automated alerts for fuel levels

### 10. Suppliers & Purchasing
- **suppliers**: Enhanced with payment terms, tax IDs, supplier types
- **purchase_orders**: Enhanced with store association
- **purchase_order_items**: PO line items

### 11. Forecasting & Analytics
- **forecasts**: AI-powered demand forecasts
- **sales_data**: Historical sales for forecasting
- **cleanup_issues**: Data quality issues

---

## Key Features

### Multi-Store Operations
- Each inventory item can be assigned to a specific store
- Stock transfers between stores
- Store-specific pricing and tax rates
- Store-specific fuel management

### Gas Station Features
- **Fuel Tank Management**: Track underground tank levels with alerts
- **Fuel Pricing**: Historical pricing with effective dates
- **Fuel Deliveries**: Record deliveries and auto-update tank levels
- **Fuel Sales**: Track individual fuel transactions
- **Pump Management**: Associate pumps with tanks and fuel types

### Automated Features
- **Stock Alerts**: Automatic alerts when stock falls below reorder point
- **Fuel Alerts**: Automatic alerts when fuel tanks are low
- **Inventory Updates**: Auto-update stock after sales
- **Tank Level Updates**: Auto-update tank levels after deliveries

### Reporting & Analytics
- Daily sales summaries
- Price history tracking
- Transaction history
- Fuel sales tracking
- Employee shift tracking

---

## Database Relationships

```
users (Supabase Auth)
  ├── stores (1:N)
  │   ├── inventory_items (1:N)
  │   ├── fuel_tanks (1:N)
  │   ├── fuel_pumps (1:N)
  │   ├── employees (1:N)
  │   ├── sales_transactions (1:N)
  │   └── tax_rates (1:N)
  │
  ├── suppliers (1:N)
  │   └── purchase_orders (1:N)
  │       └── purchase_order_items (1:N)
  │
  ├── product_categories (1:N, hierarchical)
  │   └── inventory_items (1:N)
  │
  └── forecasts (1:N)
      └── sales_data (1:N)

fuel_types (1:N)
  ├── fuel_tanks (1:N)
  ├── fuel_pumps (1:N)
  ├── fuel_pricing (1:N)
  └── fuel_sales (1:N)

fuel_tanks (1:N)
  ├── fuel_deliveries (1:N)
  └── fuel_tank_alerts (1:N)

inventory_items (1:N)
  ├── sales_transaction_items (1:N)
  ├── stock_adjustments (1:N)
  ├── stock_transfer_items (1:N)
  └── inventory_alerts (1:N)
```

---

## Indexes

### Performance Indexes
- User ID indexes on all user-scoped tables
- Store ID indexes for multi-store queries
- Date indexes for time-based queries
- SKU/Barcode indexes for product lookups
- Full-text search indexes on product names

### Composite Indexes
- (user_id, sku, store_id) for inventory lookups
- (store_id, fuel_type_id, effective_date) for fuel pricing
- (store_id, summary_date) for daily summaries

---

## Security (RLS Policies)

All tables have Row Level Security enabled:
- Users can only access their own data (user_id = auth.uid())
- Related tables (like transaction items) check parent ownership
- Prevents data leakage between different business accounts

---

## Triggers & Functions

### Automated Triggers
1. **update_inventory_after_sale**: Decrements stock when item is sold
2. **update_tank_level_after_delivery**: Updates tank level after fuel delivery
3. **check_low_stock_alerts**: Creates alerts when stock is low
4. **check_fuel_tank_levels**: Creates alerts when fuel is low
5. **update_updated_at_column**: Auto-updates updated_at timestamps

### Views
1. **v_current_inventory**: Current inventory with category and store info
2. **v_fuel_tank_status**: Fuel tank levels with status
3. **v_current_fuel_pricing**: Current active fuel prices

---

## Usage Examples

### Adding a New Store
```sql
INSERT INTO stores (user_id, name, store_type, address, city, state, zip_code, tax_rate)
VALUES (auth.uid(), 'Main Street Gas Station', 'hybrid', '123 Main St', 'City', 'ST', '12345', 0.0825);
```

### Adding Fuel Types
```sql
INSERT INTO fuel_types (user_id, store_id, name, octane_rating, color_code)
VALUES 
  (auth.uid(), 'store-uuid', 'Regular', 87, '#FF0000'),
  (auth.uid(), 'store-uuid', 'Premium', 93, '#0000FF'),
  (auth.uid(), 'store-uuid', 'Diesel', NULL, '#808080');
```

### Recording Fuel Delivery
```sql
INSERT INTO fuel_deliveries (user_id, store_id, tank_id, delivery_date, gallons_delivered, cost_per_gallon, supplier_name)
VALUES (auth.uid(), 'store-uuid', 'tank-uuid', NOW(), 5000.00, 2.50, 'Fuel Supplier Co');
-- Tank level automatically updated by trigger
```

### Recording a Sale
```sql
-- Create transaction
INSERT INTO sales_transactions (user_id, store_id, transaction_number, transaction_date, subtotal, tax_amount, total_amount, payment_method)
VALUES (auth.uid(), 'store-uuid', 'TXN-001', NOW(), 25.00, 2.06, 27.06, 'credit');

-- Add line items (stock automatically decremented)
INSERT INTO sales_transaction_items (transaction_id, inventory_item_id, sku, item_name, quantity, unit_price, line_total)
VALUES ('txn-uuid', 'item-uuid', 'SKU-001', 'Product Name', 2, 12.50, 25.00);
```

---

## Migration Order

1. Run `001_initial_schema.sql` - Base tables
2. Run `002_add_user_profiles.sql` - User profiles
3. Run `003_comprehensive_retail_gas_station_schema.sql` - Enhanced features

---

## Data Types Reference

- **UUID**: Primary keys and foreign keys
- **TEXT**: Names, descriptions, addresses
- **DECIMAL(10,2)**: Currency amounts, prices
- **DECIMAL(6,3)**: Fuel prices per gallon
- **DECIMAL(10,2)**: Gallons, quantities
- **INTEGER**: Stock quantities, counts
- **BOOLEAN**: Flags (is_active, resolved, etc.)
- **TIMESTAMP WITH TIME ZONE**: All date/time fields
- **DATE**: Date-only fields
- **JSONB**: Flexible data (credentials, metadata)

---

## Best Practices

1. **Always use store_id** when creating inventory items for multi-store operations
2. **Set reorder points** to enable automated alerts
3. **Use categories** for better organization and reporting
4. **Record fuel deliveries** immediately to keep tank levels accurate
5. **Use price_history** to track pricing changes over time
6. **Monitor alerts** regularly for proactive inventory management
7. **Use daily_sales_summaries** for performance reporting

---

## Support

For questions or issues with the database schema, refer to:
- Supabase documentation: https://supabase.com/docs
- PostgreSQL documentation: https://www.postgresql.org/docs/

