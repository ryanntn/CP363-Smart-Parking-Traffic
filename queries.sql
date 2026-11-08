USE smart_parking_traffic;

SELECT r.reservation_id              AS `Reservation #`,
    CONCAT(d.first_name, ' ', d.last_name) AS `Driver`,
    l.lot_name                  AS `Parking Lot`,
    r.space_number                AS `Space`,
    r.start_time               AS `Starts`,
    r.end_time                  AS `Ends`,
    r.locked_hourly_rate            AS `Locked Rate ($/h)`
 FROM RESERVATION r
 JOIN DRIVER d ON d.driver_id = r.driver_id
 JOIN PARKING_LOT l ON l.lot_id = r.lot_id
 WHERE r.status = 'CONFIRMED'
  AND r.start_time >= '2026-10-17 14:00:00'
 ORDER BY r.start_time;

SELECT ps.session_id                        AS `Session #`,
    CONCAT(v.plate_number, ' (', v.plate_province, ')') AS `Plate`,
    CONCAT(v.make, ' ', v.model)               AS `Vehicle`,
    l.lot_name                         AS `Parking Lot`,
    ps.space_number                       AS `Space`,
    TIMESTAMPDIFF(MINUTE, ps.entry_time, ps.exit_time) AS `Minutes Parked`,
    ps.total_fee                       AS `Total Fee ($)`
 FROM PARKING_SESSION ps
 JOIN VEHICLE v ON v.vehicle_id = ps.vehicle_id
 JOIN PARKING_LOT l ON l.lot_id = ps.lot_id
 WHERE ps.status IN ('COMPLETED', 'OVERSTAY')
 ORDER BY ps.total_fee DESC, ps.session_id;

SELECT l.lot_name                AS `Parking Lot`,
    l.lot_type             AS `Type`,
    COUNT(DISTINCT sp.space_number) AS `Spaces`,
    COUNT(ps.session_id)           AS `Sessions Recorded`
 FROM PARKING_LOT l
 LEFT JOIN PARKING_SPACE sp ON sp.lot_id = l.lot_id
 LEFT JOIN PARKING_SESSION ps ON ps.lot_id = sp.lot_id
                AND ps.space_number = sp.space_number
 GROUP BY l.lot_id, l.lot_name, l.lot_type
 ORDER BY `Sessions Recorded` DESC, l.lot_name;

SELECT p.payment_method                     AS `Payment Method`,
    COUNT(*)                          AS `Attempts`,
    SUM(p.status = 'COMPLETED')                AS `Successful`,
    SUM(p.status = 'FAILED')               AS `Declined`,
    SUM(CASE WHEN p.status = 'COMPLETED' THEN p.amount ELSE 0 END) AS `Revenue ($)`,
    ROUND(AVG(CASE WHEN p.status = 'COMPLETED' THEN p.amount END), 2) AS `Avg Payment ($)`
 FROM PAYMENT p
 GROUP BY p.payment_method
 ORDER BY `Revenue ($)` DESC;

SELECT d.driver_id                   AS `Driver #`,
    CONCAT(d.first_name, ' ', d.last_name) AS `Driver`,
    d.email                    AS `Email`,
    d.phone                     AS `Phone`
 FROM DRIVER d
 LEFT JOIN RESERVATION r ON r.driver_id = d.driver_id
 WHERE r.reservation_id IS NULL
 ORDER BY d.last_name, d.first_name;

SELECT l.lot_name                            AS `Parking Lot`,
    l.lot_type                         AS `Type`,
    l.hourly_rate                       AS `Hourly Rate ($)`,
    ROUND(l.hourly_rate - (SELECT AVG(hourly_rate) FROM PARKING_LOT), 2) AS `Above Average By ($)`,
    COUNT(sp.space_number)                        AS `Spaces`
 FROM PARKING_LOT l
 LEFT JOIN PARKING_SPACE sp ON sp.lot_id = l.lot_id
 WHERE l.hourly_rate > (SELECT AVG(hourly_rate) FROM PARKING_LOT)
 GROUP BY l.lot_id, l.lot_name, l.lot_type, l.hourly_rate
 ORDER BY l.hourly_rate DESC;

SELECT DISTINCT CONCAT(d.first_name, ' ', d.last_name) AS `Primary Owner`,
    d.email                        AS `Email`,
    v.plate_number                    AS `Plate`,
    ps.session_id                    AS `Session #`,
    ps.total_fee                    AS `Fee ($)`
 FROM PARKING_SESSION ps
 JOIN VEHICLE v ON v.vehicle_id = ps.vehicle_id
 JOIN REGISTERS rg ON rg.vehicle_id = v.vehicle_id AND rg.is_primary_owner = TRUE
 JOIN DRIVER d ON d.driver_id = rg.driver_id
 WHERE ps.session_id IN (SELECT p.session_id
               FROM PAYMENT p
               WHERE p.status = 'FAILED')
 ORDER BY `Primary Owner`;

SELECT CONCAT(d.first_name, ' ', d.last_name) AS `Primary Owner`,
    COUNT(DISTINCT ps.session_id)            AS `Paid Sessions`,
    SUM(p.amount)                  AS `Total Spent ($)`
 FROM DRIVER d
 JOIN REGISTERS rg      ON rg.driver_id = d.driver_id AND rg.is_primary_owner = TRUE
 JOIN PARKING_SESSION ps ON ps.vehicle_id = rg.vehicle_id
 JOIN PAYMENT p        ON p.session_id = ps.session_id AND p.status = 'COMPLETED'
 GROUP BY d.driver_id, d.first_name, d.last_name
 HAVING SUM(p.amount) > (SELECT AVG(owner_total)
            FROM (SELECT SUM(p2.amount) AS owner_total
                FROM REGISTERS rg2
                JOIN PARKING_SESSION ps2 ON ps2.vehicle_id = rg2.vehicle_id
                JOIN PAYMENT p2             ON p2.session_id = ps2.session_id
                WHERE rg2.is_primary_owner = TRUE
                 AND p2.status = 'COMPLETED'
                GROUP BY rg2.driver_id) AS per_owner)
 ORDER BY `Total Spent ($)` DESC;

SELECT ps.session_id AS `Session #`,
    l.lot_name     AS `Parking Lot`,
    ps.space_number AS `Space`,
    ps.total_fee  AS `Total Fee ($)`,
    (SELECT ROUND(AVG(ps2.total_fee), 2)
     FROM PARKING_SESSION ps2
     WHERE ps2.lot_id = ps.lot_id) AS `Lot Average ($)`
 FROM PARKING_SESSION ps
 JOIN PARKING_LOT l ON l.lot_id = ps.lot_id
 WHERE ps.total_fee > (SELECT AVG(ps2.total_fee)
              FROM PARKING_SESSION ps2
              WHERE ps2.lot_id = ps.lot_id)
 ORDER BY l.lot_name, ps.total_fee DESC;

SELECT l.lot_name       AS `Parking Lot`,
    sp.space_number AS `Space`,
    sp.space_type AS `Space Type`,
    sp.level_number AS `Level`,
    IF(sp.is_covered, 'Yes', 'No') AS `Covered`
 FROM PARKING_SPACE sp
 JOIN PARKING_LOT l ON l.lot_id = sp.lot_id
 WHERE sp.status = 'ACTIVE'
  AND sp.space_type IN ('EV', 'ACCESSIBLE')
  AND NOT EXISTS (SELECT 1
           FROM PARKING_SESSION ps
           WHERE ps.lot_id = sp.lot_id
            AND ps.space_number = sp.space_number
            AND ps.status = 'ACTIVE')
  AND NOT EXISTS (SELECT 1
           FROM RESERVATION r
           WHERE r.lot_id = sp.lot_id
            AND r.space_number = sp.space_number
            AND r.status IN ('CONFIRMED', 'CHECKED_IN')
            AND r.start_time <= '2026-10-17 14:00:00'
            AND r.end_time > '2026-10-17 14:00:00')
 ORDER BY sp.space_type, l.lot_name, sp.space_number;

SELECT i.intersection_name, tr.recorded_at, tr.vehicle_count,
       tr.avg_speed_kmh, tr.congestion_level
FROM TRAFFIC_READING tr
JOIN SENSOR s ON s.sensor_id = tr.sensor_id
JOIN INTERSECTION i ON i.intersection_id = s.intersection_id
WHERE tr.vehicle_count > (
  SELECT AVG(tr2.vehicle_count) FROM TRAFFIC_READING tr2
  WHERE tr2.sensor_id = tr.sensor_id
)
ORDER BY tr.vehicle_count DESC, i.intersection_name;

SELECT i.intersection_name, tr.recorded_at, tr.vehicle_count,
       i.congestion_threshold,
       tr.vehicle_count - i.congestion_threshold AS vehicles_above_threshold,
       tr.congestion_level
FROM TRAFFIC_READING tr
JOIN SENSOR s ON s.sensor_id = tr.sensor_id
JOIN INTERSECTION i ON i.intersection_id = s.intersection_id
WHERE tr.vehicle_count > i.congestion_threshold
ORDER BY vehicles_above_threshold DESC, tr.recorded_at DESC;

CREATE OR REPLACE VIEW v_lot_revenue_summary AS
 SELECT l.lot_id,
    l.lot_name,
    l.lot_type,
    COUNT(ps.session_id)                         AS finished_sessions,
    ROUND(SUM(TIMESTAMPDIFF(MINUTE, ps.entry_time, ps.exit_time)) / 60, 1) AS hours_parked,
    SUM(ps.total_fee)                          AS total_revenue,
    ROUND(AVG(ps.total_fee), 2)                      AS avg_fee_per_session,
    ROUND(SUM(ps.total_fee)
         / (SUM(TIMESTAMPDIFF(MINUTE, ps.entry_time, ps.exit_time)) / 60), 2) AS revenue_per_hour
 FROM PARKING_LOT l
 JOIN PARKING_SESSION ps ON ps.lot_id = l.lot_id
 WHERE ps.exit_time IS NOT NULL
 GROUP BY l.lot_id, l.lot_name, l.lot_type
 ORDER BY total_revenue DESC;

SELECT * FROM v_lot_revenue_summary;

CREATE OR REPLACE VIEW v_intersection_congestion AS
 SELECT i.intersection_id,
    i.intersection_name,
    i.congestion_threshold,
    COUNT(tr.reading_id)                            AS readings,
    ROUND(AVG(tr.vehicle_count), 1)                       AS avg_vehicles_per_5min,
    MAX(tr.vehicle_count)                           AS peak_vehicles,
    ROUND(AVG(tr.avg_speed_kmh), 1)                         AS avg_speed_kmh,
    ROUND(100 * SUM(tr.vehicle_count > i.congestion_threshold)
           / COUNT(tr.reading_id), 1)                AS pct_over_threshold
 FROM INTERSECTION i
 JOIN SENSOR s         ON s.intersection_id = i.intersection_id
 JOIN TRAFFIC_READING tr ON tr.sensor_id = s.sensor_id
 GROUP BY i.intersection_id, i.intersection_name, i.congestion_threshold
 ORDER BY pct_over_threshold DESC, avg_vehicles_per_5min DESC;

SELECT * FROM v_intersection_congestion;

CREATE OR REPLACE VIEW v_driver_reservation_record AS
 SELECT d.driver_id,
    CONCAT(d.first_name, ' ', d.last_name)            AS driver_name,
    COUNT(r.reservation_id)                       AS total_reservations,
    SUM(r.status IN ('COMPLETED', 'CHECKED_IN'))                AS honoured,
    SUM(r.status = 'CANCELLED')                      AS cancelled,
    SUM(r.status = 'NO_SHOW')                       AS no_shows,
    ROUND(SUM(TIMESTAMPDIFF(MINUTE, r.start_time, r.end_time)
         / 60 * r.locked_hourly_rate), 2)         AS booked_value,
    ROUND(100 * SUM(r.status IN ('COMPLETED', 'CHECKED_IN'))
         / NULLIF(SUM(r.status <> 'CONFIRMED'), 0), 1) AS reliability_pct
 FROM DRIVER d
 JOIN RESERVATION r ON r.driver_id = d.driver_id
 GROUP BY d.driver_id, d.first_name, d.last_name
 ORDER BY reliability_pct IS NULL, reliability_pct ASC, total_reservations DESC;

SELECT * FROM v_driver_reservation_record;

