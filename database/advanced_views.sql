USE smart_parking_traffic;

-- =====================================================
-- VIEW 1: LIVE PARKING LOT STATUS
-- Subqueries in SELECT
-- =====================================================

CREATE OR REPLACE VIEW v_lot_live_status AS
SELECT
    l.lot_id,
    l.lot_name,
    l.lot_type,

    (SELECT COUNT(*)
     FROM PARKING_SPACE sp
     WHERE sp.lot_id = l.lot_id
       AND sp.status = 'ACTIVE'
    ) AS active_spaces,

    (SELECT COUNT(*)
     FROM PARKING_SESSION ps
     WHERE ps.lot_id = l.lot_id
       AND ps.status = 'ACTIVE'
    ) AS parked_now,

    (SELECT COUNT(*)
     FROM RESERVATION r
     WHERE r.lot_id = l.lot_id
       AND r.status IN ('CONFIRMED', 'CHECKED_IN')
    ) AS open_reservations,

    (SELECT ROUND(AVG(ps.total_fee), 2)
     FROM PARKING_SESSION ps
     WHERE ps.lot_id = l.lot_id
       AND ps.exit_time IS NOT NULL
    ) AS avg_fee

FROM PARKING_LOT l;


-- =====================================================
-- VIEW 2: DRIVER VALUE
-- Subquery in FROM
-- =====================================================

CREATE OR REPLACE VIEW v_driver_value AS
SELECT
    d.driver_id,
    CONCAT(d.first_name, ' ', d.last_name) AS driver_name,
    COUNT(DISTINCT rg.vehicle_id) AS vehicles,
    COALESCE(SUM(vs.visits), 0) AS visits,
    ROUND(COALESCE(SUM(vs.collected), 0), 2) AS collected,
    COALESCE(SUM(vs.failed_payments), 0) AS failed_payments,

    CASE
        WHEN COALESCE(SUM(vs.collected), 0) >= 30
            THEN 'GOLD'
        WHEN COALESCE(SUM(vs.collected), 0) >= 10
            THEN 'SILVER'
        ELSE 'BRONZE'
    END AS tier

FROM DRIVER d
LEFT JOIN REGISTERS rg
    ON rg.driver_id = d.driver_id
LEFT JOIN (
    SELECT
        v.vehicle_id,
        COUNT(DISTINCT ps.session_id) AS visits,
        COALESCE(SUM(
            CASE
                WHEN p.status = 'COMPLETED'
                THEN p.amount
                ELSE 0
            END
        ), 0) AS collected,
        SUM(
            CASE
                WHEN p.status = 'FAILED'
                THEN 1
                ELSE 0
            END
        ) AS failed_payments
    FROM VEHICLE v
    LEFT JOIN PARKING_SESSION ps
        ON ps.vehicle_id = v.vehicle_id
    LEFT JOIN PAYMENT p
        ON p.session_id = ps.session_id
    GROUP BY v.vehicle_id
) vs
    ON vs.vehicle_id = rg.vehicle_id

GROUP BY d.driver_id, d.first_name, d.last_name;


-- =====================================================
-- VIEW 3: GARAGE REGULARS
-- Subquery in WHERE
-- =====================================================

CREATE OR REPLACE VIEW v_garage_regulars AS
SELECT
    d.driver_id,
    CONCAT(d.first_name, ' ', d.last_name) AS driver_name,
    d.email,
    d.phone
FROM DRIVER d
WHERE d.driver_id IN (
    SELECT rg.driver_id
    FROM REGISTERS rg
    JOIN PARKING_SESSION ps
        ON ps.vehicle_id = rg.vehicle_id
    JOIN PARKING_LOT l
        ON l.lot_id = ps.lot_id
    WHERE l.lot_type = 'GARAGE'
    GROUP BY rg.driver_id
    HAVING COUNT(DISTINCT ps.session_id) >= 2
);


-- =====================================================
-- TEST ALL THREE VIEWS
-- =====================================================

SELECT * FROM v_lot_live_status;

SELECT * FROM v_driver_value
ORDER BY collected DESC;

SELECT * FROM v_garage_regulars
ORDER BY driver_name;