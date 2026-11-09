DROP DATABASE IF EXISTS smart_parking_traffic;
CREATE DATABASE smart_parking_traffic;
USE smart_parking_traffic;

CREATE TABLE DRIVER (
 driver_id INT AUTO_INCREMENT PRIMARY KEY, first_name VARCHAR(50) NOT NULL,
 last_name VARCHAR(50) NOT NULL, email VARCHAR(100) NOT NULL UNIQUE,
 phone VARCHAR(15) NOT NULL UNIQUE
);
CREATE TABLE VEHICLE (
 vehicle_id INT AUTO_INCREMENT PRIMARY KEY, plate_number VARCHAR(10) NOT NULL,
 plate_province CHAR(2) NOT NULL, make VARCHAR(40) NOT NULL,
 model VARCHAR(40) NOT NULL, UNIQUE (plate_number, plate_province)
);
CREATE TABLE REGISTERS (
 driver_id INT NOT NULL, vehicle_id INT NOT NULL,
 is_primary_owner BOOLEAN NOT NULL DEFAULT FALSE,
 registered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY (driver_id, vehicle_id),
 FOREIGN KEY (driver_id) REFERENCES DRIVER(driver_id),
 FOREIGN KEY (vehicle_id) REFERENCES VEHICLE(vehicle_id)
);
CREATE TABLE PARKING_LOT (
 lot_id INT AUTO_INCREMENT PRIMARY KEY, lot_name VARCHAR(100) NOT NULL,
 address VARCHAR(255) NOT NULL, lot_type VARCHAR(30) NOT NULL,
 hourly_rate DECIMAL(8,2) NOT NULL CHECK (hourly_rate >= 0)
);
CREATE TABLE PARKING_SPACE (
 lot_id INT NOT NULL, space_number VARCHAR(10) NOT NULL,
 level_number TINYINT NOT NULL DEFAULT 0,
 space_type ENUM('STANDARD','EV','ACCESSIBLE','MOTORCYCLE') NOT NULL,
 status ENUM('ACTIVE','OUT_OF_SERVICE') NOT NULL DEFAULT 'ACTIVE',
 is_covered BOOLEAN NOT NULL DEFAULT FALSE,
 PRIMARY KEY (lot_id,space_number),
 FOREIGN KEY (lot_id) REFERENCES PARKING_LOT(lot_id)
);
CREATE TABLE RESERVATION (
 reservation_id INT AUTO_INCREMENT PRIMARY KEY,
 driver_id INT NOT NULL, lot_id INT NOT NULL, space_number VARCHAR(10) NOT NULL,
 start_time DATETIME NOT NULL, end_time DATETIME NOT NULL,
 status VARCHAR(20) NOT NULL, locked_hourly_rate DECIMAL(8,2) NOT NULL,
 FOREIGN KEY (driver_id) REFERENCES DRIVER(driver_id),
 FOREIGN KEY (lot_id,space_number) REFERENCES PARKING_SPACE(lot_id,space_number),
 CHECK (end_time > start_time), CHECK (locked_hourly_rate >= 0)
);
CREATE TABLE PARKING_SESSION (
 session_id INT AUTO_INCREMENT PRIMARY KEY, vehicle_id INT NOT NULL,
 lot_id INT NOT NULL, space_number VARCHAR(10) NOT NULL,
 entry_time DATETIME NOT NULL, exit_time DATETIME,
 status VARCHAR(20) NOT NULL, total_fee DECIMAL(8,2),
 FOREIGN KEY (vehicle_id) REFERENCES VEHICLE(vehicle_id),
 FOREIGN KEY (lot_id,space_number) REFERENCES PARKING_SPACE(lot_id,space_number),
 CHECK (exit_time IS NULL OR exit_time > entry_time),
 CHECK (total_fee IS NULL OR total_fee >= 0)
);
CREATE TABLE PAYMENT (
 payment_id INT AUTO_INCREMENT PRIMARY KEY, session_id INT NOT NULL,
 amount DECIMAL(8,2) NOT NULL, payment_method VARCHAR(30) NOT NULL,
 status VARCHAR(20) NOT NULL, paid_at DATETIME,
 FOREIGN KEY (session_id) REFERENCES PARKING_SESSION(session_id),
 CHECK (amount >= 0)
);
CREATE TABLE INTERSECTION (
 intersection_id INT AUTO_INCREMENT PRIMARY KEY,
 intersection_name VARCHAR(100) NOT NULL,
 latitude DECIMAL(9,6) NOT NULL, longitude DECIMAL(9,6) NOT NULL,
 congestion_threshold INT NOT NULL,
 CHECK (latitude BETWEEN -90 AND 90),
 CHECK (longitude BETWEEN -180 AND 180),
 CHECK (congestion_threshold >= 0)
);
CREATE TABLE SENSOR (
 sensor_id INT AUTO_INCREMENT PRIMARY KEY, intersection_id INT,
 lot_id INT, space_number VARCHAR(10), serial_number VARCHAR(50) NOT NULL UNIQUE,
 sensor_type VARCHAR(30) NOT NULL, install_date DATE NOT NULL,
 status VARCHAR(20) NOT NULL, UNIQUE(lot_id,space_number),
 FOREIGN KEY (intersection_id) REFERENCES INTERSECTION(intersection_id),
 FOREIGN KEY (lot_id,space_number) REFERENCES PARKING_SPACE(lot_id,space_number)
);
CREATE TABLE TRAFFIC_READING (
 reading_id INT AUTO_INCREMENT PRIMARY KEY, sensor_id INT NOT NULL,
 recorded_at DATETIME NOT NULL, vehicle_count INT NOT NULL,
 avg_speed_kmh DECIMAL(6,2) NOT NULL, congestion_level VARCHAR(20) NOT NULL,
 FOREIGN KEY (sensor_id) REFERENCES SENSOR(sensor_id),
 CHECK (vehicle_count >= 0), CHECK (avg_speed_kmh >= 0)
);
ALTER TABLE SENSOR ADD CONSTRAINT chk_sensor_assignment CHECK (
 (intersection_id IS NOT NULL AND lot_id IS NULL AND space_number IS NULL)
 OR (intersection_id IS NULL AND lot_id IS NOT NULL AND space_number IS NOT NULL)
);
