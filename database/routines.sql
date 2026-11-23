USE smart_parking_traffic;

-- ============================================
-- USER-DEFINED FUNCTIONS
-- ============================================

-- Function 1: Calculate parking fees

DROP FUNCTION IF EXISTS fn_parking_fee;

CREATE FUNCTION fn_parking_fee(
    p_entry DATETIME,
    p_exit DATETIME,
    p_hourly_rate DECIMAL(8,2)
)
RETURNS DECIMAL(8,2)
DETERMINISTIC
NO SQL
RETURN CASE
    WHEN p_entry IS NULL
      OR p_exit IS NULL
      OR p_hourly_rate IS NULL
    THEN NULL
    WHEN p_exit <= p_entry
    THEN 0.00
    ELSE CEIL(
        TIMESTAMPDIFF(SECOND, p_entry, p_exit) / 1800
    ) * (p_hourly_rate / 2)
END;


-- Function 2: Calculate completed payment totals

DROP FUNCTION IF EXISTS fn_collected_amount;

CREATE FUNCTION fn_collected_amount(
    p_session_id INT
)
RETURNS DECIMAL(10,2)
READS SQL DATA
RETURN (
    SELECT COALESCE(SUM(amount), 0)
    FROM PAYMENT
    WHERE session_id = p_session_id
      AND status = 'COMPLETED'
);


-- Function 3: Calculate traffic congestion severity

CREATE FUNCTION fn_congestion_index(
    p_vehicle_count INT,
    p_threshold INT,
    p_avg_speed DECIMAL(6,2)
)
RETURNS DECIMAL(8,1)
DETERMINISTIC
NO SQL
RETURN CASE
    WHEN p_vehicle_count IS NULL
      OR p_threshold IS NULL
      OR p_avg_speed IS NULL
      OR p_threshold <= 0
    THEN NULL
    ELSE ROUND(
        (p_vehicle_count * 100.0 / p_threshold)
        + (GREATEST(0, 30 - p_avg_speed) * 0.5),
        1
    )
END;

-- Stored Procedure: Close Parking Session

DROP PROCEDURE IF EXISTS sp_close_session;

CREATE PROCEDURE sp_close_session(
    IN p_session_id INT,
    IN p_exit_time DATETIME
)
UPDATE PARKING_SESSION ps
JOIN PARKING_LOT pl ON ps.lot_id = pl.lot_id
SET
    ps.exit_time = p_exit_time,
    ps.total_fee = fn_parking_fee(
        ps.entry_time,
        p_exit_time,
        pl.hourly_rate
    ),
    ps.status = 'COMPLETED'
WHERE ps.session_id = p_session_id
  AND ps.status = 'ACTIVE'
  AND p_exit_time > ps.entry_time;


-- Stored Procedure 2: Daily Parking Lot Report

DROP PROCEDURE IF EXISTS sp_lot_daily_report;

DELIMITER $$

CREATE PROCEDURE sp_lot_daily_report(
    IN p_lot_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM PARKING_LOT
        WHERE lot_id = p_lot_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Parking lot not found';
    END IF;

    IF p_start_date IS NULL
       OR p_end_date IS NULL
       OR p_start_date > p_end_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid date range';
    END IF;

    SELECT
        DATE(ps.exit_time) AS day,
        COUNT(*) AS finished_sessions,
        ROUND(SUM(
            TIMESTAMPDIFF(
                SECOND, ps.entry_time, ps.exit_time
            ) / 3600
        ), 1) AS hours_parked,
        ROUND(SUM(ps.total_fee), 2) AS billed,
        ROUND(SUM(
            fn_collected_amount(ps.session_id)
        ), 2) AS collected,
        SUM(ps.status = 'OVERSTAY') AS overstays
    FROM PARKING_SESSION ps
    WHERE ps.lot_id = p_lot_id
      AND ps.exit_time >= p_start_date
      AND ps.exit_time < DATE_ADD(
          p_end_date, INTERVAL 1 DAY
      )
      AND ps.status IN ('COMPLETED', 'OVERSTAY')
    GROUP BY DATE(ps.exit_time)
    ORDER BY day;
END$$

DELIMITER ;


-- Stored Procedure 3: Expire Stale Reservations

DROP PROCEDURE IF EXISTS sp_expire_stale_reservations;

CREATE PROCEDURE sp_expire_stale_reservations()
UPDATE RESERVATION r
SET r.status = 'NO_SHOW'
WHERE r.status = 'CONFIRMED'
  AND r.end_time < NOW()
  AND NOT EXISTS (
      SELECT 1
      FROM PARKING_SESSION ps
      JOIN VEHICLE v
          ON v.vehicle_id = ps.vehicle_id
      JOIN REGISTERS reg
          ON reg.vehicle_id = v.vehicle_id
      WHERE reg.driver_id = r.driver_id
        AND ps.lot_id = r.lot_id
        AND ps.space_number = r.space_number
        AND ps.entry_time BETWEEN r.start_time AND r.end_time
  );