"""
CP363 Assignment 4 - Group 33 - Smart Parking & Traffic Management System
Menu-driven program that creates, populates and queries the normalised database.

Usage:
    python a4_parking_db.py            # SQLite (built into Python, no setup needed)
    python a4_parking_db.py --mysql    # MySQL 8 (needs: pip install mysql-connector-python)

For MySQL, the connection is read from the environment variables MYSQL_HOST,
MYSQL_PORT, MYSQL_USER and MYSQL_PASSWORD (the password is prompted for if unset).
"""

import getpass
import os
import sqlite3
import sys

DB_NAME = "smart_parking_traffic"
SQLITE_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), DB_NAME + ".db")

DROP_ORDER = [
    "LOT_DETAILS", "LOT_TYPE_RATE", "LOT_RATE_DEMO",
    "TRAFFIC_READING", "SENSOR", "INTERSECTION", "PAYMENT", "PARKING_SESSION",
    "RESERVATION", "PARKING_SPACE", "PARKING_LOT", "REGISTERS", "VEHICLE", "DRIVER",
]

OPERATIONAL_TABLES = [
    "DRIVER", "VEHICLE", "REGISTERS", "PARKING_LOT", "PARKING_SPACE", "RESERVATION",
    "PARKING_SESSION", "PAYMENT", "INTERSECTION", "SENSOR", "TRAFFIC_READING",
]
DEMO_TABLES = ["LOT_RATE_DEMO", "LOT_TYPE_RATE", "LOT_DETAILS"]

CREATE_STATEMENTS = [
    """CREATE TABLE DRIVER (
        driver_id   INT          NOT NULL,
        first_name  VARCHAR(50)  NOT NULL,
        last_name   VARCHAR(50)  NOT NULL,
        email       VARCHAR(100) NOT NULL,
        phone       VARCHAR(15)  NOT NULL,
        CONSTRAINT pk_driver PRIMARY KEY (driver_id),
        CONSTRAINT uq_driver_email UNIQUE (email),
        CONSTRAINT uq_driver_phone UNIQUE (phone)
    )""",
    """CREATE TABLE VEHICLE (
        vehicle_id     INT         NOT NULL,
        plate_number   VARCHAR(10) NOT NULL,
        plate_province CHAR(2)     NOT NULL,
        make           VARCHAR(40) NOT NULL,
        model          VARCHAR(40) NOT NULL,
        CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
        CONSTRAINT uq_vehicle_plate UNIQUE (plate_number, plate_province)
    )""",
    """CREATE TABLE REGISTERS (
        driver_id        INT      NOT NULL,
        vehicle_id       INT      NOT NULL,
        is_primary_owner BOOLEAN  NOT NULL DEFAULT FALSE,
        registered_at    DATETIME NOT NULL,
        CONSTRAINT pk_registers PRIMARY KEY (driver_id, vehicle_id),
        CONSTRAINT fk_registers_driver  FOREIGN KEY (driver_id)  REFERENCES DRIVER(driver_id),
        CONSTRAINT fk_registers_vehicle FOREIGN KEY (vehicle_id) REFERENCES VEHICLE(vehicle_id)
    )""",
    """CREATE TABLE PARKING_LOT (
        lot_id      INT          NOT NULL,
        lot_name    VARCHAR(100) NOT NULL,
        address     VARCHAR(255) NOT NULL,
        lot_type    VARCHAR(30)  NOT NULL,
        hourly_rate DECIMAL(8,2) NOT NULL,
        CONSTRAINT pk_parking_lot PRIMARY KEY (lot_id),
        CONSTRAINT chk_parking_lot_rate CHECK (hourly_rate >= 0)
    )""",
    """CREATE TABLE PARKING_SPACE (
        lot_id       INT         NOT NULL,
        space_number VARCHAR(10) NOT NULL,
        level_number SMALLINT    NOT NULL DEFAULT 0,
        space_type   VARCHAR(12) NOT NULL,
        status       VARCHAR(15) NOT NULL DEFAULT 'ACTIVE',
        is_covered   BOOLEAN     NOT NULL DEFAULT FALSE,
        CONSTRAINT pk_parking_space PRIMARY KEY (lot_id, space_number),
        CONSTRAINT fk_parking_space_lot FOREIGN KEY (lot_id) REFERENCES PARKING_LOT(lot_id),
        CONSTRAINT chk_space_type CHECK (space_type IN ('STANDARD','EV','ACCESSIBLE','MOTORCYCLE')),
        CONSTRAINT chk_space_status CHECK (status IN ('ACTIVE','OUT_OF_SERVICE'))
    )""",
    """CREATE TABLE RESERVATION (
        reservation_id     INT          NOT NULL,
        driver_id          INT          NOT NULL,
        lot_id             INT          NOT NULL,
        space_number       VARCHAR(10)  NOT NULL,
        start_time         DATETIME     NOT NULL,
        end_time           DATETIME     NOT NULL,
        status             VARCHAR(20)  NOT NULL,
        locked_hourly_rate DECIMAL(8,2) NOT NULL,
        CONSTRAINT pk_reservation PRIMARY KEY (reservation_id),
        CONSTRAINT fk_reservation_driver FOREIGN KEY (driver_id) REFERENCES DRIVER(driver_id),
        CONSTRAINT fk_reservation_space  FOREIGN KEY (lot_id, space_number)
            REFERENCES PARKING_SPACE(lot_id, space_number),
        CONSTRAINT chk_reservation_times CHECK (end_time > start_time),
        CONSTRAINT chk_reservation_rate  CHECK (locked_hourly_rate >= 0)
    )""",
    """CREATE TABLE PARKING_SESSION (
        session_id   INT          NOT NULL,
        vehicle_id   INT          NOT NULL,
        lot_id       INT          NOT NULL,
        space_number VARCHAR(10)  NOT NULL,
        entry_time   DATETIME     NOT NULL,
        exit_time    DATETIME,
        status       VARCHAR(20)  NOT NULL,
        total_fee    DECIMAL(8,2),
        CONSTRAINT pk_parking_session PRIMARY KEY (session_id),
        CONSTRAINT fk_session_vehicle FOREIGN KEY (vehicle_id) REFERENCES VEHICLE(vehicle_id),
        CONSTRAINT fk_session_space   FOREIGN KEY (lot_id, space_number)
            REFERENCES PARKING_SPACE(lot_id, space_number),
        CONSTRAINT chk_session_times CHECK (exit_time IS NULL OR exit_time > entry_time),
        CONSTRAINT chk_session_fee   CHECK (total_fee IS NULL OR total_fee >= 0)
    )""",
    """CREATE TABLE PAYMENT (
        payment_id     INT          NOT NULL,
        session_id     INT          NOT NULL,
        amount         DECIMAL(8,2) NOT NULL,
        payment_method VARCHAR(30)  NOT NULL,
        status         VARCHAR(20)  NOT NULL,
        paid_at        DATETIME,
        CONSTRAINT pk_payment PRIMARY KEY (payment_id),
        CONSTRAINT fk_payment_session FOREIGN KEY (session_id) REFERENCES PARKING_SESSION(session_id),
        CONSTRAINT chk_payment_amount CHECK (amount >= 0)
    )""",
    """CREATE TABLE INTERSECTION (
        intersection_id      INT          NOT NULL,
        intersection_name    VARCHAR(100) NOT NULL,
        latitude             DECIMAL(9,6) NOT NULL,
        longitude            DECIMAL(9,6) NOT NULL,
        congestion_threshold INT          NOT NULL,
        CONSTRAINT pk_intersection PRIMARY KEY (intersection_id),
        CONSTRAINT chk_intersection_latitude  CHECK (latitude BETWEEN -90 AND 90),
        CONSTRAINT chk_intersection_longitude CHECK (longitude BETWEEN -180 AND 180),
        CONSTRAINT chk_congestion_threshold   CHECK (congestion_threshold >= 0)
    )""",
    """CREATE TABLE SENSOR (
        sensor_id       INT         NOT NULL,
        intersection_id INT,
        lot_id          INT,
        space_number    VARCHAR(10),
        serial_number   VARCHAR(50) NOT NULL,
        sensor_type     VARCHAR(30) NOT NULL,
        install_date    DATE        NOT NULL,
        status          VARCHAR(20) NOT NULL,
        CONSTRAINT pk_sensor PRIMARY KEY (sensor_id),
        CONSTRAINT uq_sensor_serial UNIQUE (serial_number),
        CONSTRAINT uq_sensor_space  UNIQUE (lot_id, space_number),
        CONSTRAINT fk_sensor_intersection FOREIGN KEY (intersection_id)
            REFERENCES INTERSECTION(intersection_id),
        CONSTRAINT fk_sensor_space FOREIGN KEY (lot_id, space_number)
            REFERENCES PARKING_SPACE(lot_id, space_number)
    )""",
    """CREATE TABLE TRAFFIC_READING (
        reading_id       INT          NOT NULL,
        sensor_id        INT          NOT NULL,
        recorded_at      DATETIME     NOT NULL,
        vehicle_count    INT          NOT NULL,
        avg_speed_kmh    DECIMAL(6,2) NOT NULL,
        congestion_level VARCHAR(20)  NOT NULL,
        CONSTRAINT pk_traffic_reading PRIMARY KEY (reading_id),
        CONSTRAINT fk_reading_sensor FOREIGN KEY (sensor_id) REFERENCES SENSOR(sensor_id),
        CONSTRAINT chk_vehicle_count CHECK (vehicle_count >= 0),
        CONSTRAINT chk_avg_speed     CHECK (avg_speed_kmh >= 0)
    )""",
   
    """CREATE TABLE LOT_RATE_DEMO (
        lot_id      INT          NOT NULL,
        lot_name    VARCHAR(100) NOT NULL,
        lot_type    VARCHAR(30)  NOT NULL,
        hourly_rate DECIMAL(8,2) NOT NULL,
        CONSTRAINT pk_lot_rate_demo PRIMARY KEY (lot_id)
    )""",
    # Decomposition step 2: the violating FD gets its own relation.
    """CREATE TABLE LOT_TYPE_RATE (
        lot_type    VARCHAR(30)  NOT NULL,
        hourly_rate DECIMAL(8,2) NOT NULL,
        CONSTRAINT pk_lot_type_rate PRIMARY KEY (lot_type),
        CONSTRAINT chk_lot_type_rate CHECK (hourly_rate >= 0)
    )""",
    # Decomposition step 3: the rest of the relation keeps lot_type as a foreign key.
    """CREATE TABLE LOT_DETAILS (
        lot_id   INT          NOT NULL,
        lot_name VARCHAR(100) NOT NULL,
        lot_type VARCHAR(30)  NOT NULL,
        CONSTRAINT pk_lot_details PRIMARY KEY (lot_id),
        CONSTRAINT fk_lot_details_type FOREIGN KEY (lot_type) REFERENCES LOT_TYPE_RATE(lot_type)
    )""",
]


INSERT_STATEMENTS = [
    """INSERT INTO DRIVER (driver_id, first_name, last_name, email, phone) VALUES
      (1, 'Aisha', 'Rahman', 'aisha.rahman@gmail.com', '519-555-0101'),
      (2, 'Daniel', 'Kowalski', 'dkowalski@outlook.com', '519-555-0102'),
      (3, 'Priya', 'Patel', 'priya.patel@uwaterloo.ca', '226-555-0103'),
      (4, 'Marcus', 'Chen', 'marcus.chen@gmail.com', '519-555-0104'),
      (5, 'Sofia', 'Martinez', 'sofia.martinez@yahoo.ca', '226-555-0105'),
      (6, 'Liam', 'O''Brien', 'liam.obrien@gmail.com', '519-555-0106'),
      (7, 'Hannah', 'Nguyen', 'hannah.nguyen@mylaurier.ca', '226-555-0107'),
      (8, 'Omar', 'Haddad', 'omar.haddad@outlook.com', '519-555-0108'),
      (9, 'Emily', 'Tremblay', 'emily.tremblay@gmail.com', '226-555-0109'),
      (10, 'Jacob', 'Singh', 'jacob.singh@rogers.com', '519-555-0110'),
      (11, 'Grace', 'Okafor', 'grace.okafor@gmail.com', '226-555-0111'),
      (12, 'Noah', 'Fischer', 'noah.fischer@mylaurier.ca', '519-555-0112')""",
    """INSERT INTO VEHICLE (vehicle_id, plate_number, plate_province, make, model) VALUES
      (1, 'CKRT 482', 'ON', 'Toyota', 'RAV4'),
      (2, 'BXNM 219', 'ON', 'Honda', 'Civic'),
      (3, 'DLPW 735', 'ON', 'Tesla', 'Model 3'),
      (4, 'CAHZ 904', 'ON', 'Ford', 'F-150'),
      (5, 'BRTK 316', 'ON', 'Hyundai', 'Kona Electric'),
      (6, 'DMVS 158', 'ON', 'Mazda', 'CX-5'),
      (7, 'CJFE 627', 'ON', 'Volkswagen', 'Jetta'),
      (8, 'BWQL 843', 'ON', 'Chevrolet', 'Bolt EV'),
      (9, 'V52 KMR', 'QC', 'Toyota', 'Corolla'),
      (10, 'CPLD 590', 'ON', 'Kia', 'Sorento'),
      (11, '4821MC', 'ON', 'Honda', 'CBR500R')""",
    """INSERT INTO REGISTERS (driver_id, vehicle_id, is_primary_owner, registered_at) VALUES
      (1, 1, TRUE, '2025-03-14 10:22:00'),
      (2, 2, TRUE, '2025-04-02 18:05:00'),
      (3, 3, TRUE, '2025-05-19 09:41:00'),
      (4, 4, TRUE, '2025-05-23 16:10:00'),
      (5, 5, TRUE, '2025-06-11 12:30:00'),
      (6, 6, TRUE, '2025-07-08 20:15:00'),
      (7, 7, TRUE, '2025-08-27 14:02:00'),
      (8, 8, TRUE, '2025-09-03 11:47:00'),
      (9, 9, TRUE, '2025-09-15 08:55:00'),
      (10, 10, TRUE, '2026-01-20 19:33:00'),
      (11, 11, TRUE, '2026-04-11 13:20:00'),
      (5, 4, FALSE, '2025-06-11 12:41:00'),
      (7, 3, FALSE, '2025-08-27 14:09:00'),
      (12, 6, FALSE, '2026-09-05 17:25:00')""",
    """INSERT INTO PARKING_LOT (lot_id, lot_name, address, lot_type, hourly_rate) VALUES
      (1, 'Uptown Waterloo Public Garage', '33 Erb St W, Waterloo, ON N2L 1S8', 'GARAGE', 3.50),
      (2, 'King & Princess Surface Lot', '75 King St S, Waterloo, ON N2J 1P2', 'SURFACE', 2.50),
      (3, 'University Ave Street Parking', 'University Ave W at Albert St, Waterloo, ON N2L 3C5', 'STREET', 2.00),
      (4, 'Kitchener City Hall Garage', '200 King St W, Kitchener, ON N2G 4V6', 'GARAGE', 3.00),
      (5, 'Waterloo Park West Lot', '50 Young St W, Waterloo, ON N2L 2Z4', 'SURFACE', 1.50)""",
    """INSERT INTO PARKING_SPACE (lot_id, space_number, level_number, space_type, status, is_covered) VALUES
      (1, 'P1-001', 1, 'EV', 'ACTIVE', TRUE),
      (1, 'P1-002', 1, 'STANDARD', 'ACTIVE', TRUE),
      (1, 'P1-003', 1, 'ACCESSIBLE', 'ACTIVE', TRUE),
      (1, 'P1-004', 1, 'STANDARD', 'ACTIVE', TRUE),
      (1, 'P2-001', 2, 'STANDARD', 'ACTIVE', TRUE),
      (1, 'P2-002', 2, 'MOTORCYCLE', 'ACTIVE', TRUE),
      (2, 'A01', 0, 'ACCESSIBLE', 'ACTIVE', FALSE),
      (2, 'A02', 0, 'STANDARD', 'ACTIVE', FALSE),
      (2, 'A03', 0, 'STANDARD', 'ACTIVE', FALSE),
      (2, 'A04', 0, 'EV', 'ACTIVE', FALSE),
      (2, 'A05', 0, 'STANDARD', 'OUT_OF_SERVICE', FALSE),
      (3, 'S-101', 0, 'STANDARD', 'ACTIVE', FALSE),
      (3, 'S-102', 0, 'STANDARD', 'ACTIVE', FALSE),
      (3, 'S-103', 0, 'STANDARD', 'ACTIVE', FALSE),
      (3, 'S-104', 0, 'ACCESSIBLE', 'ACTIVE', FALSE),
      (4, 'B1-01', -1, 'EV', 'ACTIVE', TRUE),
      (4, 'B1-02', -1, 'STANDARD', 'ACTIVE', TRUE),
      (4, 'B1-03', -1, 'STANDARD', 'ACTIVE', TRUE),
      (4, 'B1-04', -1, 'MOTORCYCLE', 'ACTIVE', TRUE),
      (5, 'W-01', 0, 'STANDARD', 'ACTIVE', FALSE),
      (5, 'W-02', 0, 'STANDARD', 'ACTIVE', FALSE),
      (5, 'W-03', 0, 'ACCESSIBLE', 'ACTIVE', FALSE)""",
    """INSERT INTO RESERVATION (reservation_id, driver_id, lot_id, space_number, start_time, end_time, status, locked_hourly_rate) VALUES
      (1, 1, 1, 'P1-004', '2026-10-12 08:30:00', '2026-10-12 12:30:00', 'COMPLETED', 3.00),
      (2, 3, 1, 'P1-002', '2026-10-12 09:00:00', '2026-10-12 17:00:00', 'COMPLETED', 3.00),
      (3, 4, 4, 'B1-02', '2026-10-13 07:30:00', '2026-10-13 16:00:00', 'COMPLETED', 3.00),
      (4, 2, 2, 'A02', '2026-10-13 18:00:00', '2026-10-13 21:00:00', 'CANCELLED', 2.50),
      (5, 5, 2, 'A04', '2026-10-14 10:00:00', '2026-10-14 13:00:00', 'COMPLETED', 2.50),
      (6, 8, 4, 'B1-01', '2026-10-14 08:00:00', '2026-10-14 12:00:00', 'COMPLETED', 3.00),
      (7, 6, 1, 'P1-004', '2026-10-15 19:00:00', '2026-10-15 23:00:00', 'NO_SHOW', 3.50),
      (8, 7, 3, 'S-101', '2026-10-15 11:00:00', '2026-10-15 13:00:00', 'COMPLETED', 2.00),
      (9, 2, 1, 'P2-001', '2026-10-16 08:00:00', '2026-10-16 10:00:00', 'COMPLETED', 3.50),
      (10, 9, 1, 'P1-003', '2026-10-16 12:00:00', '2026-10-16 15:00:00', 'CANCELLED', 3.50),
      (11, 1, 1, 'P1-004', '2026-10-17 09:00:00', '2026-10-17 17:00:00', 'CHECKED_IN', 3.50),
      (12, 10, 2, 'A03', '2026-10-18 10:00:00', '2026-10-18 14:00:00', 'CONFIRMED', 2.50),
      (13, 3, 4, 'B1-01', '2026-10-19 08:00:00', '2026-10-19 18:00:00', 'CONFIRMED', 3.00),
      (14, 6, 1, 'P1-004', '2026-10-20 18:30:00', '2026-10-20 22:30:00', 'CONFIRMED', 3.50),
      (15, 5, 2, 'A04', '2026-10-21 09:00:00', '2026-10-21 12:00:00', 'CONFIRMED', 2.50)""",
    """INSERT INTO PARKING_SESSION (session_id, vehicle_id, lot_id, space_number, entry_time, exit_time, status, total_fee) VALUES
      (1, 1, 1, 'P1-004', '2026-10-12 08:34:00', '2026-10-12 12:22:00', 'COMPLETED', 12.00),
      (2, 3, 1, 'P1-002', '2026-10-12 09:06:00', '2026-10-12 16:51:00', 'COMPLETED', 24.00),
      (3, 2, 2, 'A02', '2026-10-12 13:15:00', '2026-10-12 14:40:00', 'COMPLETED', 3.75),
      (4, 4, 4, 'B1-02', '2026-10-13 07:41:00', '2026-10-13 15:48:00', 'COMPLETED', 25.50),
      (5, 7, 3, 'S-102', '2026-10-13 10:05:00', '2026-10-13 11:12:00', 'COMPLETED', 3.00),
      (6, 6, 1, 'P1-004', '2026-10-13 17:20:00', '2026-10-13 21:05:00', 'COMPLETED', 12.00),
      (7, 5, 2, 'A04', '2026-10-14 09:58:00', '2026-10-14 14:26:00', 'OVERSTAY', 11.25),
      (8, 8, 4, 'B1-01', '2026-10-14 08:03:00', '2026-10-14 11:47:00', 'COMPLETED', 12.00),
      (9, 9, 3, 'S-103', '2026-10-14 15:30:00', '2026-10-14 16:10:00', 'COMPLETED', 2.00),
      (10, 10, 1, 'P1-002', '2026-10-14 18:45:00', '2026-10-14 22:30:00', 'COMPLETED', 14.00),
      (11, 11, 1, 'P2-002', '2026-10-15 08:12:00', '2026-10-15 17:35:00', 'COMPLETED', 33.25),
      (12, 3, 3, 'S-101', '2026-10-15 11:02:00', '2026-10-15 12:57:00', 'COMPLETED', 4.00),
      (13, 1, 2, 'A02', '2026-10-15 16:20:00', '2026-10-15 17:05:00', 'COMPLETED', 2.50),
      (14, 2, 1, 'P2-001', '2026-10-16 07:55:00', '2026-10-16 09:58:00', 'COMPLETED', 8.75),
      (15, 6, 4, 'B1-03', '2026-10-16 12:10:00', '2026-10-16 18:40:00', 'COMPLETED', 19.50),
      (16, 4, 2, 'A03', '2026-10-16 19:00:00', '2026-10-16 23:15:00', 'COMPLETED', 11.25),
      (17, 1, 1, 'P1-004', '2026-10-17 09:04:00', NULL, 'ACTIVE', NULL),
      (18, 7, 3, 'S-102', '2026-10-17 11:30:00', NULL, 'ACTIVE', NULL),
      (19, 11, 4, 'B1-04', '2026-10-17 12:15:00', NULL, 'ACTIVE', NULL),
      (20, 8, 2, 'A04', '2026-10-17 13:05:00', NULL, 'ACTIVE', NULL)""",
    """INSERT INTO PAYMENT (payment_id, session_id, amount, payment_method, status, paid_at) VALUES
      (1, 1, 12.00, 'MOBILE_WALLET', 'COMPLETED', '2026-10-12 12:23:00'),
      (2, 2, 24.00, 'DEBIT_CARD', 'COMPLETED', '2026-10-12 16:52:00'),
      (3, 3, 3.75, 'CREDIT_CARD', 'COMPLETED', '2026-10-12 14:41:00'),
      (4, 4, 25.50, 'CREDIT_CARD', 'FAILED', '2026-10-13 15:49:00'),
      (5, 4, 25.50, 'MOBILE_WALLET', 'COMPLETED', '2026-10-13 15:52:00'),
      (6, 5, 3.00, 'DEBIT_CARD', 'COMPLETED', '2026-10-13 11:13:00'),
      (7, 6, 12.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-13 21:06:00'),
      (8, 7, 7.50, 'MOBILE_WALLET', 'COMPLETED', '2026-10-14 09:59:00'),
      (9, 7, 3.75, 'MOBILE_WALLET', 'COMPLETED', '2026-10-14 14:27:00'),
      (10, 8, 12.00, 'DEBIT_CARD', 'COMPLETED', '2026-10-14 11:48:00'),
      (11, 9, 2.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-14 16:11:00'),
      (12, 9, 2.00, 'CREDIT_CARD', 'REFUNDED', '2026-10-14 16:13:00'),
      (13, 10, 14.00, 'CREDIT_CARD', 'FAILED', '2026-10-14 22:31:00'),
      (14, 10, 14.00, 'MOBILE_WALLET', 'COMPLETED', '2026-10-14 22:34:00'),
      (15, 11, 33.25, 'DEBIT_CARD', 'COMPLETED', '2026-10-15 17:36:00'),
      (16, 12, 4.00, 'CREDIT_CARD', 'COMPLETED', '2026-10-15 12:58:00'),
      (17, 13, 2.50, 'MOBILE_WALLET', 'COMPLETED', '2026-10-15 17:06:00'),
      (18, 14, 8.75, 'DEBIT_CARD', 'COMPLETED', '2026-10-16 09:59:00'),
      (19, 15, 19.50, 'CREDIT_CARD', 'COMPLETED', '2026-10-16 18:41:00'),
      (20, 16, 11.25, 'MOBILE_WALLET', 'COMPLETED', '2026-10-16 23:16:00')""",
    """INSERT INTO INTERSECTION (intersection_id, intersection_name, latitude, longitude, congestion_threshold) VALUES
      (1, 'King St N & University Ave W', 43.47, -80.52, 120),
      (2, 'King St S & Erb St', 43.46, -80.52, 110),
      (3, 'University Ave W & Albert St', 43.47, -80.53, 90),
      (4, 'King St W & Victoria St', 43.45, -80.50, 130),
      (5, 'Weber St N & Columbia St W', 43.48, -80.53, 100)""",
    """INSERT INTO SENSOR (sensor_id, intersection_id, lot_id, space_number, serial_number, sensor_type, install_date, status) VALUES
      (1, NULL, 1, 'P1-001', 'OCC-2024-00117', 'OCCUPANCY', '2024-05-06', 'ONLINE'),
      (2, NULL, 1, 'P1-002', 'OCC-2024-00118', 'OCCUPANCY', '2024-05-06', 'ONLINE'),
      (3, NULL, 1, 'P1-003', 'OCC-2024-00119', 'OCCUPANCY', '2024-05-06', 'ONLINE'),
      (4, NULL, 2, 'A01', 'OCC-2025-00342', 'OCCUPANCY', '2025-03-17', 'ONLINE'),
      (5, NULL, 2, 'A04', 'OCC-2025-00343', 'OCCUPANCY', '2025-03-17', 'ONLINE'),
      (6, NULL, 4, 'B1-01', 'OCC-2023-00051', 'OCCUPANCY', '2023-09-12', 'ONLINE'),
      (7, NULL, 4, 'B1-02', 'OCC-2023-00052', 'OCCUPANCY', '2023-09-12', 'ONLINE'),
      (8, NULL, 3, 'S-101', 'OCC-2025-00590', 'OCCUPANCY', '2025-07-21', 'OFFLINE'),
      (9, 1, NULL, NULL, 'LPD-2022-0042', 'LOOP_DETECTOR', '2022-06-01', 'ONLINE'),
      (10, 1, NULL, NULL, 'CAM-2025-0310', 'TRAFFIC_CAMERA', '2025-02-10', 'ONLINE'),
      (11, 2, NULL, NULL, 'LPD-2022-0047', 'LOOP_DETECTOR', '2022-06-01', 'ONLINE'),
      (12, 3, NULL, NULL, 'CAM-2024-0188', 'TRAFFIC_CAMERA', '2024-08-19', 'ONLINE'),
      (13, 4, NULL, NULL, 'LPD-2023-0105', 'LOOP_DETECTOR', '2023-04-03', 'ONLINE'),
      (14, 4, NULL, NULL, 'CAM-2025-0322', 'TRAFFIC_CAMERA', '2025-02-24', 'ONLINE'),
      (15, 5, NULL, NULL, 'LPD-2024-0131', 'LOOP_DETECTOR', '2024-10-07', 'ONLINE'),
      (16, 5, NULL, NULL, 'CAM-2026-0401', 'TRAFFIC_CAMERA', '2026-09-28', 'MAINTENANCE')""",
    """INSERT INTO TRAFFIC_READING (reading_id, sensor_id, recorded_at, vehicle_count, avg_speed_kmh, congestion_level) VALUES
      (1, 9, '2026-10-16 08:00:00', 98, 36.27, 'MODERATE'),
      (2, 9, '2026-10-16 08:05:00', 121, 23.50, 'HEAVY'),
      (3, 9, '2026-10-16 08:10:00', 134, 13.67, 'GRIDLOCK'),
      (4, 9, '2026-10-16 08:15:00', 117, 27.40, 'MODERATE'),
      (5, 10, '2026-10-16 08:00:00', 95, 37.67, 'MODERATE'),
      (6, 10, '2026-10-16 08:05:00', 118, 26.93, 'MODERATE'),
      (7, 10, '2026-10-16 08:10:00', 131, 18.50, 'HEAVY'),
      (8, 10, '2026-10-16 08:15:00', 115, 28.33, 'MODERATE'),
      (9, 11, '2026-10-16 08:00:00', 72, 42.15, 'FREE_FLOW'),
      (10, 11, '2026-10-16 08:05:00', 88, 37.20, 'MODERATE'),
      (11, 11, '2026-10-16 08:10:00', 96, 33.13, 'MODERATE'),
      (12, 11, '2026-10-16 08:15:00', 84, 39.24, 'MODERATE'),
      (13, 12, '2026-10-16 08:00:00', 61, 41.87, 'FREE_FLOW'),
      (14, 12, '2026-10-16 08:05:00', 79, 32.84, 'MODERATE'),
      (15, 12, '2026-10-16 08:10:00', 102, 13.33, 'GRIDLOCK'),
      (16, 12, '2026-10-16 08:15:00', 118, 9.78, 'GRIDLOCK'),
      (17, 13, '2026-10-16 08:00:00', 110, 34.62, 'MODERATE'),
      (18, 13, '2026-10-16 08:05:00', 128, 26.86, 'MODERATE'),
      (19, 13, '2026-10-16 08:10:00', 142, 18.46, 'HEAVY'),
      (20, 13, '2026-10-16 08:15:00', 149, 13.08, 'GRIDLOCK'),
      (21, 14, '2026-10-16 08:00:00', 108, 35.48, 'MODERATE'),
      (22, 14, '2026-10-16 08:05:00', 125, 28.15, 'MODERATE'),
      (23, 14, '2026-10-16 08:10:00', 139, 19.85, 'HEAVY'),
      (24, 14, '2026-10-16 08:15:00', 151, 12.77, 'GRIDLOCK'),
      (25, 15, '2026-10-16 08:00:00', 54, 43.52, 'FREE_FLOW'),
      (26, 15, '2026-10-16 08:05:00', 63, 42.44, 'FREE_FLOW'),
      (27, 15, '2026-10-16 08:10:00', 70, 41.60, 'FREE_FLOW'),
      (28, 15, '2026-10-16 08:15:00', 66, 42.08, 'FREE_FLOW')""",
    
    """INSERT INTO LOT_RATE_DEMO (lot_id, lot_name, lot_type, hourly_rate) VALUES
      (1, 'Uptown Waterloo Public Garage', 'GARAGE', 3.50),
      (2, 'King & Princess Surface Lot', 'SURFACE', 2.50),
      (3, 'University Ave Street Parking', 'STREET', 2.00),
      (4, 'Kitchener City Hall Garage', 'GARAGE', 3.50),
      (5, 'Waterloo Park West Lot', 'SURFACE', 2.50)""",
    """INSERT INTO LOT_TYPE_RATE (lot_type, hourly_rate) VALUES
      ('GARAGE', 3.50),
      ('SURFACE', 2.50),
      ('STREET', 2.00)""",
    """INSERT INTO LOT_DETAILS (lot_id, lot_name, lot_type) VALUES
      (1, 'Uptown Waterloo Public Garage', 'GARAGE'),
      (2, 'King & Princess Surface Lot', 'SURFACE'),
      (3, 'University Ave Street Parking', 'STREET'),
      (4, 'Kitchener City Hall Garage', 'GARAGE'),
      (5, 'Waterloo Park West Lot', 'SURFACE')""",
]

FD_CHECKS = [
    # (table, determinant X, dependent Y, expected to hold?, why it matters)
    ("DRIVER", "email", "driver_id", True, "candidate key"),
    ("DRIVER", "phone", "driver_id", True, "candidate key"),
    ("VEHICLE", "plate_number, plate_province", "vehicle_id", True, "candidate key"),
    ("SENSOR", "serial_number", "sensor_id", True, "candidate key"),
    ("PARKING_LOT", "lot_type", "hourly_rate", False, "not an FD, so PARKING_LOT has no transitive dependency"),
    ("RESERVATION", "lot_id", "locked_hourly_rate", False, "rate is locked per booking, not copied from the lot"),
    ("PAYMENT", "session_id", "amount", False, "a session can have several payment attempts"),
    ("REGISTERS", "vehicle_id", "is_primary_owner", False, "no partial dependency on part of the key"),
    ("REGISTERS", "driver_id", "registered_at", False, "no partial dependency on part of the key"),
    ("PARKING_SPACE", "lot_id", "space_type", False, "no partial dependency on part of the key"),
    ("TRAFFIC_READING", "vehicle_count", "congestion_level", False, "level is observed, not derived from count"),
    ("LOT_RATE_DEMO", "lot_type", "hourly_rate", True, "non-superkey determinant: BCNF violation"),
]

QUERIES = [
    ("Row count of every table", """
        SELECT 'DRIVER' AS table_name, COUNT(*) AS row_count FROM DRIVER
        UNION ALL SELECT 'VEHICLE', COUNT(*) FROM VEHICLE
        UNION ALL SELECT 'REGISTERS', COUNT(*) FROM REGISTERS
        UNION ALL SELECT 'PARKING_LOT', COUNT(*) FROM PARKING_LOT
        UNION ALL SELECT 'PARKING_SPACE', COUNT(*) FROM PARKING_SPACE
        UNION ALL SELECT 'RESERVATION', COUNT(*) FROM RESERVATION
        UNION ALL SELECT 'PARKING_SESSION', COUNT(*) FROM PARKING_SESSION
        UNION ALL SELECT 'PAYMENT', COUNT(*) FROM PAYMENT
        UNION ALL SELECT 'INTERSECTION', COUNT(*) FROM INTERSECTION
        UNION ALL SELECT 'SENSOR', COUNT(*) FROM SENSOR
        UNION ALL SELECT 'TRAFFIC_READING', COUNT(*) FROM TRAFFIC_READING
        UNION ALL SELECT 'LOT_RATE_DEMO', COUNT(*) FROM LOT_RATE_DEMO
        UNION ALL SELECT 'LOT_TYPE_RATE', COUNT(*) FROM LOT_TYPE_RATE
        UNION ALL SELECT 'LOT_DETAILS', COUNT(*) FROM LOT_DETAILS"""),
    ("Upcoming confirmed reservations (as of 2026-10-17 14:00)", """
        SELECT r.reservation_id, d.first_name, d.last_name, l.lot_name,
               r.space_number, r.start_time, r.locked_hourly_rate
        FROM RESERVATION r
        JOIN DRIVER d      ON d.driver_id = r.driver_id
        JOIN PARKING_LOT l ON l.lot_id    = r.lot_id
        WHERE r.status = 'CONFIRMED' AND r.start_time >= '2026-10-17 14:00:00'
        ORDER BY r.start_time"""),
    ("Receipts for finished parking sessions", """
        SELECT ps.session_id, v.plate_number, v.make, v.model, l.lot_name,
               ps.space_number, ps.total_fee
        FROM PARKING_SESSION ps
        JOIN VEHICLE v     ON v.vehicle_id = ps.vehicle_id
        JOIN PARKING_LOT l ON l.lot_id     = ps.lot_id
        WHERE ps.status IN ('COMPLETED', 'OVERSTAY')
        ORDER BY ps.total_fee DESC, ps.session_id"""),
    ("Payment success and revenue by method", """
        SELECT payment_method,
               COUNT(*)                                             AS attempts,
               SUM(CASE WHEN status = 'COMPLETED' THEN 1 ELSE 0 END) AS successful,
               SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END)    AS declined,
               SUM(CASE WHEN status = 'COMPLETED' THEN amount ELSE 0 END) AS revenue
        FROM PAYMENT
        GROUP BY payment_method
        ORDER BY revenue DESC"""),
    ("Congestion alerts during the Friday morning rush", """
        SELECT i.intersection_name, s.sensor_type, tr.recorded_at,
               tr.vehicle_count, i.congestion_threshold, tr.congestion_level
        FROM TRAFFIC_READING tr
        JOIN SENSOR s       ON s.sensor_id       = tr.sensor_id
        JOIN INTERSECTION i ON i.intersection_id = s.intersection_id
        WHERE tr.congestion_level IN ('HEAVY', 'GRIDLOCK')
        ORDER BY tr.recorded_at, tr.vehicle_count DESC"""),
    ("Drivers who have never made a reservation", """
        SELECT d.driver_id, d.first_name, d.last_name, d.email
        FROM DRIVER d
        LEFT JOIN RESERVATION r ON r.driver_id = d.driver_id
        WHERE r.reservation_id IS NULL
        ORDER BY d.last_name"""),
    ("BCNF demo: redundancy in LOT_RATE_DEMO (rate repeated per lot type)", """
        SELECT lot_type, COUNT(*) AS lots_storing_rate, MIN(hourly_rate) AS hourly_rate
        FROM LOT_RATE_DEMO
        GROUP BY lot_type
        ORDER BY lot_type"""),
    ("BCNF demo: lossless join LOT_DETAILS x LOT_TYPE_RATE rebuilds LOT_RATE_DEMO", """
        SELECT d.lot_id, d.lot_name, d.lot_type, t.hourly_rate,
               CASE WHEN o.lot_id IS NULL THEN 'NO' ELSE 'YES' END AS matches_original
        FROM LOT_DETAILS d
        JOIN LOT_TYPE_RATE t   ON t.lot_type = d.lot_type
        LEFT JOIN LOT_RATE_DEMO o ON o.lot_id = d.lot_id AND o.lot_name = d.lot_name
                                 AND o.lot_type = d.lot_type AND o.hourly_rate = t.hourly_rate
        ORDER BY d.lot_id"""),
]

# Database connection
def connect(use_mysql):
    if not use_mysql:
        conn = sqlite3.connect(SQLITE_FILE)
        conn.execute("PRAGMA foreign_keys = ON")
        return conn, "SQLite (" + SQLITE_FILE + ")"

    try:
        import mysql.connector
    except ImportError:
        sys.exit("MySQL mode needs the driver: pip install mysql-connector-python")
    password = os.environ.get("MYSQL_PASSWORD")
    if password is None:
        password = getpass.getpass("MySQL password: ")
    conn = mysql.connector.connect(
        host=os.environ.get("MYSQL_HOST", "localhost"),
        port=int(os.environ.get("MYSQL_PORT", "3306")),
        user=os.environ.get("MYSQL_USER", "root"),
        password=password,
    )
    cur = conn.cursor()
    cur.execute("CREATE DATABASE IF NOT EXISTS " + DB_NAME)
    cur.execute("USE " + DB_NAME)
    cur.close()
    return conn, "MySQL (" + DB_NAME + ")"


def table_exists(conn, name):
    cur = conn.cursor()
    try:
        cur.execute("SELECT 1 FROM " + name + " WHERE 1 = 0")
        cur.fetchall()
        return True
    except Exception:
        conn.rollback()
        return False
    finally:
        cur.close()


def print_table(columns, rows):
    """Print query results as an aligned text table."""
    def fmt(v):
        if v is None:
            return "NULL"
        if isinstance(v, float):
            return "%.2f" % v
        return str(v)

    text_rows = [[fmt(v) for v in row] for row in rows]
    widths = [len(c) for c in columns]
    for row in text_rows:
        widths = [max(w, len(v)) for w, v in zip(widths, row)]
    line = "+" + "+".join("-" * (w + 2) for w in widths) + "+"
    print(line)
    print("| " + " | ".join(c.ljust(w) for c, w in zip(columns, widths)) + " |")
    print(line)
    for row in text_rows:
        print("| " + " | ".join(v.ljust(w) for v, w in zip(row, widths)) + " |")
    print(line)
    print("(" + str(len(rows)) + " row" + ("" if len(rows) == 1 else "s") + ")")


def run_select(conn, sql):
    cur = conn.cursor()
    cur.execute(sql)
    columns = [d[0] for d in cur.description]
    rows = cur.fetchall()
    cur.close()
    return columns, rows


# Menu actions
def create_tables(conn):
    cur = conn.cursor()
    for name in DROP_ORDER:
        cur.execute("DROP TABLE IF EXISTS " + name)
    for stmt in CREATE_STATEMENTS:
        cur.execute(stmt)
    conn.commit()
    cur.close()
    print("Created " + str(len(CREATE_STATEMENTS)) + " tables: "
          + str(len(OPERATIONAL_TABLES)) + " operational + "
          + str(len(DEMO_TABLES)) + " for the BCNF demonstration.")
    print("Any previous data was dropped. Choose 2 to populate.")


def populate_tables(conn):
    if not table_exists(conn, "DRIVER"):
        print("Tables do not exist yet. Choose 1 (Create) first.")
        return
    cur = conn.cursor()
    try:
        for name in DROP_ORDER:
            cur.execute("DELETE FROM " + name)
        for stmt in INSERT_STATEMENTS:
            cur.execute(stmt)
        conn.commit()
    except Exception as err:
        conn.rollback()
        print("Populate failed, nothing was saved: " + str(err))
        return
    finally:
        cur.close()
    columns, rows = run_select(conn, QUERIES[0][1])
    print("Sample data inserted:")
    print_table(columns, rows)
    print("Total rows: " + str(sum(r[1] for r in rows)))


def check_fds(conn):
    """For each FD X -> Y, count X values that appear with more than one Y value."""
    results = []
    for table, lhs, rhs, expected, reason in FD_CHECKS:
        sql = ("SELECT COUNT(*) FROM (SELECT " + lhs + " FROM " + table
               + " WHERE " + rhs + " IS NOT NULL"
               + " GROUP BY " + lhs + " HAVING COUNT(DISTINCT " + rhs + ") > 1) AS violations")
        _, rows = run_select(conn, sql)
        holds = rows[0][0] == 0
        verdict = "as expected" if holds == expected else "UNEXPECTED"
        results.append((table, lhs + " -> " + rhs, "HOLDS" if holds else "DOES NOT HOLD",
                        verdict, reason))
    print_table(["table", "functional dependency", "in data", "check", "meaning"], results)


def run_queries(conn):
    if not table_exists(conn, "DRIVER"):
        print("Tables do not exist yet. Choose 1 (Create) first.")
        return
    _, rows = run_select(conn, "SELECT COUNT(*) FROM DRIVER")
    if rows[0][0] == 0:
        print("Tables are empty. Choose 2 (Populate) first.")
        return

    while True:
        print("\n--- Query menu ---")
        for i, (title, _) in enumerate(QUERIES, start=1):
            print("  " + str(i) + ". " + title)
        fd_option = len(QUERIES) + 1
        custom_option = len(QUERIES) + 2
        print("  " + str(fd_option) + ". Verify functional dependencies against the data")
        print("  " + str(custom_option) + ". Run your own SELECT statement")
        print("  0. Back to main menu")
        choice = input("Choose a query: ").strip()

        if choice == "0":
            return
        if not choice.isdigit() or not 1 <= int(choice) <= custom_option:
            print("Please enter a number from the menu.")
            continue

        n = int(choice)
        try:
            if n == fd_option:
                print("\n== Functional dependency check ==")
                check_fds(conn)
            elif n == custom_option:
                sql = input("SQL> ").strip().rstrip(";")
                if not sql.lower().startswith("select"):
                    print("Only SELECT statements are allowed here.")
                    continue
                print_table(*run_select(conn, sql))
            else:
                title, sql = QUERIES[n - 1]
                print("\n== " + title + " ==")
                print_table(*run_select(conn, sql))
        except Exception as err:
            conn.rollback()
            print("Query failed: " + str(err))


def main():
    use_mysql = "--mysql" in sys.argv[1:]
    conn, label = connect(use_mysql)
    print("Smart Parking & Traffic Management - CP363 Assignment 4 (Group 33)")
    print("Connected to " + label)

    actions = {"1": create_tables, "2": populate_tables, "3": run_queries}
    while True:
        print("\n=== Main menu ===")
        print("  1. Create tables")
        print("  2. Populate tables")
        print("  3. Query the database")
        print("  4. Exit")
        try:
            choice = input("Choose an option: ").strip()
        except EOFError:
            choice = "4"
        if choice == "4":
            conn.close()
            print("Goodbye.")
            break
        action = actions.get(choice)
        if action is None:
            print("Please enter 1, 2, 3 or 4.")
            continue
        try:
            action(conn)
        except Exception as err:
            conn.rollback()
            print("Error: " + str(err))


if __name__ == "__main__":
    main()
