# Database Migration Guide
## Smart Inventory Forecasting - Supabase Setup

### Quick Start

1. **Create Supabase Project**
   - Go to https://supabase.com
   - Create a new project
   - Note your project URL and anon key

2. **Run Migrations in Order**
   ```sql
   -- In Supabase SQL Editor, run these in order:
   001_initial_schema.sql
   002_add_user_profiles.sql
   003_comprehensive_retail_gas_station_schema.sql
   ```

3. **Verify Tables**
   - Check that all tables are created
   - Verify RLS policies are enabled
   - Test with a sample user

---

## Migration Files

### 001_initial_schema.sql
**Purpose**: Base schema for inventory management
**Tables Created**:
- stores
- suppliers
- pos_connections
- inventory_items
- sales_data
- forecasts
- cleanup_issues
- purchase_orders
- purchase_order_items

**Dependencies**: None (first migration)

---

### 002_add_user_profiles.sql
**Purpose**: User profile management
**Tables Created**:
- user_profiles

**Dependencies**: Requires 001_initial_schema.sql

---

### 003_comprehensive_retail_gas_station_schema.sql
**Purpose**: Enhanced features for retail and gas stations
**Tables Created**:
- product_categories
- fuel_types
- fuel_tanks
- fuel_pumps
- fuel_pricing
- fuel_deliveries
- fuel_sales
- employees
- employee_shifts
- sales_transactions
- sales_transaction_items
- stock_adjustments
- stock_transfers
- stock_transfer_items
- price_history
- discounts
- tax_rates
- inventory_alerts
- fuel_tank_alerts
- daily_sales_summaries

**Columns Added**:
- Enhanced stores table (store_type, location details, tax_rate)
- Enhanced inventory_items (categories, barcodes, reorder points, pricing)
- Enhanced suppliers (payment terms, supplier types)
- Enhanced purchase_orders (store_id, delivery dates)

**Dependencies**: Requires 001_initial_schema.sql and 002_add_user_profiles.sql

---

## Running Migrations in Supabase

### Method 1: SQL Editor (Recommended for Development)

1. Open Supabase Dashboard
2. Go to SQL Editor
3. Copy and paste each migration file content
4. Run each migration in order
5. Check for errors

### Method 2: Supabase CLI (Recommended for Production)

```bash
# Install Supabase CLI
npm install -g supabase

# Login
supabase login

# Link your project
supabase link --project-ref your-project-ref

# Run migrations
supabase db push
```

### Method 3: Direct SQL Execution

```bash
# Using psql
psql -h your-project.supabase.co -U postgres -d postgres -f 001_initial_schema.sql
psql -h your-project.supabase.co -U postgres -d postgres -f 002_add_user_profiles.sql
psql -h your-project.supabase.co -U postgres -d postgres -f 003_comprehensive_retail_gas_station_schema.sql
```

---

## Verification Checklist

After running migrations, verify:

- [ ] All tables created (check in Supabase Table Editor)
- [ ] RLS policies enabled (check in Supabase Authentication > Policies)
- [ ] Indexes created (check in Supabase SQL Editor: `\di` in psql`)
- [ ] Triggers created (check in Supabase Database > Functions)
- [ ] Views created (check in Supabase SQL Editor)
- [ ] Test user can insert data
- [ ] RLS prevents cross-user data access

---

## Testing the Schema

### Test 1: Create a Store
```sql
INSERT INTO stores (user_id, name, store_type, address, tax_rate)
VALUES (auth.uid(), 'Test Store', 'retail', '123 Test St', 0.0825);
```

### Test 2: Create Inventory Item
```sql
INSERT INTO inventory_items (user_id, sku, name, current_stock, reorder_point)
VALUES (auth.uid(), 'TEST-001', 'Test Product', 100, 20);
```

### Test 3: Verify RLS
```sql
-- Should only return your own stores
SELECT * FROM stores;
```

---

## Troubleshooting

### Error: "relation already exists"
- Table was already created
- Either drop the table or skip that CREATE TABLE statement
- Check existing tables: `SELECT tablename FROM pg_tables WHERE schemaname = 'public';`

### Error: "permission denied"
- Check RLS policies are created
- Verify you're authenticated: `SELECT auth.uid();`
- Check user has proper permissions

### Error: "function does not exist"
- Ensure `update_updated_at_column()` function exists
- Run the function creation from 001_initial_schema.sql

### Missing Indexes
- Check indexes: `SELECT indexname FROM pg_indexes WHERE schemaname = 'public';`
- Re-run index creation statements

---

## Rollback (If Needed)

To rollback a migration:

```sql
-- Drop tables in reverse order
DROP TABLE IF EXISTS daily_sales_summaries CASCADE;
DROP TABLE IF EXISTS fuel_tank_alerts CASCADE;
DROP TABLE IF EXISTS inventory_alerts CASCADE;
-- ... continue for all tables in 003
-- Then drop tables from 002
DROP TABLE IF EXISTS user_profiles CASCADE;
-- Then drop tables from 001
DROP TABLE IF EXISTS purchase_order_items CASCADE;
DROP TABLE IF EXISTS purchase_orders CASCADE;
-- ... continue for all tables
```

**Warning**: This will delete all data. Only use in development.

---

## Production Deployment

1. **Backup First**
   ```sql
   -- Export schema
   pg_dump -h your-project.supabase.co -U postgres -d postgres --schema-only > schema_backup.sql
   ```

2. **Test in Staging**
   - Run migrations on staging environment first
   - Test all functionality
   - Verify data integrity

3. **Deploy to Production**
   - Run migrations during maintenance window
   - Monitor for errors
   - Verify application functionality

4. **Post-Deployment**
   - Check application logs
   - Monitor database performance
   - Verify RLS policies working

---

## Support

For issues:
1. Check Supabase logs in Dashboard
2. Review PostgreSQL error messages
3. Verify migration order
4. Check RLS policies

