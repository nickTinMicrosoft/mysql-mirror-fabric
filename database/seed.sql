-- =============================================================
-- Seed Data for E-Commerce Demo
-- =============================================================

USE ecommerce_demo;

-- -------------------------------------------------------------
-- Customers (10 rows)
-- -------------------------------------------------------------
INSERT INTO customers (first_name, last_name, email, phone, address, city, state, zip_code) VALUES
('James',    'Anderson',  'james.anderson@example.com',  '(212) 555-0101', '142 Oak Street',        'New York',      'NY', '10001'),
('Maria',    'Garcia',    'maria.garcia@example.com',    '(310) 555-0102', '8901 Sunset Blvd',      'Los Angeles',   'CA', '90028'),
('Robert',   'Johnson',   'robert.johnson@example.com',  '(312) 555-0103', '233 Michigan Ave',      'Chicago',       'IL', '60601'),
('Patricia', 'Williams',  'patricia.williams@example.com','(713) 555-0104','4500 Westheimer Rd',    'Houston',       'TX', '77027'),
('David',    'Martinez',  'david.martinez@example.com',  '(602) 555-0105', '1620 N Central Ave',    'Phoenix',       'AZ', '85004'),
('Jennifer', 'Brown',     'jennifer.brown@example.com',  '(215) 555-0106', '730 Market Street',     'Philadelphia',  'PA', '19103'),
('Michael',  'Davis',     'michael.davis@example.com',   '(210) 555-0107', '300 Alamo Plaza',       'San Antonio',   'TX', '78205'),
('Linda',    'Rodriguez', 'linda.rodriguez@example.com', '(619) 555-0108', '1549 El Prado',         'San Diego',     'CA', '92101'),
('William',  'Wilson',    'william.wilson@example.com',  '(214) 555-0109', '2100 Ross Ave',         'Dallas',        'TX', '75201'),
('Elizabeth','Taylor',    'elizabeth.taylor@example.com','(408) 555-0110', '88 South Market St',    'San Jose',      'CA', '95113');

-- -------------------------------------------------------------
-- Products (15 rows)
-- -------------------------------------------------------------
INSERT INTO products (name, description, sku, price, stock_quantity, category, is_active) VALUES
('Wireless Bluetooth Headphones', 'Over-ear noise-cancelling headphones with 30-hour battery life',            'ELEC-WBH-001', 79.99,  150, 'Electronics',     TRUE),
('USB-C Charging Hub 7-Port',    'Compact 7-port USB-C hub with 100W passthrough charging',                   'ELEC-UCH-002', 49.99,  200, 'Electronics',     TRUE),
('Mechanical Keyboard RGB',      'Full-size mechanical keyboard with Cherry MX Blue switches',                 'ELEC-MKB-003', 129.99,  85, 'Electronics',     TRUE),
('4K Webcam with Microphone',    '4K ultra HD webcam with built-in noise-cancelling microphone',               'ELEC-4KW-004', 99.99,  120, 'Electronics',     TRUE),
('Classic Fit Cotton Polo',      'Men''s classic fit cotton polo shirt, available in multiple colors',         'CLTH-CFP-005', 34.99,  300, 'Clothing',        TRUE),
('Running Sneakers Ultralight',  'Lightweight running shoes with responsive cushioning',                       'CLTH-RSU-006', 89.99,  175, 'Clothing',        TRUE),
('Waterproof Winter Jacket',     'Insulated waterproof jacket rated to -20°F',                                 'CLTH-WWJ-007', 149.99,  60, 'Clothing',        TRUE),
('Stainless Steel Cookware Set', '10-piece stainless steel cookware set with tempered glass lids',             'HOME-SSC-008', 199.99,  45, 'Home & Kitchen',  TRUE),
('Ceramic Pour-Over Coffee Set', 'Handcrafted ceramic pour-over dripper with thermal carafe',                  'HOME-CPC-009', 44.99,  90, 'Home & Kitchen',  TRUE),
('Memory Foam Bed Pillows 2pk',  'Queen-size cooling gel memory foam pillows, set of two',                     'HOME-MFP-010', 59.99,  110, 'Home & Kitchen',  TRUE),
('Yoga Mat Premium 6mm',         'Non-slip premium yoga mat with alignment lines, 6mm thick',                  'SPRT-YMP-011', 39.99,  200, 'Sports',          TRUE),
('Adjustable Dumbbell Set',      'Adjustable dumbbells 5-52.5 lbs each with quick-change mechanism',           'SPRT-ADS-012', 299.99,  30, 'Sports',          TRUE),
('Resistance Bands Set 5-Pack',  'Set of five resistance bands with varying tension levels and carry bag',     'SPRT-RBS-013', 24.99,  250, 'Sports',          TRUE),
('The Art of SQL Optimization',  'Comprehensive guide to writing efficient SQL queries and database tuning',   'BOOK-ASO-014', 42.99,  80, 'Books',           TRUE),
('Cloud Architecture Patterns',  'Design patterns for building scalable cloud-native applications',            'BOOK-CAP-015', 54.99,  65, 'Books',           TRUE);

-- -------------------------------------------------------------
-- Orders (8 rows)
-- -------------------------------------------------------------
INSERT INTO orders (customer_id, order_date, status, total_amount, shipping_address) VALUES
(1, '2026-05-01 10:15:00', 'delivered',   0.00, '142 Oak Street, New York, NY 10001'),
(2, '2026-05-10 14:30:00', 'delivered',   0.00, '8901 Sunset Blvd, Los Angeles, CA 90028'),
(3, '2026-05-18 09:45:00', 'shipped',     0.00, '233 Michigan Ave, Chicago, IL 60601'),
(4, '2026-05-25 16:00:00', 'processing',  0.00, '4500 Westheimer Rd, Houston, TX 77027'),
(5, '2026-06-02 11:20:00', 'pending',     0.00, '1620 N Central Ave, Phoenix, AZ 85004'),
(1, '2026-06-05 08:50:00', 'shipped',     0.00, '142 Oak Street, New York, NY 10001'),
(6, '2026-06-10 13:10:00', 'pending',     0.00, '730 Market Street, Philadelphia, PA 19103'),
(8, '2026-06-12 17:35:00', 'cancelled',   0.00, '1549 El Prado, San Diego, CA 92101');

-- -------------------------------------------------------------
-- Order Items (22 rows)
-- -------------------------------------------------------------
INSERT INTO order_items (order_id, product_id, quantity, unit_price, line_total) VALUES
-- Order 1 (customer 1 — delivered)
(1,  1, 1,  79.99,  79.99),
(1,  9, 2,  44.99,  89.98),
(1, 14, 1,  42.99,  42.99),

-- Order 2 (customer 2 — delivered)
(2,  5, 3,  34.99, 104.97),
(2,  6, 1,  89.99,  89.99),
(2, 13, 2,  24.99,  49.98),

-- Order 3 (customer 3 — shipped)
(3,  3, 1, 129.99, 129.99),
(3,  4, 1,  99.99,  99.99),
(3,  2, 2,  49.99,  99.98),

-- Order 4 (customer 4 — processing)
(4,  8, 1, 199.99, 199.99),
(4, 10, 2,  59.99, 119.98),
(4,  7, 1, 149.99, 149.99),

-- Order 5 (customer 5 — pending)
(5, 11, 1,  39.99,  39.99),
(5, 12, 1, 299.99, 299.99),
(5, 13, 1,  24.99,  24.99),

-- Order 6 (customer 1 — shipped, second order)
(6,  2, 1,  49.99,  49.99),
(6, 15, 2,  54.99, 109.98),
(6, 14, 1,  42.99,  42.99),

-- Order 7 (customer 6 — pending)
(7,  1, 2,  79.99, 159.98),
(7, 11, 1,  39.99,  39.99),

-- Order 8 (customer 8 — cancelled)
(8,  7, 1, 149.99, 149.99),
(8,  5, 2,  34.99,  69.98);

-- -------------------------------------------------------------
-- Recalculate order totals
-- Sets each order's total_amount to the sum of its line items
-- -------------------------------------------------------------
UPDATE orders o
  JOIN (
    SELECT order_id, SUM(line_total) AS computed_total
    FROM order_items
    GROUP BY order_id
  ) oi ON o.id = oi.order_id
SET o.total_amount = oi.computed_total;
