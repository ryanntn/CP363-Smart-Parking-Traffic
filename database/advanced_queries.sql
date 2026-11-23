
USE smart_parking_traffic;

-- =========================================================
-- A1: RESERVATION VS ACTUAL PARKING
-- CTE, multiple joins, conditional aggregation, UDF
-- =========================================================

WITH booking_matches AS (
    SELECT
        r.reservation_id,
        r.lot_id,
        r.end_time AS booked_end,
        ps.session_id,
        ps.entry_time,
        ps.exit_time,
        ps.total_fee,
        l.hourly_rate,
        ROW_NUMBER() OVER (
            PARTITION BY r.reservation_id
            ORDER BY ps.entry_time, ps.session_id
        ) AS match_number
    FROM RESERVATION r
    JOIN PARKING_LOT l
        ON l.lot_id = r.lot_id
    LEFT JOIN REGISTERS rg
        ON rg.driver_id = r.driver_id
    LEFT JOIN PARKING_SESSION ps
        ON ps.vehicle_id = rg.vehicle_id
        AND ps.lot_id = r.lot_id
        AND ps.space_number = r.space_number
        AND ps.entry_time >= r.start_time
        AND ps.entry_time < r.end_time
),
booking_summary AS (
    SELECT *
    FROM booking_matches
    WHERE match_number = 1
)
SELECT
    l.lot_name AS parking_lot,
    COUNT(*) AS bookings,
    COUNT(b.session_id) AS showed_up,
    ROUND(
        100.0 * COUNT(b.session_id) / COUNT(*), 1
    ) AS show_up_pct,
    SUM(
        CASE
            WHEN b.exit_time > b.booked_end THEN 1
            ELSE 0
        END
    ) AS left_late,
    ROUND(AVG(
        CASE
            WHEN b.exit_time > b.booked_end
            THEN TIMESTAMPDIFF(
                MINUTE, b.booked_end, b.exit_time
            )
        END
    ), 1) AS avg_minutes_late,
    SUM(
        CASE
            WHEN b.exit_time IS NOT NULL
             AND b.total_fee IS NOT NULL
             AND b.total_fee <> fn_parking_fee(
                 b.entry_time,
                 b.exit_time,
                 b.hourly_rate
             )
            THEN 1 ELSE 0
        END
    ) AS fee_mismatches
FROM booking_summary b
JOIN PARKING_LOT l ON l.lot_id = b.lot_id
GROUP BY l.lot_id, l.lot_name
HAVING COUNT(*) > 0
ORDER BY show_up_pct, l.lot_name;


-- =========================================================
-- A2: DAILY REVENUE TREND PER LOT
-- CTE, SUM OVER, LAG, moving average
-- =========================================================

WITH daily_revenue AS (
    SELECT
        ps.lot_id,
        DATE(p.paid_at) AS payment_day,
        COUNT(DISTINCT ps.session_id) AS paid_sessions,
        SUM(p.amount) AS revenue
    FROM PAYMENT p
    JOIN PARKING_SESSION ps
        ON ps.session_id = p.session_id
    WHERE p.status = 'COMPLETED'
    GROUP BY ps.lot_id, DATE(p.paid_at)
),
revenue_trends AS (
    SELECT
        lot_id,
        payment_day,
        paid_sessions,
        revenue,
        SUM(revenue) OVER (
            PARTITION BY lot_id
            ORDER BY payment_day
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS running_total,
        AVG(revenue) OVER (
            PARTITION BY lot_id
            ORDER BY payment_day
            ROWS BETWEEN 1 PRECEDING
            AND CURRENT ROW
        ) AS moving_avg_2day,
        LAG(revenue) OVER (
            PARTITION BY lot_id
            ORDER BY payment_day
        ) AS previous_revenue
    FROM daily_revenue
)
SELECT
    l.lot_name AS parking_lot,
    rt.payment_day AS day,
    rt.paid_sessions,
    ROUND(rt.revenue, 2) AS revenue,
    ROUND(rt.running_total, 2) AS running_total,
    ROUND(rt.moving_avg_2day, 2) AS moving_avg_2day,
    ROUND(
        100.0 * (rt.revenue - rt.previous_revenue)
        / NULLIF(rt.previous_revenue, 0), 1
    ) AS change_pct
FROM revenue_trends rt
JOIN PARKING_LOT l ON l.lot_id = rt.lot_id
ORDER BY l.lot_name, rt.payment_day;


-- =========================================================
-- A3: DRIVER USAGE SEGMENTATION
-- LEFT JOIN, NTILE, PERCENT_RANK, UDF
-- =========================================================

WITH driver_usage AS (
    SELECT
        d.driver_id,
        CONCAT(d.first_name, ' ', d.last_name)
            AS driver_name,
        COUNT(DISTINCT ps.session_id) AS visits,
        COUNT(DISTINCT ps.lot_id) AS lots_used,
        ROUND(
            COALESCE(SUM(
                CASE
                    WHEN ps.exit_time IS NOT NULL
                    THEN TIMESTAMPDIFF(
                        MINUTE, ps.entry_time, ps.exit_time
                    ) / 60.0
                    ELSE 0
                END
            ), 0), 1
        ) AS hours_parked,
        COALESCE(SUM(
            fn_collected_amount(ps.session_id)
        ), 0) AS total_spent
    FROM DRIVER d
    LEFT JOIN REGISTERS rg
        ON rg.driver_id = d.driver_id
    LEFT JOIN PARKING_SESSION ps
        ON ps.vehicle_id = rg.vehicle_id
    GROUP BY d.driver_id, d.first_name, d.last_name
),
ranked_drivers AS (
    SELECT
        driver_usage.*,
        NTILE(4) OVER (
            ORDER BY hours_parked DESC, driver_id
        ) AS usage_quartile,
        PERCENT_RANK() OVER (
            ORDER BY hours_parked
        ) AS driver_percentile
    FROM driver_usage
)
SELECT
    driver_name,
    visits,
    lots_used,
    hours_parked,
    ROUND(total_spent, 2) AS total_spent,
    usage_quartile,
    ROUND(driver_percentile, 2) AS driver_percentile,
    CASE usage_quartile
        WHEN 1 THEN 'Heavy user'
        WHEN 2 THEN 'Regular'
        WHEN 3 THEN 'Occasional'
        ELSE 'Light user'
    END AS user_segment
FROM ranked_drivers
ORDER BY hours_parked DESC, driver_name;
  

-- =========================================================
-- A4: CONGESTION ESCALATION
-- LAG, ROW_NUMBER, congestion UDF
-- =========================================================

WITH traffic_history AS (
    SELECT
        i.intersection_id,
        i.intersection_name,
        i.congestion_threshold,
        s.sensor_id,
        tr.recorded_at,
        tr.vehicle_count,
        tr.avg_speed_kmh,
        LAG(tr.vehicle_count, 1) OVER (
            PARTITION BY tr.sensor_id
            ORDER BY tr.recorded_at
        ) AS previous_count,
        LAG(tr.vehicle_count, 2) OVER (
            PARTITION BY tr.sensor_id
            ORDER BY tr.recorded_at
        ) AS two_readings_ago
    FROM TRAFFIC_READING tr
    JOIN SENSOR s ON s.sensor_id = tr.sensor_id
    JOIN INTERSECTION i
        ON i.intersection_id = s.intersection_id
),
escalations AS (
    SELECT
        *,
        fn_congestion_index(
            vehicle_count,
            congestion_threshold,
            avg_speed_kmh
        ) AS congestion_index
    FROM traffic_history
    WHERE vehicle_count > previous_count
      AND previous_count > two_readings_ago
),
ranked_escalations AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY intersection_id
            ORDER BY congestion_index DESC, recorded_at DESC
        ) AS severity_rank
    FROM escalations
)
SELECT
    intersection_name,
    sensor_id,
    recorded_at AS worst_escalation_at,
    two_readings_ago,
    previous_count,
    vehicle_count,
    avg_speed_kmh,
    ROUND(congestion_index, 1) AS congestion_index
FROM ranked_escalations
WHERE severity_rank = 1
ORDER BY congestion_index DESC;


-- =========================================================
-- A5: GARAGE-ONLY VEHICLES
-- EXCEPT set difference, derived table, joins
-- MySQL 8.0.31 or newer
-- =========================================================

SELECT
    v.plate_number AS plate,
    CONCAT(v.make, ' ', v.model) AS vehicle,
    CONCAT(d.first_name, ' ', d.last_name)
        AS primary_owner,
    d.email
FROM VEHICLE v
JOIN REGISTERS rg
    ON rg.vehicle_id = v.vehicle_id
   AND rg.is_primary_owner = TRUE
JOIN DRIVER d
    ON d.driver_id = rg.driver_id
JOIN (
    SELECT ps.vehicle_id
    FROM PARKING_SESSION ps
    JOIN PARKING_LOT l ON l.lot_id = ps.lot_id
    WHERE l.lot_type = 'GARAGE'

    EXCEPT

    SELECT ps.vehicle_id
    FROM PARKING_SESSION ps
    JOIN PARKING_LOT l ON l.lot_id = ps.lot_id
    WHERE l.lot_type = 'SURFACE'
) AS garage_only
    ON garage_only.vehicle_id = v.vehicle_id
ORDER BY v.plate_number;


-- =========================================================
-- A6: SUPPORT TIMELINE FOR DECLINED PAYMENTS
-- EXISTS, UNION ALL, ROW_NUMBER, LAG
-- =========================================================

WITH affected_drivers AS (
    SELECT DISTINCT d.driver_id
    FROM DRIVER d
    WHERE EXISTS (
        SELECT 1
        FROM REGISTERS rg
        JOIN PARKING_SESSION ps
            ON ps.vehicle_id = rg.vehicle_id
        JOIN PAYMENT p
            ON p.session_id = ps.session_id
        WHERE rg.driver_id = d.driver_id
          AND p.status = 'FAILED'
    )
),
driver_events AS (
    SELECT
        d.driver_id,
        CONCAT(d.first_name, ' ', d.last_name)
            AS driver_name,
        r.start_time AS event_time,
        'RESERVATION' AS event_type,
        CONCAT('#', r.reservation_id, ' ',
               r.status, ' ', r.space_number) AS detail
    FROM affected_drivers ad
    JOIN DRIVER d ON d.driver_id = ad.driver_id
    JOIN RESERVATION r ON r.driver_id = d.driver_id

    UNION ALL

    SELECT
        d.driver_id,
        CONCAT(d.first_name, ' ', d.last_name),
        ps.entry_time,
        'ENTRY',
        CONCAT('session #', ps.session_id,
               ' lot ', ps.lot_id,
               ' ', ps.space_number)
    FROM affected_drivers ad
    JOIN DRIVER d ON d.driver_id = ad.driver_id
    JOIN REGISTERS rg ON rg.driver_id = d.driver_id
    JOIN PARKING_SESSION ps
        ON ps.vehicle_id = rg.vehicle_id

    UNION ALL

    SELECT
        d.driver_id,
        CONCAT(d.first_name, ' ', d.last_name),
        p.paid_at,
        'PAYMENT',
        CONCAT('session #', ps.session_id,
               ' ', p.payment_method,
               ' ', p.status,
               ' $', p.amount)
    FROM affected_drivers ad
    JOIN DRIVER d ON d.driver_id = ad.driver_id
    JOIN REGISTERS rg ON rg.driver_id = d.driver_id
    JOIN PARKING_SESSION ps
        ON ps.vehicle_id = rg.vehicle_id
    JOIN PAYMENT p ON p.session_id = ps.session_id
),
ordered_events AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY driver_id
            ORDER BY event_time, event_type, detail
        ) AS step_number,
        LAG(event_time) OVER (
            PARTITION BY driver_id
            ORDER BY event_time, event_type, detail
        ) AS previous_event_time
    FROM driver_events
)
SELECT
    driver_name,
    step_number,
    event_time,
    event_type,
    detail,
    TIMESTAMPDIFF(
        MINUTE, previous_event_time, event_time
    ) AS minutes_since_previous
FROM ordered_events
ORDER BY driver_name, step_number;


-- =========================================================
-- A7: PEAK-HOUR OCCUPANCY PER LOT
-- Recursive CTE, interval overlap, RANK
-- =========================================================

WITH RECURSIVE hours AS (
    SELECT CAST('2026-10-12 00:00:00' AS DATETIME)
        AS hour_start

    UNION ALL

    SELECT hour_start + INTERVAL 1 HOUR
    FROM hours
    WHERE hour_start < '2026-10-17 23:00:00'
),
lot_capacity AS (
    SELECT
        lot_id,
        COUNT(*) AS active_spaces
    FROM PARKING_SPACE
    WHERE status = 'ACTIVE'
    GROUP BY lot_id
),
hourly_occupancy AS (
    SELECT
        l.lot_id,
        l.lot_name,
        h.hour_start,
        COUNT(DISTINCT ps.session_id) AS cars_present
    FROM PARKING_LOT l
    CROSS JOIN hours h
    LEFT JOIN PARKING_SESSION ps
        ON ps.lot_id = l.lot_id
       AND ps.entry_time < h.hour_start + INTERVAL 1 HOUR
       AND (
           ps.exit_time > h.hour_start
           OR ps.exit_time IS NULL
       )
    GROUP BY l.lot_id, l.lot_name, h.hour_start
),
ranked_hours AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY lot_id
            ORDER BY cars_present DESC
        ) AS occupancy_rank
    FROM hourly_occupancy
)
SELECT
    rh.lot_name AS parking_lot,
    MIN(rh.hour_start) AS first_peak_hour,
    COUNT(*) AS hours_at_peak,
    MAX(rh.cars_present) AS cars_at_peak,
    lc.active_spaces,
    ROUND(
        100.0 * MAX(rh.cars_present)
        / NULLIF(lc.active_spaces, 0), 1
    ) AS peak_occupancy_pct
FROM ranked_hours rh
JOIN lot_capacity lc ON lc.lot_id = rh.lot_id
WHERE rh.occupancy_rank = 1
GROUP BY rh.lot_id, rh.lot_name, lc.active_spaces
ORDER BY peak_occupancy_pct DESC, rh.lot_name;


-- =========================================================
-- A8: PARKING SPACE SCORECARD
-- DENSE_RANK, AVG OVER, EXISTS, UDF
-- =========================================================

WITH space_stats AS (
    SELECT
        sp.lot_id,
        sp.space_number,
        sp.space_type,
        sp.status AS space_status,
        COUNT(DISTINCT ps.session_id) AS sessions,
        COALESCE(
            SUM(fn_collected_amount(ps.session_id)), 0
        ) AS collected
    FROM PARKING_SPACE sp
    LEFT JOIN PARKING_SESSION ps
        ON ps.lot_id = sp.lot_id
       AND ps.space_number = sp.space_number
    GROUP BY
        sp.lot_id,
        sp.space_number,
        sp.space_type,
        sp.status
),
space_rankings AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY lot_id
            ORDER BY collected DESC
        ) AS rank_in_lot,
        AVG(collected) OVER (
            PARTITION BY lot_id
        ) AS lot_average
    FROM space_stats
)
SELECT
    l.lot_name AS parking_lot,
    sr.space_number,
    sr.space_type,
    sr.sessions,
    ROUND(sr.collected, 2) AS collected,
    sr.rank_in_lot,
    ROUND(
        sr.collected - sr.lot_average, 2
    ) AS vs_lot_average,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM RESERVATION r
            WHERE r.lot_id = sr.lot_id
              AND r.space_number = sr.space_number
        )
        THEN 'Yes'
        ELSE 'No'
    END AS ever_reserved,
    CASE
        WHEN sr.space_status <> 'ACTIVE'
            THEN 'OUT OF SERVICE'
        WHEN sr.sessions = 0
            THEN 'UNUSED'
        ELSE 'OK'
    END AS space_flag
FROM space_rankings sr
JOIN PARKING_LOT l ON l.lot_id = sr.lot_id
ORDER BY l.lot_name, sr.rank_in_lot, sr.space_number;
