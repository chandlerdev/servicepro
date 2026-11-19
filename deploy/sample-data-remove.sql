-- Removes ALL sample data added by sample-data.sql, for every admin (tagged rows only:
-- customers with @sample.test emails, "Sample Route ..", "Sample Van ..", sample technicians).
-- Real data is not touched. Run:   mysql -u admin -p servproware < sample-data-remove.sql
-- Reset (remove, then add fresh under the technician's admin):
--   (echo "SET @review_login := 'tech@example.com';"; cat sample-data-remove.sql sample-data.sql) | mysql -u admin -p servproware

START TRANSACTION;
DELETE n FROM notifications n JOIN customers c ON c.id = n.customer_id WHERE c.email LIKE '%@sample.test';
DELETE p FROM route_plans p JOIN service_routes r ON r.id = p.route_id WHERE r.name LIKE 'Sample Route %';
DELETE FROM appointments WHERE notes = 'Sample appointment';
DELETE c FROM customers c WHERE c.email LIKE '%@sample.test'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.customer_id = c.id);
DELETE rt FROM route_technicians rt JOIN service_routes r ON r.id = rt.route_id WHERE r.name LIKE 'Sample Route %';
DELETE r FROM service_routes r WHERE r.name LIKE 'Sample Route %'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.route_id = r.id);
DELETE t FROM technicians t WHERE t.email LIKE '%@sample.test'
  AND NOT EXISTS (SELECT 1 FROM users u WHERE u.technician_id = t.id)
  AND NOT EXISTS (SELECT 1 FROM route_technicians x WHERE x.technician_id = t.id);
DELETE v FROM vehicles v WHERE v.name LIKE 'Sample Van %'
  AND NOT EXISTS (SELECT 1 FROM service_routes r WHERE r.vehicle_id = v.id);
COMMIT;
-- Service types, the Dallas city and company settings added by the sample script are left in place.
SELECT 'sample customers left' AS what, COUNT(*) AS n FROM customers WHERE email LIKE '%@sample.test';
