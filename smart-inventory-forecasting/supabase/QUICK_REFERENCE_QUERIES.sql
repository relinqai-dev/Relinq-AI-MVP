-- ============================================================================
-- Quick Reference: Common Database Queries
-- Smart Inventory Forecasting - Retail Stores & Gas Stations
-- ============================================================================
-- Useful queries for common operations
-- ============================================================================

-- ============================================================================
-- INVENTORY QUERIES
-- ============================================================================

-- Get all inventory items with low stock
SELECT 
    i.sku,
    i.name,
    i.current_stock,
    i.reorder_point,
    s.name AS store_name,
    sup.name AS supplier_name
FROM inventory_items i
LEFT JOIN stores s ON i.store_id = s.id
LEFT JOIN suppliers sup ON i.supplier_id = sup.id
WHERE i.user_id = auth.uid()
    AND i.current_stock <= i.reorder_point
    AND i.is_active = TRUE
ORDER BY i.current_stock ASC;

-- Get inventory by category
SELECT 
    pc.name AS category,
    COUNT(*) AS item_count,
    SUM(i.current_stock) AS total_stock,
    SUM(i.current_stock * i.unit_cost) AS total_value
FROM inventory_items i
LEFT JOIN product_categories pc ON i.category_id = pc.id
WHERE i.user_id = auth.uid()
    AND i.is_active = TRUE
GROUP BY pc.name
ORDER BY total_value DESC;

-- Get out of stock items
SELECT 
    i.sku,
    i.name,
    s.name AS store_name,
    sup.name AS supplier_name,
    sup.contact_email,
    i.reorder_quantity
FROM inventory_items i
LEFT JOIN stores s ON i.store_id = s.id
LEFT JOIN suppliers sup ON i.supplier_id = sup.id
WHERE i.user_id = auth.uid()
    AND i.current_stock = 0
    AND i.is_active = TRUE;

-- ============================================================================
-- FUEL MANAGEMENT QUERIES
-- ============================================================================

-- Get current fuel tank levels
SELECT 
    s.name AS store_name,
    t.tank_number,
    ft.name AS fuel_type,
    t.current_level_gallons,
    t.capacity_gallons,
    ROUND((t.current_level_gallons / t.capacity_gallons * 100)::numeric, 2) AS fill_percentage,
    CASE 
        WHEN t.current_level_gallons <= t.critical_level_threshold THEN 'CRITICAL'
        WHEN t.current_level_gallons <= t.low_level_threshold THEN 'LOW'
        ELSE 'OK'
    END AS status
FROM fuel_tanks t
JOIN stores s ON t.store_id = s.id
JOIN fuel_types ft ON t.fuel_type_id = ft.id
WHERE t.user_id = auth.uid()
    AND t.is_active = TRUE
ORDER BY status, fill_percentage ASC;

-- Get current fuel prices
SELECT 
    s.name AS store_name,
    ft.name AS fuel_type,
    fp.price_per_gallon,
    fp.effective_date
FROM fuel_pricing fp
JOIN stores s ON fp.store_id = s.id
JOIN fuel_types ft ON fp.fuel_type_id = ft.id
WHERE fp.user_id = auth.uid()
    AND fp.is_active = TRUE
    AND (fp.expires_at IS NULL OR fp.expires_at > NOW())
ORDER BY s.name, ft.name;

-- Get fuel sales for today
SELECT 
    s.name AS store_name,
    ft.name AS fuel_type,
    SUM(fs.gallons_sold) AS total_gallons,
    SUM(fs.total_amount) AS total_revenue,
    AVG(fs.price_per_gallon) AS avg_price
FROM fuel_sales fs
JOIN stores s ON fs.store_id = s.id
JOIN fuel_types ft ON fs.fuel_type_id = ft.id
WHERE fs.user_id = auth.uid()
    AND DATE(fs.transaction_date) = CURRENT_DATE
GROUP BY s.name, ft.name
ORDER BY total_revenue DESC;

-- Get recent fuel deliveries
SELECT 
    s.name AS store_name,
    t.tank_number,
    ft.name AS fuel_type,
    fd.delivery_date,
    fd.gallons_delivered,
    fd.cost_per_gallon,
    fd.total_cost,
    fd.supplier_name
FROM fuel_deliveries fd
JOIN stores s ON fd.store_id = s.id
JOIN fuel_tanks t ON fd.tank_id = t.id
JOIN fuel_types ft ON t.fuel_type_id = ft.id
WHERE fd.user_id = auth.uid()
ORDER BY fd.delivery_date DESC
LIMIT 10;

-- ============================================================================
-- SALES QUERIES
-- ============================================================================

-- Get today's sales summary
SELECT 
    s.name AS store_name,
    COUNT(DISTINCT st.id) AS transaction_count,
    SUM(st.total_amount) AS total_sales,
    SUM(st.tax_amount) AS total_tax,
    SUM(st.discount_amount) AS total_discounts
FROM sales_transactions st
JOIN stores s ON st.store_id = s.id
WHERE st.user_id = auth.uid()
    AND DATE(st.transaction_date) = CURRENT_DATE
GROUP BY s.name;

-- Get top selling items (last 7 days)
SELECT 
    sti.sku,
    sti.item_name,
    SUM(sti.quantity) AS total_sold,
    SUM(sti.line_total) AS total_revenue,
    AVG(sti.unit_price) AS avg_price
FROM sales_transaction_items sti
JOIN sales_transactions st ON sti.transaction_id = st.id
WHERE st.user_id = auth.uid()
    AND st.transaction_date >= CURRENT_DATE - INTERVAL '7 days'
GROUP BY sti.sku, sti.item_name
ORDER BY total_sold DESC
LIMIT 10;

-- Get sales by payment method
SELECT 
    st.payment_method,
    COUNT(*) AS transaction_count,
    SUM(st.total_amount) AS total_amount
FROM sales_transactions st
WHERE st.user_id = auth.uid()
    AND DATE(st.transaction_date) = CURRENT_DATE
GROUP BY st.payment_method
ORDER BY total_amount DESC;

-- ============================================================================
-- ALERTS QUERIES
-- ============================================================================

-- Get unread inventory alerts
SELECT 
    ia.alert_type,
    ia.severity,
    ia.message,
    i.name AS item_name,
    s.name AS store_name,
    ia.created_at
FROM inventory_alerts ia
JOIN inventory_items i ON ia.inventory_item_id = i.id
LEFT JOIN stores s ON ia.store_id = s.id
WHERE ia.user_id = auth.uid()
    AND ia.is_read = FALSE
    AND ia.resolved = FALSE
ORDER BY 
    CASE ia.severity
        WHEN 'critical' THEN 1
        WHEN 'high' THEN 2
        WHEN 'medium' THEN 3
        ELSE 4
    END,
    ia.created_at DESC;

-- Get unread fuel tank alerts
SELECT 
    fta.alert_type,
    fta.severity,
    fta.message,
    s.name AS store_name,
    t.tank_number,
    ft.name AS fuel_type,
    fta.current_level_gallons,
    fta.created_at
FROM fuel_tank_alerts fta
JOIN stores s ON fta.store_id = s.id
JOIN fuel_tanks t ON fta.tank_id = t.id
JOIN fuel_types ft ON t.fuel_type_id = ft.id
WHERE fta.user_id = auth.uid()
    AND fta.is_read = FALSE
    AND fta.resolved = FALSE
ORDER BY 
    CASE fta.severity
        WHEN 'critical' THEN 1
        WHEN 'high' THEN 2
        WHEN 'medium' THEN 3
        ELSE 4
    END,
    fta.created_at DESC;

-- ============================================================================
-- PURCHASE ORDER QUERIES
-- ============================================================================

-- Get pending purchase orders
SELECT 
    po.po_number,
    s.name AS store_name,
    sup.name AS supplier_name,
    po.total_amount,
    po.status,
    po.expected_delivery_date,
    COUNT(poi.id) AS item_count
FROM purchase_orders po
JOIN stores s ON po.store_id = s.id
JOIN suppliers sup ON po.supplier_id = sup.id
LEFT JOIN purchase_order_items poi ON po.id = poi.purchase_order_id
WHERE po.user_id = auth.uid()
    AND po.status IN ('draft', 'sent', 'confirmed')
GROUP BY po.id, po.po_number, s.name, sup.name, po.total_amount, po.status, po.expected_delivery_date
ORDER BY po.created_at DESC;

-- Get purchase orders by supplier
SELECT 
    sup.name AS supplier_name,
    COUNT(*) AS po_count,
    SUM(po.total_amount) AS total_amount,
    AVG(po.total_amount) AS avg_amount
FROM purchase_orders po
JOIN suppliers sup ON po.supplier_id = sup.id
WHERE po.user_id = auth.uid()
    AND po.created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY sup.name
ORDER BY total_amount DESC;

-- ============================================================================
-- EMPLOYEE QUERIES
-- ============================================================================

-- Get active employees by store
SELECT 
    s.name AS store_name,
    e.employee_code,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.position,
    e.hourly_rate,
    COUNT(es.id) AS shift_count_this_month
FROM employees e
JOIN stores s ON e.store_id = s.id
LEFT JOIN employee_shifts es ON e.id = es.employee_id 
    AND DATE_TRUNC('month', es.shift_date) = DATE_TRUNC('month', CURRENT_DATE)
WHERE e.user_id = auth.uid()
    AND e.is_active = TRUE
GROUP BY s.name, e.employee_code, e.first_name, e.last_name, e.position, e.hourly_rate
ORDER BY s.name, e.last_name;

-- Get employee hours for current week
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    s.name AS store_name,
    SUM(es.hours_worked) AS total_hours,
    COUNT(es.id) AS shift_count
FROM employee_shifts es
JOIN employees e ON es.employee_id = e.id
JOIN stores s ON es.store_id = s.id
WHERE es.user_id = auth.uid()
    AND es.shift_date >= DATE_TRUNC('week', CURRENT_DATE)
    AND es.shift_date < DATE_TRUNC('week', CURRENT_DATE) + INTERVAL '1 week'
GROUP BY e.first_name, e.last_name, s.name
ORDER BY total_hours DESC;

-- ============================================================================
-- REPORTING QUERIES
-- ============================================================================

-- Daily sales report
SELECT 
    dss.summary_date,
    s.name AS store_name,
    dss.total_transactions,
    dss.total_retail_sales,
    dss.total_fuel_sales,
    dss.total_sales,
    dss.total_tax,
    dss.gallons_sold
FROM daily_sales_summaries dss
JOIN stores s ON dss.store_id = s.id
WHERE dss.user_id = auth.uid()
    AND dss.summary_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY dss.summary_date DESC, s.name;

-- Inventory value by store
SELECT 
    s.name AS store_name,
    COUNT(i.id) AS item_count,
    SUM(i.current_stock) AS total_units,
    SUM(i.current_stock * i.unit_cost) AS total_value
FROM inventory_items i
JOIN stores s ON i.store_id = s.id
WHERE i.user_id = auth.uid()
    AND i.is_active = TRUE
GROUP BY s.name
ORDER BY total_value DESC;

-- Sales trend (last 30 days)
SELECT 
    DATE(st.transaction_date) AS sale_date,
    COUNT(DISTINCT st.id) AS transaction_count,
    SUM(st.total_amount) AS daily_sales
FROM sales_transactions st
WHERE st.user_id = auth.uid()
    AND st.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(st.transaction_date)
ORDER BY sale_date DESC;

-- ============================================================================
-- STOCK TRANSFER QUERIES
-- ============================================================================

-- Get pending stock transfers
SELECT 
    st.transfer_number,
    s1.name AS from_store,
    s2.name AS to_store,
    st.transfer_date,
    st.status,
    COUNT(sti.id) AS item_count
FROM stock_transfers st
JOIN stores s1 ON st.from_store_id = s1.id
JOIN stores s2 ON st.to_store_id = s2.id
LEFT JOIN stock_transfer_items sti ON st.id = sti.transfer_id
WHERE st.user_id = auth.uid()
    AND st.status IN ('pending', 'in_transit')
GROUP BY st.id, st.transfer_number, s1.name, s2.name, st.transfer_date, st.status
ORDER BY st.transfer_date DESC;

-- ============================================================================
-- DISCOUNT QUERIES
-- ============================================================================

-- Get active discounts
SELECT 
    d.name,
    d.description,
    d.discount_type,
    d.discount_value,
    s.name AS store_name,
    d.start_date,
    d.end_date
FROM discounts d
JOIN stores s ON d.store_id = s.id
WHERE d.user_id = auth.uid()
    AND d.is_active = TRUE
    AND d.start_date <= NOW()
    AND (d.end_date IS NULL OR d.end_date >= NOW())
ORDER BY d.start_date DESC;

-- ============================================================================
-- UTILITY QUERIES
-- ============================================================================

-- Get store summary
SELECT 
    s.name AS store_name,
    s.store_type,
    COUNT(DISTINCT i.id) AS inventory_items,
    COUNT(DISTINCT e.id) AS employees,
    COUNT(DISTINCT t.id) AS fuel_tanks,
    SUM(CASE WHEN i.current_stock <= i.reorder_point THEN 1 ELSE 0 END) AS low_stock_items
FROM stores s
LEFT JOIN inventory_items i ON s.id = i.store_id AND i.is_active = TRUE
LEFT JOIN employees e ON s.id = e.store_id AND e.is_active = TRUE
LEFT JOIN fuel_tanks t ON s.id = t.store_id AND t.is_active = TRUE
WHERE s.user_id = auth.uid()
    AND s.is_active = TRUE
GROUP BY s.id, s.name, s.store_type
ORDER BY s.name;

-- Get data quality summary
SELECT 
    COUNT(*) FILTER (WHERE issue_type = 'duplicate') AS duplicate_issues,
    COUNT(*) FILTER (WHERE issue_type = 'missing_supplier') AS missing_supplier_issues,
    COUNT(*) FILTER (WHERE issue_type = 'no_sales_history') AS no_sales_history_issues,
    COUNT(*) FILTER (WHERE resolved = FALSE) AS unresolved_issues
FROM cleanup_issues
WHERE user_id = auth.uid();

