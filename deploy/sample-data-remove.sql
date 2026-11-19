-- Removes ONLY the sample data added by sample-data.sql (tagged rows). Other data is untouched.
SET @owner := COALESCE(@owner, (SELECT id FROM users WHERE role = 'ADMIN' AND deleted_at IS NULL ORDER BY id LIMIT 1));
-- Several admins? Use the same owner id as for sample-data.sql:  (echo "SET @owner := 14;"; cat sample-data-remove.sql) | mysql -u admin -p servproware

START TRANSACTION;
DELETE n FROM notifications n JOIN customers c ON c.id = n.customer_id WHERE c.owner_id = @owner AND c.email LIKE '%@sample.test';
DELETE p FROM route_plans p JOIN service_routes r ON r.id = p.route_id WHERE r.owner_id = @owner AND r.name LIKE 'Sample Route %';
DELETE a FROM appointments a WHERE a.owner_id = @owner AND a.notes = 'Sample appointment';
DELETE c FROM customers c WHERE c.owner_id = @owner AND c.email LIKE '%@sample.test'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.customer_id = c.id);
DELETE rt FROM route_technicians rt JOIN service_routes r ON r.id = rt.route_id WHERE r.owner_id = @owner AND r.name LIKE 'Sample Route %';
DELETE r FROM service_routes r WHERE r.owner_id = @owner AND r.name LIKE 'Sample Route %'
  AND NOT EXISTS (SELECT 1 FROM appointments a WHERE a.route_id = r.id);
DELETE t FROM technicians t WHERE t.owner_id = @owner AND t.email LIKE '%@sample.test'
  AND NOT EXISTS (SELECT 1 FROM users u WHERE u.technician_id = t.id)
  AND NOT EXISTS (SELECT 1 FROM route_technicians x WHERE x.technician_id = t.id);
DELETE v FROM vehicles v WHERE v.owner_id = @owner AND v.name LIKE 'Sample Van %'
  AND NOT EXISTS (SELECT 1 FROM service_routes r WHERE r.vehicle_id = v.id);
COMMIT;
-- Service types, the Dallas city and company settings added by the sample script are left in place.
