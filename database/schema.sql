DROP DATABASE IF EXISTS smart_parking_traffic;
CREATE DATABASE smart_parking_traffic;
USE smart_parking_traffic;


CREATE TABLE DRIVER (
   driver_id INT AUTO_INCREMENT,
   first_name VARCHAR(50) NOT NULL,
   last_name VARCHAR(50) NOT NULL,
   email VARCHAR(100) NOT NULL,
   phone VARCHAR(15) NOT NULL,


   CONSTRAINT pk_driver PRIMARY KEY (driver_id),
   CONSTRAINT uq_driver_email UNIQUE (email),
   CONSTRAINT uq_driver_phone UNIQUE (phone)
);


CREATE TABLE VEHICLE (
   vehicle_id INT AUTO_INCREMENT,
   plate_number VARCHAR(10) NOT NULL,
   plate_province CHAR(2) NOT NULL,
   make VARCHAR(40) NOT NULL,
   model VARCHAR(40) NOT NULL,


   CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
   CONSTRAINT uq_vehicle_plate UNIQUE (plate_number, plate_province)
);


CREATE TABLE REGISTERS (
   driver_id INT NOT NULL,
   vehicle_id INT NOT NULL,
   is_primary_owner BOOLEAN NOT NULL DEFAULT FALSE,
   registered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,


   CONSTRAINT pk_registers
       PRIMARY KEY (driver_id, vehicle_id),


   CONSTRAINT fk_registers_driver
       FOREIGN KEY (driver_id)
       REFERENCES DRIVER(driver_id),


   CONSTRAINT fk_registers_vehicle
       FOREIGN KEY (vehicle_id)
       REFERENCES VEHICLE(vehicle_id)
);


CREATE TABLE PARKING_LOT (
   lot_id INT AUTO_INCREMENT,
   lot_name VARCHAR(100) NOT NULL,
   address VARCHAR(255) NOT NULL,
   lot_type VARCHAR(30) NOT NULL,
   hourly_rate DECIMAL(8,2) NOT NULL,


   CONSTRAINT pk_parking_lot
       PRIMARY KEY (lot_id),


   CONSTRAINT chk_parking_lot_rate
       CHECK (hourly_rate >= 0)
);


CREATE TABLE PARKING_SPACE (
   lot_id INT NOT NULL,
   space_number VARCHAR(10) NOT NULL,
   level_number TINYINT NOT NULL DEFAULT 0,
   space_type ENUM(
       'STANDARD',
       'EV',
       'ACCESSIBLE',
       'MOTORCYCLE'
   ) NOT NULL,
   status ENUM(
       'ACTIVE',
       'OUT_OF_SERVICE'
   ) NOT NULL DEFAULT 'ACTIVE',
   is_covered BOOLEAN NOT NULL DEFAULT FALSE,


   CONSTRAINT pk_parking_space
       PRIMARY KEY (lot_id, space_number),


   CONSTRAINT fk_parking_space_lot
       FOREIGN KEY (lot_id)
       REFERENCES PARKING_LOT(lot_id)
);


CREATE TABLE RESERVATION (
   reservation_id INT AUTO_INCREMENT,
   driver_id INT NOT NULL,
   lot_id INT NOT NULL,
   space_number VARCHAR(10) NOT NULL,
   start_time DATETIME NOT NULL,
   end_time DATETIME NOT NULL,
   status VARCHAR(20) NOT NULL,
   locked_hourly_rate DECIMAL(8,2) NOT NULL,


   CONSTRAINT pk_reservation
       PRIMARY KEY (reservation_id),


   CONSTRAINT fk_reservation_driver
       FOREIGN KEY (driver_id)
       REFERENCES DRIVER(driver_id),


   CONSTRAINT fk_reservation_space
       FOREIGN KEY (lot_id, space_number)
       REFERENCES PARKING_SPACE(lot_id, space_number),


   CONSTRAINT chk_reservation_times
       CHECK (end_time > start_time),


   CONSTRAINT chk_reservation_rate
       CHECK (locked_hourly_rate >= 0)
);


CREATE TABLE PARKING_SESSION (
   session_id INT AUTO_INCREMENT,
   vehicle_id INT NOT NULL,
   lot_id INT NOT NULL,
   space_number VARCHAR(10) NOT NULL,
   entry_time DATETIME NOT NULL,
   exit_time DATETIME,
   status VARCHAR(20) NOT NULL,
   total_fee DECIMAL(8,2),


   CONSTRAINT pk_parking_session
       PRIMARY KEY (session_id),


   CONSTRAINT fk_session_vehicle
       FOREIGN KEY (vehicle_id)
       REFERENCES VEHICLE(vehicle_id),


   CONSTRAINT fk_session_space
       FOREIGN KEY (lot_id, space_number)
       REFERENCES PARKING_SPACE(lot_id, space_number),


   CONSTRAINT chk_session_times
       CHECK (exit_time IS NULL OR exit_time > entry_time),


   CONSTRAINT chk_session_fee
       CHECK (total_fee IS NULL OR total_fee >= 0)
);


CREATE TABLE PAYMENT (
   payment_id INT AUTO_INCREMENT,
   session_id INT NOT NULL,
   amount DECIMAL(8,2) NOT NULL,
   payment_method VARCHAR(30) NOT NULL,
   status VARCHAR(20) NOT NULL,
   paid_at DATETIME,


   CONSTRAINT pk_payment
       PRIMARY KEY (payment_id),


   CONSTRAINT fk_payment_session
       FOREIGN KEY (session_id)
       REFERENCES PARKING_SESSION(session_id),


   CONSTRAINT chk_payment_amount
       CHECK (amount >= 0)
);


CREATE TABLE INTERSECTION (
   intersection_id INT AUTO_INCREMENT,
   intersection_name VARCHAR(100) NOT NULL,
   latitude DECIMAL(9,6) NOT NULL,
   longitude DECIMAL(9,6) NOT NULL,
   congestion_threshold INT NOT NULL,


   CONSTRAINT pk_intersection
       PRIMARY KEY (intersection_id),


   CONSTRAINT chk_intersection_latitude
       CHECK (latitude BETWEEN -90 AND 90),


   CONSTRAINT chk_intersection_longitude
       CHECK (longitude BETWEEN -180 AND 180),


   CONSTRAINT chk_congestion_threshold
       CHECK (congestion_threshold >= 0)
);


CREATE TABLE SENSOR (
   sensor_id INT AUTO_INCREMENT,
   intersection_id INT,
   lot_id INT,
   space_number VARCHAR(10),
   serial_number VARCHAR(50) NOT NULL,
   sensor_type VARCHAR(30) NOT NULL,
   install_date DATE NOT NULL,
   status VARCHAR(20) NOT NULL,


   CONSTRAINT pk_sensor
       PRIMARY KEY (sensor_id),


   CONSTRAINT uq_sensor_serial
       UNIQUE (serial_number),


   CONSTRAINT uq_sensor_space
       UNIQUE (lot_id, space_number),


   CONSTRAINT fk_sensor_intersection
       FOREIGN KEY (intersection_id)
       REFERENCES INTERSECTION(intersection_id),


   CONSTRAINT fk_sensor_space
       FOREIGN KEY (lot_id, space_number)
       REFERENCES PARKING_SPACE(lot_id, space_number)
);


CREATE TABLE TRAFFIC_READING (
   reading_id INT AUTO_INCREMENT,
   sensor_id INT NOT NULL,
   recorded_at DATETIME NOT NULL,
   vehicle_count INT NOT NULL,
   avg_speed_kmh DECIMAL(6,2) NOT NULL,
   congestion_level VARCHAR(20) NOT NULL,


   CONSTRAINT pk_traffic_reading
       PRIMARY KEY (reading_id),


   CONSTRAINT fk_reading_sensor
       FOREIGN KEY (sensor_id)
       REFERENCES SENSOR(sensor_id),


   CONSTRAINT chk_vehicle_count
       CHECK (vehicle_count >= 0),


   CONSTRAINT chk_avg_speed
       CHECK (avg_speed_kmh >= 0)
)
