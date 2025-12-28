-- ============================================================================
-- Database Setup Verification Script
-- Run this after migrations to verify everything is set up correctly
-- ============================================================================

-- Check if all tables exist
SELECT 
    'Tables Check' AS check_type,
    COUNT(*) AS count,
    CASE 
        WHEN COUNT(*) >= 30 THEN '✅ PASS'
        ELSE '❌ FAIL - Missing tables'
    END AS status
FROM information_schema.tables 
WHERE table_schema = 'public' 
    AND table_type = 'BASE TABLE'
    AND table_name IN (
        'stores', 'suppliers', 'inventory_items', 'sales_data', 'forecasts',
        'cleanup_issues', 'purchase_orders', 'purchase_order_items',
        'user_profiles', 'product_categories', 'fuel_types', 'fuel_tanks',
        'fuel_pumps', 'fuel_pricing', 'fuel_deliveries', 'fuel_sales',
        'employees', 'employee_shifts', 'sales_transactions',
        'sales_transaction_items', 'stock_adjustments', 'stock_transfers',
        'stock_transfer_items', 'price_history', 'discounts', 'tax_rates',
        'inventory_alerts', 'fuel_tank_alerts', 'daily_sales_summaries'
    );

-- Check if RLS is enabled on all tables
SELECT 
    'RLS Check' AS check_type,
    COUNT(*) AS tables_with_rls,
    CASE 
        WHEN COUNT(*) >= 30 THEN '✅ PASS'
        ELSE '❌ FAIL - Some tables missing RLS'
    END AS status
FROM pg_tables t
JOIN pg_class c ON c.relname = t.tablename
WHERE t.schemaname = 'public'
    AND c.relrowsecurity = TRUE;

-- Check if indexes exist
SELECT 
    'Indexes Check' AS check_type,
    COUNT(*) AS index_count,
    CASE 
        WHEN COUNT(*) >= 50 THEN '✅ PASS'
        ELSE '⚠️ WARNING - Some indexes may be missing'
    END AS status
FROM pg_indexes 
WHERE schemaname = 'public';

-- Check if functions exist
SELECT 
    'Functions Check' AS check_type,
    COUNT(*) AS function_count,
    CASE 
        WHEN COUNT(*) >= 5 THEN '✅ PASS'
        ELSE '❌ FAIL - Missing functions'
    END AS status
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
    AND p.proname IN (
        'update_updated_at_column',
        'update_inventory_after_sale',
        'update_tank_level_after_delivery',
        'check_low_stock_alerts',
        'check_fuel_tank_levels'
    );

-- Check if triggers exist
SELECT 
    'Triggers Check' AS check_type,
    COUNT(*) AS trigger_count,
    CASE 
        WHEN COUNT(*) >= 10 THEN '✅ PASS'
        ELSE '⚠️ WARNING - Some triggers may be missing'
    END AS status
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'public'
    AND t.tgname NOT LIKE 'RI_%'; -- Exclude foreign key triggers

-- Check if views exist
SELECT 
    'Views Check' AS check_type,
    COUNT(*) AS view_count,
    CASE 
        WHEN COUNT(*) >= 3 THEN '✅ PASS'
        ELSE '❌ FAIL - Missing views'
    END AS status
FROM information_schema.views 
WHERE table_schema = 'public'
    AND table_name IN (
        'v_current_inventory',
        'v_fuel_tank_status',
        'v_current_fuel_pricing'
    );

-- Check extensions
SELECT 
    'Extensions Check' AS check_type,
    string_agg(extname, ', ') AS extensions,
    CASE 
        WHEN COUNT(*) >= 2 THEN '✅ PASS'
        ELSE '⚠️ WARNING - Some extensions may be missing'
    END AS status
FROM pg_extension 
WHERE extname IN ('uuid-ossp', 'pg_trgm');

-- Summary
SELECT 
    '=== SETUP VERIFICATION SUMMARY ===' AS summary,
    'Run all checks above to verify your database setup' AS instructions,
    'If all checks show ✅ PASS, your database is ready!' AS next_steps;

