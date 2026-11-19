-- ServProWare sample data for App Store review.
-- ADDS rows only (nothing is updated or deleted). Safe to run once; re-running adds no duplicates.
-- Covers 10 days: 4 days back, today, and 5 days ahead (relative to the MySQL server date).
-- Everything is tagged (emails @sample.test, "Sample ..." names) so sample-data-remove.sql can remove it.
--
-- Run (pick the admin id and, optionally, the technician login email):
--   (echo "SET @owner := 14; SET @review_login := 'tech@example.com';"; cat sample-data.sql) | mysql -u admin -p servproware

SET @owner := COALESCE(@owner,
  (SELECT t.owner_id FROM users u JOIN technicians t ON t.id = u.technician_id
    WHERE u.role = 'TECHNICIAN' AND u.email COLLATE utf8mb4_general_ci = @review_login COLLATE utf8mb4_general_ci LIMIT 1),
  (SELECT id FROM users WHERE role = 'ADMIN' AND deleted_at IS NULL ORDER BY id LIMIT 1));
-- With @review_login set, the data goes to the admin that technician belongs to (no need to pass @owner).
-- Several admins? Set @owner first (see the run command at the top); otherwise the first admin is used.
SELECT @owner AS owner_admin_id, (SELECT email FROM users WHERE id = @owner) AS owner_email;

START TRANSACTION;

-- City + depot (only if missing)
INSERT INTO cities (name, lat, lng, created_at, updated_at)
SELECT 'Dallas', 32.7767, -96.797, NOW(6), NOW(6) FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM cities WHERE name = 'Dallas');
INSERT INTO company_settings (owner_id, company_name, company_phone, company_email, office_address, office_lat, office_lng, created_at, updated_at)
SELECT @owner, 'Sample Service Co', '+1 (214) 555-0100', 'info@sample.test', '1500 Main St, Dallas, TX 75201', 32.7767, -96.797, NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM company_settings WHERE owner_id = @owner);

-- Service types
INSERT INTO service_tasks (owner_id, name, rate, duration_minutes, deleted, created_at, updated_at)
SELECT @owner, 'Standard Service Visit', 85, 60, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_tasks WHERE owner_id = @owner AND name = 'Standard Service Visit' AND deleted = b'0');
INSERT INTO service_tasks (owner_id, name, rate, duration_minutes, deleted, created_at, updated_at)
SELECT @owner, 'Deep Service', 180, 120, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_tasks WHERE owner_id = @owner AND name = 'Deep Service' AND deleted = b'0');
INSERT INTO service_tasks (owner_id, name, rate, duration_minutes, deleted, created_at, updated_at)
SELECT @owner, 'Inspection', 45, 30, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_tasks WHERE owner_id = @owner AND name = 'Inspection' AND deleted = b'0');
INSERT INTO service_tasks (owner_id, name, rate, duration_minutes, deleted, created_at, updated_at)
SELECT @owner, 'Maintenance Check', 65, 45, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_tasks WHERE owner_id = @owner AND name = 'Maintenance Check' AND deleted = b'0');

-- Vehicles
INSERT INTO vehicles (owner_id, name, plate, capacity, created_at, updated_at)
SELECT @owner, 'Sample Van 1', 'SMP-101', '6 crew kits', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicles WHERE owner_id = @owner AND name = 'Sample Van 1');
INSERT INTO vehicles (owner_id, name, plate, capacity, created_at, updated_at)
SELECT @owner, 'Sample Van 2', 'SMP-102', '6 crew kits', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicles WHERE owner_id = @owner AND name = 'Sample Van 2');

-- Technicians
INSERT INTO technicians (owner_id, name, phone_country_code, phone, email, skills, created_at, updated_at)
SELECT @owner, 'Sample Tech Alex', '+1', '555-0111', 'alex.tech@sample.test', 'General service', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM technicians WHERE owner_id = @owner AND email = 'alex.tech@sample.test');
INSERT INTO technicians (owner_id, name, phone_country_code, phone, email, skills, created_at, updated_at)
SELECT @owner, 'Sample Tech Jordan', '+1', '555-0112', 'jordan.tech@sample.test', 'General service', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM technicians WHERE owner_id = @owner AND email = 'jordan.tech@sample.test');

-- Routes (A = north Dallas, B = south Dallas)
INSERT INTO service_routes (owner_id, name, vehicle_id, city, area_description, start_time, deleted, created_at, updated_at)
SELECT @owner, 'Sample Route A', (SELECT id FROM vehicles WHERE owner_id = @owner AND name = 'Sample Van 1' LIMIT 1), 'Dallas', 'North Dallas', '08:00:00', b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_routes WHERE owner_id = @owner AND name = 'Sample Route A');
INSERT INTO service_routes (owner_id, name, vehicle_id, city, area_description, start_time, deleted, created_at, updated_at)
SELECT @owner, 'Sample Route B', (SELECT id FROM vehicles WHERE owner_id = @owner AND name = 'Sample Van 2' LIMIT 1), 'Dallas', 'South Dallas', '08:00:00', b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_routes WHERE owner_id = @owner AND name = 'Sample Route B');
INSERT IGNORE INTO route_technicians (route_id, technician_id)
SELECT r.id, t.id FROM service_routes r JOIN technicians t ON t.owner_id = r.owner_id
WHERE r.owner_id = @owner AND r.name = 'Sample Route A' AND t.email = 'alex.tech@sample.test';
INSERT IGNORE INTO route_technicians (route_id, technician_id)
SELECT r.id, t.id FROM service_routes r JOIN technicians t ON t.owner_id = r.owner_id
WHERE r.owner_id = @owner AND r.name = 'Sample Route B' AND t.email = 'jordan.tech@sample.test';

-- OPTIONAL: let an existing technician LOGIN (e.g. the App Store review account) see this data.
-- Set @review_login (see the run command at the top), or leave it unset to use the first technician login of this admin.
SET @review_login := @review_login;  -- stays NULL when not set
INSERT IGNORE INTO route_technicians (route_id, technician_id)
SELECT r.id, u.technician_id
FROM service_routes r
JOIN users u ON u.role = 'TECHNICIAN' AND u.technician_id IS NOT NULL
JOIN technicians t ON t.id = u.technician_id AND t.owner_id = @owner
WHERE r.owner_id = @owner AND r.name IN ('Sample Route A', 'Sample Route B')
  AND u.id = (SELECT id FROM (SELECT u2.id FROM users u2 JOIN technicians t2 ON t2.id = u2.technician_id
              WHERE u2.role = 'TECHNICIAN' AND t2.owner_id = @owner
                AND (@review_login IS NULL OR u2.email COLLATE utf8mb4_general_ci = @review_login COLLATE utf8mb4_general_ci)
              ORDER BY u2.id LIMIT 1) pick);

-- Customers
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Olivia Carter', '+1 (214) 555-0100', '2145550100', 'olivia.carter@sample.test', '100 Oak Lawn Ave, Dallas, TX 75210', 'Dallas', 32.837738, -96.815969, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'olivia.carter@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Liam Bennett', '+1 (214) 555-0101', '2145550101', 'liam.bennett@sample.test', '1973 Maple St, Dallas, TX 75211', 'Dallas', 32.828169, -96.794056, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'liam.bennett@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Emma Hughes', '+1 (214) 555-0102', '2145550102', 'emma.hughes@sample.test', '3030 Cedar Springs Rd, Dallas, TX 75212', 'Dallas', 32.829303, -96.774043, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'emma.hughes@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Noah Foster', '+1 (214) 555-0103', '2145550103', 'noah.foster@sample.test', '4931 Elm St, Dallas, TX 75213', 'Dallas', 32.825926, -96.784768, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'noah.foster@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Ava Reed', '+1 (214) 555-0104', '2145550104', 'ava.reed@sample.test', '7369 Greenville Ave, Dallas, TX 75214', 'Dallas', 32.8038, -96.808319, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'ava.reed@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Mason Brooks', '+1 (214) 555-0105', '2145550105', 'mason.brooks@sample.test', '6400 Main St, Dallas, TX 75215', 'Dallas', 32.826602, -96.83715, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'mason.brooks@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Sophia Murphy', '+1 (214) 555-0106', '2145550106', 'sophia.murphy@sample.test', '6186 Lemmon Ave, Dallas, TX 75216', 'Dallas', 32.815095, -96.758984, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'sophia.murphy@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Lucas Price', '+1 (214) 555-0107', '2145550107', 'lucas.price@sample.test', '7285 Ross Ave, Dallas, TX 75217', 'Dallas', 32.797842, -96.795825, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'lucas.price@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Mia Rivera', '+1 (214) 555-0108', '2145550108', 'mia.rivera@sample.test', '8316 McKinney Ave, Dallas, TX 75218', 'Dallas', 32.826125, -96.784062, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'mia.rivera@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Ethan Cooper', '+1 (214) 555-0109', '2145550109', 'ethan.cooper@sample.test', '5239 Harry Hines Blvd, Dallas, TX 75219', 'Dallas', 32.8373, -96.76025, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'ethan.cooper@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Amelia Ward', '+1 (214) 555-0110', '2145550110', 'amelia.ward@sample.test', '3412 Mockingbird Ln, Dallas, TX 75220', 'Dallas', 32.808469, -96.766655, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'amelia.ward@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Logan Torres', '+1 (214) 555-0111', '2145550111', 'logan.torres@sample.test', '3057 Preston Rd, Dallas, TX 75221', 'Dallas', 32.799329, -96.815212, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'logan.torres@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Harper Gray', '+1 (214) 555-0112', '2145550112', 'harper.gray@sample.test', '3913 Oak Lawn Ave, Dallas, TX 75222', 'Dallas', 32.746956, -96.757646, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'harper.gray@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'James Ramos', '+1 (214) 555-0113', '2145550113', 'james.ramos@sample.test', '5060 Maple St, Dallas, TX 75223', 'Dallas', 32.725236, -96.762993, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'james.ramos@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Evelyn Kelly', '+1 (214) 555-0114', '2145550114', 'evelyn.kelly@sample.test', '621 Cedar Springs Rd, Dallas, TX 75224', 'Dallas', 32.748025, -96.791543, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'evelyn.kelly@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Henry Watson', '+1 (214) 555-0115', '2145550115', 'henry.watson@sample.test', '4628 Elm St, Dallas, TX 75225', 'Dallas', 32.740628, -96.824635, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'henry.watson@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Abigail Perry', '+1 (214) 555-0116', '2145550116', 'abigail.perry@sample.test', '8189 Greenville Ave, Dallas, TX 75226', 'Dallas', 32.758956, -96.809108, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'abigail.perry@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Jack Powell', '+1 (214) 555-0117', '2145550117', 'jack.powell@sample.test', '3162 Main St, Dallas, TX 75227', 'Dallas', 32.728479, -96.758809, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'jack.powell@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Ella Long', '+1 (214) 555-0118', '2145550118', 'ella.long@sample.test', '4682 Lemmon Ave, Dallas, TX 75228', 'Dallas', 32.753422, -96.805494, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'ella.long@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Owen Patel', '+1 (214) 555-0119', '2145550119', 'owen.patel@sample.test', '2623 Ross Ave, Dallas, TX 75229', 'Dallas', 32.743477, -96.803844, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'owen.patel@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Grace Hayes', '+1 (214) 555-0120', '2145550120', 'grace.hayes@sample.test', '3059 McKinney Ave, Dallas, TX 75230', 'Dallas', 32.735117, -96.786736, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'grace.hayes@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Daniel Myers', '+1 (214) 555-0121', '2145550121', 'daniel.myers@sample.test', '2175 Harry Hines Blvd, Dallas, TX 75231', 'Dallas', 32.716375, -96.800795, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'daniel.myers@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Chloe Ford', '+1 (214) 555-0122', '2145550122', 'chloe.ford@sample.test', '7780 Mockingbird Ln, Dallas, TX 75232', 'Dallas', 32.729943, -96.784909, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'chloe.ford@sample.test');
INSERT INTO customers (owner_id, name, phone, phone_digits, email, address, city, lat, lng, deleted, created_at, updated_at)
SELECT @owner, 'Caleb Hamilton', '+1 (214) 555-0123', '2145550123', 'caleb.hamilton@sample.test', '4694 Preston Rd, Dallas, TX 75233', 'Dallas', 32.736453, -96.77999, b'0', NOW(6), NOW(6) FROM DUAL
WHERE @owner IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE owner_id = @owner AND email = 'caleb.hamilton@sample.test');

-- Appointments, route plans and messages: day offsets -4 .. +5 (today = 0)
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '09:15:00', 8.6, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '09:15:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'olivia.carter@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:30:00', '11:30:00', 5.4, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '09:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '11:30:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'liam.bennett@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '11:45:00', '12:15:00', 7.2, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '11:45:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '12:15:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'emma.hughes@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), r.id, 21.2, '12:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '10:15:00', 4.5, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '10:15:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'harper.gray@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '10:30:00', '11:00:00', 6.5, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '10:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '11:00:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'james.ramos@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '11:15:00', '12:00:00', 5.1, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '11:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '12:00:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'evelyn.kelly@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 4, '12:15:00', '13:15:00', 5, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '12:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '13:15:00'), DATE_ADD(CURDATE(), INTERVAL -4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -4 DAY), r.id, 21.1, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -4 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -4 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '09:00:00', 5.3, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '09:00:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'noah.foster@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:15:00', '10:15:00', 7.8, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '09:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '10:15:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ava.reed@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '10:30:00', '12:30:00', 8.3, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '10:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '12:30:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'mason.brooks@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 4, '12:45:00', '13:15:00', 3.7, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '12:45:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '13:15:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'sophia.murphy@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), r.id, 25.1, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '09:15:00', 7.9, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '09:15:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:30:00', '11:30:00', 3.5, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '09:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '11:30:00'), DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'abigail.perry@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), c.id, tk.id, r.id, 'CANCELLED', 'Sample appointment', 3, '11:45:00', '12:15:00', 5.4, NULL, NULL, NULL, DATE_ADD(CURDATE(), INTERVAL -3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'jack.powell@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -3 DAY), r.id, 16.8, '12:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -3 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -3 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '08:45:00', 3.9, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '08:45:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'sophia.murphy@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:00:00', '09:45:00', 3.5, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '09:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '09:45:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'lucas.price@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '10:00:00', '11:00:00', 9, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '10:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '11:00:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'mia.rivera@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), r.id, 16.4, '11:00:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '09:00:00', 4.3, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '09:00:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ella.long@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:15:00', '10:15:00', 6.8, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '09:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '10:15:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'owen.patel@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '10:30:00', '12:30:00', 3.9, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '10:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '12:30:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'grace.hayes@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 4, '12:45:00', '13:15:00', 5.7, NULL, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '12:45:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '13:15:00'), DATE_ADD(CURDATE(), INTERVAL -2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'daniel.myers@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -2 DAY), r.id, 20.7, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -2 DAY), '07:00:00'), NULL, NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -2 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '10:15:00', 6.6, '08:15:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '10:15:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ethan.cooper@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Ethan, your service visit is scheduled for yesterday around 08:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:30:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'ethan.cooper@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '10:30:00', '11:00:00', 3.8, '10:30:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '10:30:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '11:00:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'amelia.ward@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Amelia, your service visit is scheduled for yesterday around 10:30. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:31:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'amelia.ward@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '11:15:00', '12:00:00', 8.5, '11:15:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '11:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '12:00:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'logan.torres@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Logan, your service visit is scheduled for yesterday around 11:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:32:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'logan.torres@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 4, '12:15:00', '13:15:00', 8.3, '12:15:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '12:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '13:15:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'olivia.carter@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Olivia, your service visit is scheduled for yesterday around 12:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:33:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'olivia.carter@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), r.id, 27.2, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '08:45:00', 8.3, '08:15:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '08:15:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '08:45:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'daniel.myers@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Daniel, your service visit is scheduled for yesterday around 08:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:30:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'daniel.myers@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 2, '09:00:00', '09:45:00', 8.3, '09:00:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '09:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '09:45:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'chloe.ford@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Chloe, your service visit is scheduled for yesterday around 09:00. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:31:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'chloe.ford@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 3, '10:00:00', '11:00:00', 8.4, '10:00:00', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '10:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '11:00:00'), DATE_ADD(CURDATE(), INTERVAL -1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'caleb.hamilton@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Caleb, your service visit is scheduled for yesterday around 10:00. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:32:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY) AND c.email = 'caleb.hamilton@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL -1 DAY), r.id, 25.0, '11:00:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL -1 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL -1 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '09:15:00', 7.6, '08:15:00', TIMESTAMP(CURDATE(), '08:15:00'), TIMESTAMP(CURDATE(), '09:15:00'), CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'olivia.carter@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Olivia, your service visit is scheduled for today around 08:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:30:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'olivia.carter@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'EN_ROUTE', 'Sample appointment', 2, '09:30:00', '11:30:00', 4.7, '09:30:00', NULL, NULL, CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'liam.bennett@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Liam, your service visit is scheduled for today around 09:30. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:31:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'liam.bennett@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:45:00', '12:15:00', 3.1, '11:45:00', NULL, NULL, CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'emma.hughes@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Emma, your service visit is scheduled for today around 11:45. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:32:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route A'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'emma.hughes@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, CURDATE(), r.id, 15.4, '12:15:00', b'0', TIMESTAMP(CURDATE(), '07:00:00'), TIMESTAMP(CURDATE(), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = CURDATE());
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'COMPLETED', 'Sample appointment', 1, '08:15:00', '10:15:00', 4.5, '08:15:00', TIMESTAMP(CURDATE(), '08:15:00'), TIMESTAMP(CURDATE(), '10:15:00'), CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'harper.gray@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Harper, your service visit is scheduled for today around 08:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:30:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'harper.gray@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'EN_ROUTE', 'Sample appointment', 2, '10:30:00', '11:00:00', 3.5, '10:30:00', NULL, NULL, CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'james.ramos@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi James, your service visit is scheduled for today around 10:30. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:31:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'james.ramos@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:15:00', '12:00:00', 3, '11:15:00', NULL, NULL, CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'evelyn.kelly@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Evelyn, your service visit is scheduled for today around 11:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:32:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'evelyn.kelly@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, CURDATE(), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 4, '12:15:00', '13:15:00', 6.7, '12:15:00', NULL, NULL, CURDATE(), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = CURDATE() AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO notifications (owner_id, type, channel, status, to_name, to_address, message, customer_id, appointment_id, route_id, created_at, updated_at)
SELECT @owner, 'SCHEDULE', 'SMS', 'SENT', c.name, c.phone, 'Hi Henry, your service visit is scheduled for today around 12:15. - Sample Service Co', c.id, a.id, a.route_id, TIMESTAMP(CURDATE(), '07:33:00'), NOW(6)
FROM appointments a JOIN customers c ON c.id = a.customer_id
JOIN service_routes r ON r.id = a.route_id AND r.name = 'Sample Route B'
WHERE a.owner_id = @owner AND a.date = CURDATE() AND c.email = 'henry.watson@sample.test'
  AND NOT EXISTS (SELECT 1 FROM notifications n WHERE n.appointment_id = a.id AND n.type = 'SCHEDULE')
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, CURDATE(), r.id, 17.7, '13:15:00', b'0', TIMESTAMP(CURDATE(), '07:00:00'), TIMESTAMP(CURDATE(), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = CURDATE());
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '10:15:00', 4.4, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'noah.foster@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '10:30:00', '11:00:00', 7.4, '10:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ava.reed@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:15:00', '12:00:00', 5.9, '11:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'mason.brooks@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 4, '12:15:00', '13:15:00', 7.1, '12:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'sophia.murphy@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), r.id, 24.8, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 1 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 1 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '08:45:00', 4.4, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:00:00', '09:45:00', 8.3, '09:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'abigail.perry@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '10:00:00', '11:00:00', 4.4, '10:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 1 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'jack.powell@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 1 DAY), r.id, 17.1, '11:00:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 1 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 1 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 1 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '08:45:00', 5.2, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'sophia.murphy@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:00:00', '09:45:00', 8.4, '09:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'lucas.price@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '10:00:00', '11:00:00', 3.7, '10:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'mia.rivera@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), r.id, 17.3, '11:00:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 2 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 2 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '09:00:00', 5.9, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ella.long@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:15:00', '10:15:00', 3, '09:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'owen.patel@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '10:30:00', '12:30:00', 8.5, '10:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'grace.hayes@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 4, '12:45:00', '13:15:00', 6.8, '12:45:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 2 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'daniel.myers@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 2 DAY), r.id, 24.2, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 2 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 2 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 2 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '09:00:00', 8.5, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ethan.cooper@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:15:00', '10:15:00', 3.1, '09:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'amelia.ward@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '10:30:00', '12:30:00', 8.4, '10:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'logan.torres@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 4, '12:45:00', '13:15:00', 4.1, '12:45:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'olivia.carter@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), r.id, 24.1, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 3 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 3 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '09:15:00', 8.8, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'daniel.myers@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:30:00', '11:30:00', 6.4, '09:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'chloe.ford@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:45:00', '12:15:00', 7.1, '11:45:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 3 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'caleb.hamilton@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 3 DAY), r.id, 22.3, '12:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 3 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 3 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 3 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '09:15:00', 4.6, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'olivia.carter@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:30:00', '11:30:00', 4.3, '09:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'liam.bennett@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:45:00', '12:15:00', 4.3, '11:45:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'emma.hughes@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), r.id, 13.2, '12:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 4 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 4 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '10:15:00', 6.4, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'harper.gray@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '10:30:00', '11:00:00', 3.3, '10:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'james.ramos@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:15:00', '12:00:00', 7.6, '11:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'evelyn.kelly@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 4, '12:15:00', '13:15:00', 7.2, '12:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 4 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 4 DAY), r.id, 24.5, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 4 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 4 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 4 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '10:15:00', 7.3, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'noah.foster@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Deep Service' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '10:30:00', '11:00:00', 6, '10:30:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'ava.reed@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '11:15:00', '12:00:00', 3.2, '11:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'mason.brooks@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 4, '12:15:00', '13:15:00', 3.7, '12:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'sophia.murphy@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), r.id, 20.2, '13:15:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 5 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 5 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route A'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY));
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 1, '08:15:00', '08:45:00', 8.5, '08:15:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'henry.watson@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Inspection' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'SCHEDULED', 'Sample appointment', 2, '09:00:00', '09:45:00', 3.8, '09:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'abigail.perry@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Maintenance Check' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO appointments (owner_id, date, customer_id, task_id, route_id, status, notes, stop_order, planned_arrival, planned_end, leg_km, notified_arrival, started_at, completed_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), c.id, tk.id, r.id, 'CONFIRMED', 'Sample appointment', 3, '10:00:00', '11:00:00', 7.1, '10:00:00', NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 5 DAY), NOW(6)
FROM customers c, service_tasks tk, service_routes r
WHERE c.owner_id = @owner AND c.email = 'jack.powell@sample.test'
  AND tk.owner_id = @owner AND tk.name = 'Standard Service Visit' AND tk.deleted = b'0'
  AND r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.owner_id = @owner AND a.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY) AND a.customer_id = c.id AND a.route_id = r.id)
LIMIT 1;
INSERT INTO route_plans (owner_id, date, route_id, total_km, end_time, stale, optimized_at, notified_at, created_at, updated_at)
SELECT @owner, DATE_ADD(CURDATE(), INTERVAL 5 DAY), r.id, 19.4, '11:00:00', b'0', TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 5 DAY), '07:00:00'), TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 5 DAY), '07:30:00'), NOW(6), NOW(6)
FROM service_routes r WHERE r.owner_id = @owner AND r.name = 'Sample Route B'
  AND NOT EXISTS (SELECT 1 FROM route_plans p WHERE p.route_id = r.id AND p.date = DATE_ADD(CURDATE(), INTERVAL 5 DAY));

COMMIT;

SELECT 'appointments (sample)' AS what, COUNT(*) AS n FROM appointments WHERE owner_id = @owner AND notes = 'Sample appointment'
UNION ALL SELECT 'customers (sample)', COUNT(*) FROM customers WHERE owner_id = @owner AND email LIKE '%@sample.test'
UNION ALL SELECT 'route plans', COUNT(*) FROM route_plans WHERE owner_id = @owner;
