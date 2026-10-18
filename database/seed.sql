USE smart_parking_traffic;

INSERT INTO DRIVER
(first_name, last_name, email, phone)
VALUES
('Ryan', 'Tolentino', 'ryan.tolentino@example.com', '4165550101'),
('Emmad', 'Syed', 'emmad.syed@example.com', '6475550102'),
('Michael', 'Brown', 'michael.brown@example.com', '9055550103'),
('Emily', 'Davis', 'emily.davis@example.com', '5195550104'),
('Daniel', 'Kim', 'daniel.kim@example.com', '4165550105'),
('Olivia', 'Martin', 'olivia.martin@example.com', '6475550106'),
('Ethan', 'Taylor', 'ethan.taylor@example.com', '9055550107'),
('Sophia', 'Lee', 'sophia.lee@example.com', '5195550108'),
('Noah', 'Anderson', 'noah.anderson@example.com', '4165550109'),
('Ava', 'Thompson', 'ava.thompson@example.com', '6475550110');

SELECT * FROM DRIVER;

INSERT INTO VEHICLE
(plate_number, plate_province, make, model)
VALUES
('ABCD123', 'ON', 'Toyota', 'Corolla'),
('EFGH456', 'ON', 'Honda', 'Civic'),
('JKLM789', 'ON', 'Tesla', 'Model 3'),
('NPQR234', 'ON', 'Ford', 'Escape'),
('STUV567', 'ON', 'Hyundai', 'Elantra'),
('WXYZ890', 'ON', 'BMW', '330i'),
('BCDE345', 'ON', 'Toyota', 'RAV4'),
('FGHJ678', 'ON', 'Kia', 'Sportage'),
('KLMN901', 'ON', 'Mazda', 'CX-5'),
('PQRS432', 'ON', 'Nissan', 'Altima');

SELECT * FROM VEHICLE;

INSERT INTO REGISTERS
(driver_id, vehicle_id, is_primary_owner)
VALUES
(1, 1, TRUE),
(2, 2, TRUE),
(3, 3, TRUE),
(4, 4, TRUE),
(5, 5, TRUE),
(6, 6, TRUE),
(7, 7, TRUE),
(8, 8, TRUE),
(9, 9, TRUE),
(10, 10, TRUE),
(1, 7, FALSE),
(2, 3, FALSE);

SELECT * FROM REGISTERS;

INSERT INTO PARKING_LOT
(lot_name, address, lot_type, hourly_rate)
VALUES
('Downtown Waterloo Parking',
 '100 King Street S, Waterloo, ON',
 'PUBLIC', 3.50),

('Laurier University Parking',
 '75 University Avenue W, Waterloo, ON',
 'UNIVERSITY', 2.50),

('Uptown Waterloo Garage',
 '30 Caroline Street S, Waterloo, ON',
 'GARAGE', 4.00),

('Conestoga Mall Parking',
 '550 King Street N, Waterloo, ON',
 'SHOPPING', 0.00),

('Kitchener City Centre',
 '200 King Street W, Kitchener, ON',
 'PUBLIC', 3.00),

('Waterloo Corporate Parking',
 '400 Phillip Street, Waterloo, ON',
 'PRIVATE', 5.00);


SELECT * FROM PARKING_LOT;

 INSERT INTO PARKING_SPACE
(lot_id, space_number, level_number, space_type, status, is_covered)
VALUES
-- Lot 1: Downtown Waterloo
(1, 'A01', 0, 'STANDARD', 'ACTIVE', FALSE),
(1, 'A02', 0, 'EV', 'ACTIVE', FALSE),
(1, 'A03', 0, 'ACCESSIBLE', 'ACTIVE', FALSE),
(1, 'A04', 0, 'STANDARD', 'OUT_OF_SERVICE', FALSE),

-- Lot 2: Laurier University
(2, 'B01', 1, 'STANDARD', 'ACTIVE', TRUE),
(2, 'B02', 1, 'STANDARD', 'ACTIVE', TRUE),
(2, 'B03', 1, 'EV', 'ACTIVE', TRUE),
(2, 'B04', 1, 'ACCESSIBLE', 'ACTIVE', TRUE),

-- Lot 3: Uptown Waterloo Garage
(3, 'C01', 1, 'STANDARD', 'ACTIVE', TRUE),
(3, 'C02', 1, 'EV', 'ACTIVE', TRUE),
(3, 'C03', 2, 'STANDARD', 'ACTIVE', TRUE),
(3, 'C04', 2, 'MOTORCYCLE', 'ACTIVE', TRUE),

-- Lot 4: Conestoga Mall
(4, 'D01', 0, 'STANDARD', 'ACTIVE', FALSE),
(4, 'D02', 0, 'STANDARD', 'ACTIVE', FALSE),
(4, 'D03', 0, 'ACCESSIBLE', 'ACTIVE', FALSE),
(4, 'D04', 0, 'EV', 'OUT_OF_SERVICE', FALSE),

-- Lot 5: Kitchener City Centre
(5, 'E01', 1, 'STANDARD', 'ACTIVE', TRUE),
(5, 'E02', 1, 'EV', 'ACTIVE', TRUE),
(5, 'E03', 1, 'ACCESSIBLE', 'ACTIVE', TRUE),
(5, 'E04', 2, 'STANDARD', 'ACTIVE', TRUE),

-- Lot 6: Waterloo Corporate Parking
(6, 'F01', 0, 'STANDARD', 'ACTIVE', FALSE),
(6, 'F02', 0, 'EV', 'ACTIVE', FALSE),
(6, 'F03', 0, 'STANDARD', 'ACTIVE', FALSE),
(6, 'F04', 0, 'MOTORCYCLE', 'ACTIVE', FALSE);

SELECT * FROM PARKING_SPACE;

INSERT INTO RESERVATION
(driver_id, lot_id, space_number, start_time, end_time, status, locked_hourly_rate)
VALUES
(1, 1, 'A01', '2026-10-01 09:00:00', '2026-10-01 11:00:00', 'COMPLETED', 3.50),
(2, 1, 'A02', '2026-10-02 10:00:00', '2026-10-02 13:00:00', 'COMPLETED', 3.50),
(3, 2, 'B01', '2026-10-03 08:00:00', '2026-10-03 12:00:00', 'COMPLETED', 2.50),
(4, 2, 'B02', '2026-10-04 09:00:00', '2026-10-04 11:00:00', 'CANCELLED', 2.50),
(5, 3, 'C01', '2026-10-05 12:00:00', '2026-10-05 15:00:00', 'COMPLETED', 4.00),
(6, 3, 'C02', '2026-10-06 14:00:00', '2026-10-06 17:00:00', 'COMPLETED', 4.00),
(7, 4, 'D01', '2026-10-07 10:00:00', '2026-10-07 12:00:00', 'COMPLETED', 0.00),
(8, 4, 'D02', '2026-10-08 11:00:00', '2026-10-08 14:00:00', 'CANCELLED', 0.00),
(9, 5, 'E01', '2026-10-09 08:00:00', '2026-10-09 10:00:00', 'COMPLETED', 3.00),
(10, 5, 'E02', '2026-10-10 13:00:00', '2026-10-10 16:00:00', 'COMPLETED', 3.00),
(1, 6, 'F01', '2026-10-20 09:00:00', '2026-10-20 12:00:00', 'CONFIRMED', 5.00),
(2, 6, 'F02', '2026-10-21 10:00:00', '2026-10-21 13:00:00', 'CONFIRMED', 5.00),
(3, 1, 'A03', '2026-10-22 08:00:00', '2026-10-22 11:00:00', 'CONFIRMED', 3.50),
(4, 2, 'B03', '2026-10-23 09:00:00', '2026-10-23 12:00:00', 'CONFIRMED', 2.50),
(5, 3, 'C03', '2026-10-24 11:00:00', '2026-10-24 14:00:00', 'CONFIRMED', 4.00);

SELECT * FROM RESERVATION;

INSERT INTO PARKING_SESSION
(vehicle_id, lot_id, space_number, entry_time, exit_time, status, total_fee)
VALUES
(1, 1, 'A01', '2026-10-01 09:05:00', '2026-10-01 11:00:00', 'COMPLETED', 7.00),
(2, 1, 'A02', '2026-10-02 10:10:00', '2026-10-02 13:00:00', 'COMPLETED', 10.50),
(3, 2, 'B01', '2026-10-03 08:00:00', '2026-10-03 12:00:00', 'COMPLETED', 10.00),
(5, 3, 'C01', '2026-10-05 12:00:00', '2026-10-05 15:00:00', 'COMPLETED', 12.00),
(6, 3, 'C02', '2026-10-06 14:00:00', '2026-10-06 17:00:00', 'COMPLETED', 12.00),
(7, 4, 'D01', '2026-10-07 10:00:00', '2026-10-07 12:00:00', 'COMPLETED', 0.00),
(9, 5, 'E01', '2026-10-09 08:00:00', '2026-10-09 10:00:00', 'COMPLETED', 6.00),
(10, 5, 'E02', '2026-10-10 13:00:00', '2026-10-10 16:00:00', 'COMPLETED', 9.00),
(1, 2, 'B02', '2026-10-17 09:00:00', '2026-10-17 11:00:00', 'COMPLETED', 5.00),
(3, 3, 'C03', '2026-10-17 12:00:00', '2026-10-17 14:00:00', 'COMPLETED', 8.00),
(4, 6, 'F03', '2026-10-18 08:00:00', NULL, 'ACTIVE', NULL),
(8, 4, 'D03', '2026-10-18 09:00:00', NULL, 'ACTIVE', NULL);

SELECT * FROM PARKING_SESSION;

INSERT INTO PAYMENT
(session_id, amount, payment_method, status, paid_at)
VALUES
(1, 7.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-01 11:05:00'),
(2, 10.50, 'DEBIT_CARD', 'COMPLETED', '2026-10-02 13:05:00'),
(3, 10.00, 'MOBILE', 'COMPLETED', '2026-10-03 12:05:00'),
(4, 12.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-05 15:05:00'),
(5, 12.00, 'DEBIT_CARD', 'COMPLETED', '2026-10-06 17:05:00'),
(6, 0.00, 'MOBILE', 'COMPLETED', '2026-10-07 12:05:00'),
(7, 6.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-09 10:05:00'),
(8, 9.00, 'DEBIT_CARD', 'COMPLETED', '2026-10-10 16:05:00'),
(9, 5.00, 'MOBILE', 'COMPLETED', '2026-10-17 11:05:00'),
(10, 8.00, 'CREDIT_CARD', 'PENDING', NULL),
(10, 8.00, 'DEBIT_CARD', 'FAILED', NULL);

SELECT * FROM PAYMENT;

INSERT INTO INTERSECTION
(intersection_name, latitude, longitude, congestion_threshold)
VALUES
('King St & University Ave', 43.472300, -80.528600, 50),
('King St & Columbia St', 43.483500, -80.525800, 40),
('University Ave & Phillip St', 43.472900, -80.539700, 60),
('Weber St & Northfield Dr', 43.491200, -80.526100, 45),
('King St & Victoria St', 43.451500, -80.492800, 55),
('Westmount Rd & Erb St', 43.463200, -80.550100, 35);

SELECT * FROM INTERSECTION;

ALTER TABLE SENSOR
ADD CONSTRAINT chk_sensor_assignment
CHECK (
    (
        intersection_id IS NOT NULL
        AND lot_id IS NULL
        AND space_number IS NULL
    )
    OR
    (
        intersection_id IS NULL
        AND lot_id IS NOT NULL
        AND space_number IS NOT NULL
    )
);

ALTER TABLE RESERVATION
MODIFY COLUMN status
ENUM('CONFIRMED', 'COMPLETED', 'CANCELLED')
NOT NULL;

ALTER TABLE PARKING_SESSION
MODIFY COLUMN status
ENUM('ACTIVE', 'COMPLETED')
NOT NULL;

ALTER TABLE PAYMENT
MODIFY COLUMN status
ENUM('COMPLETED', 'PENDING', 'FAILED')
NOT NULL;

ALTER TABLE PAYMENT
MODIFY COLUMN payment_method
ENUM('CREDIT_CARD', 'DEBIT_CARD', 'MOBILE')
NOT NULL;

ALTER TABLE SENSOR
MODIFY COLUMN status
ENUM('ACTIVE', 'INACTIVE', 'MAINTENANCE')
NOT NULL;

ALTER TABLE SENSOR
MODIFY COLUMN sensor_type
ENUM('PARKING', 'TRAFFIC')
NOT NULL;

ALTER TABLE TRAFFIC_READING
MODIFY COLUMN congestion_level
ENUM('LOW', 'MODERATE', 'HIGH', 'SEVERE')
NOT NULL;

INSERT INTO SENSOR
(intersection_id, lot_id, space_number,
 serial_number, sensor_type, install_date, status)
VALUES
-- Traffic sensors assigned to intersections
(1, NULL, NULL, 'TRF-001', 'TRAFFIC', '2026-01-15', 'ACTIVE'),
(2, NULL, NULL, 'TRF-002', 'TRAFFIC', '2026-01-20', 'ACTIVE'),
(3, NULL, NULL, 'TRF-003', 'TRAFFIC', '2026-02-01', 'ACTIVE'),
(4, NULL, NULL, 'TRF-004', 'TRAFFIC', '2026-02-10', 'ACTIVE'),
(5, NULL, NULL, 'TRF-005', 'TRAFFIC', '2026-03-01', 'MAINTENANCE'),
(6, NULL, NULL, 'TRF-006', 'TRAFFIC', '2026-03-15', 'ACTIVE'),

-- Parking sensors assigned to parking spaces
(NULL, 1, 'A01', 'PRK-001', 'PARKING', '2026-04-01', 'ACTIVE'),
(NULL, 2, 'B01', 'PRK-002', 'PARKING', '2026-04-05', 'ACTIVE'),
(NULL, 3, 'C01', 'PRK-003', 'PARKING', '2026-04-10', 'ACTIVE'),
(NULL, 4, 'D01', 'PRK-004', 'PARKING', '2026-04-15', 'ACTIVE'),
(NULL, 5, 'E01', 'PRK-005', 'PARKING', '2026-04-20', 'INACTIVE'),
(NULL, 6, 'F01', 'PRK-006', 'PARKING', '2026-04-25', 'ACTIVE');

SELECT * FROM SENSOR;

INSERT INTO TRAFFIC_READING
(sensor_id, recorded_at, vehicle_count, avg_speed_kmh, congestion_level)
VALUES
-- Intersection 1: King St & University Ave
(1, '2026-10-15 08:00:00', 65, 22.50, 'HIGH'),
(1, '2026-10-15 12:00:00', 35, 42.00, 'MODERATE'),
(1, '2026-10-15 17:00:00', 78, 18.50, 'SEVERE'),
(1, '2026-10-16 09:00:00', 55, 28.00, 'HIGH'),

-- Intersection 2: King St & Columbia St
(2, '2026-10-15 08:00:00', 48, 30.00, 'HIGH'),
(2, '2026-10-15 13:00:00', 22, 48.00, 'LOW'),
(2, '2026-10-15 17:00:00', 60, 21.00, 'SEVERE'),

-- Intersection 3: University Ave & Phillip St
(3, '2026-10-15 08:00:00', 72, 24.00, 'HIGH'),
(3, '2026-10-15 12:00:00', 40, 39.00, 'MODERATE'),
(3, '2026-10-15 18:00:00', 85, 15.00, 'SEVERE'),

-- Intersection 4: Weber St & Northfield Dr
(4, '2026-10-15 09:00:00', 30, 45.00, 'LOW'),
(4, '2026-10-15 14:00:00', 38, 37.00, 'MODERATE'),
(4, '2026-10-15 17:00:00', 58, 25.00, 'HIGH'),

-- Intersection 5: King St & Victoria St
(5, '2026-10-15 08:00:00', 68, 20.00, 'HIGH'),
(5, '2026-10-15 12:00:00', 45, 35.00, 'MODERATE'),
(5, '2026-10-15 17:00:00', 90, 12.00, 'SEVERE'),

-- Intersection 6: Westmount Rd & Erb St
(6, '2026-10-15 08:00:00', 42, 32.00, 'HIGH'),
(6, '2026-10-15 12:00:00', 20, 50.00, 'LOW'),
(6, '2026-10-15 17:00:00', 52, 26.00, 'HIGH'),
(6, '2026-10-16 09:00:00', 28, 44.00, 'LOW');

SELECT * FROM TRAFFIC_READING;

SELECT 'DRIVER' AS table_name, COUNT(*) AS total_rows FROM DRIVER
UNION ALL
SELECT 'VEHICLE', COUNT(*) FROM VEHICLE
UNION ALL
SELECT 'REGISTERS', COUNT(*) FROM REGISTERS
UNION ALL
SELECT 'PARKING_LOT', COUNT(*) FROM PARKING_LOT
UNION ALL
SELECT 'PARKING_SPACE', COUNT(*) FROM PARKING_SPACE
UNION ALL
SELECT 'RESERVATION', COUNT(*) FROM RESERVATION
UNION ALL
SELECT 'PARKING_SESSION', COUNT(*) FROM PARKING_SESSION
UNION ALL
SELECT 'PAYMENT', COUNT(*) FROM PAYMENT
UNION ALL
SELECT 'INTERSECTION', COUNT(*) FROM INTERSECTION
UNION ALL
SELECT 'SENSOR', COUNT(*) FROM SENSOR
UNION ALL
SELECT 'TRAFFIC_READING', COUNT(*) FROM TRAFFIC_READING;