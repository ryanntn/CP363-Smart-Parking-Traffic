
-- =====================================================
-- QUERY OPTIMIZATION: PARKING SESSION INDEX
-- =====================================================

-- Optimization:
-- Composite index on (status, lot_id)
-- Improves filtering and grouping of parking sessions.


-- =====================================================
-- TEST 1: ORIGINAL DATABASE
-- =====================================================

USE smart_parking_traffic;

-- Dataset: 20 parking sessions
--
-- Before optimization: 0.134 ms
-- After optimization:  0.0544 ms
--
-- Observed improvement: approximately 59.4%
-- Speedup: approximately 2.46x
--
-- The index reduced the number of rows examined
-- from 20 to 16.

-- Index already created:
-- CREATE INDEX idx_session_status_lot
-- ON PARKING_SESSION(status, lot_id);

EXPLAIN ANALYZE
SELECT
    ps.lot_id,
    COUNT(*) AS total_sessions,
    SUM(ps.total_fee) AS total_revenue
FROM PARKING_SESSION ps
WHERE ps.status = 'COMPLETED'
GROUP BY ps.lot_id;


-- =====================================================
-- TEST 2: PERFORMANCE DATABASE
-- =====================================================

USE smart_parking_perf;

-- Dataset: 100,020 parking sessions
--
-- Without index: 122 ms
-- With index:    117 ms
--
-- Observed improvement: approximately 4.1%
--
-- Without the index, MySQL scanned approximately
-- 100,020 rows.
--
-- With the composite index, MySQL performed an index
-- lookup for approximately 100,016 completed sessions.
--
-- The improvement was smaller because almost every
-- session had status = 'COMPLETED', making the index
-- less selective.
--
-- Note: These are single-run measurements.
-- Repeated testing is needed to confirm the improvement.

-- Index already created and visible:
-- CREATE INDEX idx_session_status_lot
-- ON PARKING_SESSION(status, lot_id);

EXPLAIN ANALYZE
SELECT
    ps.lot_id,
    COUNT(*) AS total_sessions,
    SUM(ps.total_fee) AS total_revenue
FROM PARKING_SESSION ps
WHERE ps.status = 'COMPLETED'
GROUP BY ps.lot_id;

-- =====================================================
-- TEST 3: TRAFFIC READING INDEX OPTIMIZATION
-- =====================================================

-- Dataset: 100,028 traffic readings
--
-- Optimization:
-- Composite index on (congestion_level, sensor_id)
--
-- Before optimization: 103 ms
-- After optimization:  63.8 ms
--
-- Observed performance improvement: approximately 38.1%
--
-- Rows examined before: 100,028
-- Rows examined after:   33,301
--
-- The composite index allows MySQL to directly locate
-- readings with HIGH congestion instead of scanning
-- the entire table.
--
-- Note: Results are based on single executions.

-- Index already created:
-- CREATE INDEX idx_traffic_congestion_sensor
-- ON TRAFFIC_READING(congestion_level, sensor_id);

EXPLAIN ANALYZE
SELECT
    sensor_id,
    COUNT(*) AS total_readings,
    AVG(avg_speed_kmh) AS average_speed
FROM TRAFFIC_READING
WHERE congestion_level = 'HIGH'
GROUP BY sensor_id;

-- =====================================================
-- TEST 4: PAYMENT METHOD INDEX OPTIMIZATION
-- =====================================================

-- Dataset: 100,020 payments
--
-- Optimization:
-- Index on payment_method
--
-- Before optimization: 45.3 ms
-- After optimization:  49.0 ms
--
-- Observed performance change: 8.2% slower
--
-- Rows examined before: 100,020
-- Rows examined after:   33,334
--
-- Although the index reduced the number of rows examined,
-- the execution time increased slightly.
--
-- This demonstrates that indexes do not always improve
-- query performance, especially when many rows match
-- the filtering condition.
--
-- Note: Results are based on single executions.

-- Index already created:
-- CREATE INDEX idx_payment_method
-- ON PAYMENT(payment_method);

EXPLAIN ANALYZE
SELECT
    payment_method,
    COUNT(*) AS total_payments,
    SUM(amount) AS total_revenue
FROM PAYMENT
WHERE payment_method = 'CREDIT'
GROUP BY payment_method;

-- =====================================================
-- TEST 5: PARKING SESSION REVENUE OPTIMIZATION
-- =====================================================

-- Dataset: 100,020 parking sessions
--
-- Optimization:
-- Composite index on (total_fee, lot_id)
--
-- Before optimization: 101 ms
-- After optimization:  34.4 ms
--
-- Observed performance improvement: approximately 65.9%
-- Speedup: approximately 2.94x
--
-- Rows examined before: 100,020
-- Rows examined after:   30,002
--
-- The composite index allows MySQL to use a covering
-- index range scan instead of scanning all sessions.
--
-- This improves performance because the index contains
-- the columns needed for filtering, grouping, and
-- calculating total revenue.
--
-- Note: Results are based on single executions.

-- Index already created:
-- CREATE INDEX idx_session_fee_lot
-- ON PARKING_SESSION(total_fee, lot_id);

EXPLAIN ANALYZE
SELECT
    lot_id,
    COUNT(*) AS total_sessions,
    SUM(total_fee) AS total_revenue
FROM PARKING_SESSION
WHERE total_fee >= 25
GROUP BY lot_id;

-- =====================================================
-- TEST 6: PAYMENT DATE INDEX OPTIMIZATION
-- =====================================================

-- Dataset: 100,020 payments
--
-- Optimization:
-- Composite index on (paid_at, amount)
--
-- Before optimization: 57.7 ms
-- After optimization:  34.0 ms
--
-- Observed performance improvement: approximately 41.1%
--
-- Rows examined before: 100,020
-- Rows examined after:   40,320
--
-- The composite index allows MySQL to use a covering
-- index range scan to retrieve payments within the
-- specified date range.
--
-- This reduces the number of rows examined and
-- improves revenue reporting performance.
--
-- Note: Results are based on single executions.

-- Index already created:
-- CREATE INDEX idx_payment_date_amount
-- ON PAYMENT(paid_at, amount);

EXPLAIN ANALYZE
SELECT
    DATE(paid_at) AS payment_date,
    COUNT(*) AS total_payments,
    SUM(amount) AS total_revenue
FROM PAYMENT
WHERE paid_at >= '2026-02-01'
  AND paid_at < '2026-03-01'
GROUP BY DATE(paid_at)
ORDER BY payment_date;