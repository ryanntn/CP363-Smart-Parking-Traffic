
USE smart_parking_perf;

-- =====================================================
-- SECTION 1: GENERATE 100,000 PARKING SESSIONS
-- Run once only
-- =====================================================

-- Uses existing vehicle, lot, and space combinations.
-- Does not modify smart_parking_traffic.

INSERT INTO PARKING_SESSION
    (vehicle_id, lot_id, space_number,
     entry_time, exit_time, status, total_fee)
SELECT
    base.vehicle_id,
    base.lot_id,
    base.space_number,
    DATE_ADD(
        '2026-01-01 08:00:00',
        INTERVAL n.seq MINUTE
    ),
    DATE_ADD(
        '2026-01-01 10:00:00',
        INTERVAL n.seq MINUTE
    ),
    'COMPLETED',
    ROUND(5 + MOD(n.seq, 20) * 1.5, 2)
FROM (
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY a.n, b.n, c.n, d.n, e.n
        ) AS seq
    FROM
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) a
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) b
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) c
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) d
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) e
) n
JOIN (
    SELECT
        vehicle_id,
        lot_id,
        space_number,
        ROW_NUMBER() OVER (
            ORDER BY session_id
        ) AS rn
    FROM smart_parking_traffic.PARKING_SESSION
) base
    ON base.rn = MOD(n.seq - 1, 20) + 1;


-- =====================================================
-- SECTION 2: GENERATE 100,000 PAYMENTS
-- Run once only
-- =====================================================

INSERT INTO PAYMENT
    (session_id, amount, payment_method, status, paid_at)
SELECT
    ps.session_id,
    ps.total_fee,
    CASE MOD(ps.session_id, 3)
        WHEN 0 THEN 'CREDIT'
        WHEN 1 THEN 'DEBIT'
        ELSE 'CASH'
    END,
    'COMPLETED',
    ps.exit_time
FROM PARKING_SESSION ps
WHERE ps.session_id > 20
  AND NOT EXISTS (
      SELECT 1
      FROM PAYMENT p
      WHERE p.session_id = ps.session_id
  );


-- =====================================================
-- SECTION 3: GENERATE 100,000 TRAFFIC READINGS
-- Run once only
-- =====================================================

INSERT INTO TRAFFIC_READING
    (sensor_id, recorded_at, vehicle_count,
     avg_speed_kmh, congestion_level)
SELECT
    base.sensor_id,
    DATE_ADD(
        '2026-01-01 00:00:00',
        INTERVAL n.seq * 5 MINUTE
    ),
    10 + MOD(n.seq, 150),
    ROUND(15 + MOD(n.seq, 65), 2),
    CASE
        WHEN MOD(n.seq, 150) >= 100 THEN 'HIGH'
        WHEN MOD(n.seq, 150) >= 50 THEN 'MEDIUM'
        ELSE 'LOW'
    END
FROM (
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY a.n, b.n, c.n, d.n, e.n
        ) AS seq
    FROM
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) a
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) b
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) c
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) d
    CROSS JOIN
        (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2
         UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6
         UNION ALL SELECT 7 UNION ALL SELECT 8
         UNION ALL SELECT 9) e
) n
JOIN (
    SELECT
        sensor_id,
        ROW_NUMBER() OVER (
            ORDER BY sensor_id
        ) AS rn
    FROM SENSOR
) base
    ON base.rn = MOD(
        n.seq - 1,
        (SELECT COUNT(*) FROM SENSOR)
    ) + 1;


-- =====================================================
-- SECTION 4: VERIFY PERFORMANCE DATASET
-- Safe to run multiple times
-- =====================================================

SELECT 'PARKING_SESSION' AS table_name,
       COUNT(*) AS total_rows
FROM PARKING_SESSION

UNION ALL

SELECT 'PAYMENT', COUNT(*)
FROM PAYMENT

UNION ALL

SELECT 'TRAFFIC_READING', COUNT(*)
FROM TRAFFIC_READING;
