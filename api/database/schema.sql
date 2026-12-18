CREATE DATABASE IF NOT EXISTS resort_system
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE resort_system;

CREATE TABLE IF NOT EXISTS guest_accounts (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL,
  phone VARCHAR(40) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_guest_accounts_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS guest_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  guest_id BIGINT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_guest_sessions_token (token_hash),
  KEY ix_guest_sessions_expiry (expires_at),
  CONSTRAINT fk_guest_sessions_guest FOREIGN KEY (guest_id) REFERENCES guest_accounts (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admin_accounts (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_admin_accounts_email (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admin_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  admin_id BIGINT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_admin_sessions_token (token_hash),
  KEY ix_admin_sessions_expiry (expires_at),
  CONSTRAINT fk_admin_sessions_admin FOREIGN KEY (admin_id) REFERENCES admin_accounts (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS auth_activity (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  guest_id BIGINT UNSIGNED NULL,
  email VARCHAR(190) NOT NULL,
  event_type ENUM('guest_registered', 'guest_login') NOT NULL,
  ip_address VARCHAR(45) NULL,
  user_agent VARCHAR(500) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_auth_activity_created (created_at),
  KEY ix_auth_activity_guest (guest_id, created_at),
  CONSTRAINT fk_auth_activity_guest FOREIGN KEY (guest_id) REFERENCES guest_accounts (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS rooms (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  category VARCHAR(60) NOT NULL,
  capacity SMALLINT UNSIGNED NOT NULL,
  nightly_rate DECIMAL(12,2) NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_rooms_name (name),
  CONSTRAINT chk_rooms_capacity CHECK (capacity > 0),
  CONSTRAINT chk_rooms_rate CHECK (nightly_rate > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS reservations (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  guest_name VARCHAR(120) NOT NULL,
  phone VARCHAR(40) NOT NULL,
  room_id INT UNSIGNED NOT NULL,
  check_in DATE NOT NULL,
  check_out DATE NOT NULL,
  guest_count SMALLINT UNSIGNED NOT NULL,
  payment_method ENUM('gcash', 'cash', 'paymaya') NOT NULL DEFAULT 'cash',
  payment_reference VARCHAR(120) NULL,
  total_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  payment_status ENUM('unpaid', 'paid') NOT NULL DEFAULT 'unpaid',
  status ENUM('pending', 'confirmed', 'checked_in', 'checked_out', 'cancelled') NOT NULL DEFAULT 'pending',
  notes VARCHAR(4000) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_reservations_room_dates (room_id, check_in, check_out, status),
  KEY ix_reservations_check_in (check_in),
  KEY ix_reservations_payment_status (payment_status),
  CONSTRAINT chk_reservations_dates CHECK (check_out > check_in),
  CONSTRAINT chk_reservations_guests CHECK (guest_count > 0),
  CONSTRAINT fk_reservations_room FOREIGN KEY (room_id) REFERENCES rooms (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS service_requests (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  guest_id BIGINT UNSIGNED NULL,
  guest_name VARCHAR(120) NOT NULL,
  room_name VARCHAR(100) NULL,
  category VARCHAR(80) NOT NULL,
  details VARCHAR(2000) NOT NULL,
  status ENUM('pending', 'in_progress', 'resolved') NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_service_requests_status_created (status, created_at),
  KEY ix_service_requests_guest (guest_id, created_at),
  CONSTRAINT fk_service_requests_guest FOREIGN KEY (guest_id) REFERENCES guest_accounts (id) ON DELETE SET NULL
) ENGINE=InnoDB;

INSERT IGNORE INTO rooms (name, category, capacity, nightly_rate) VALUES
  ('Room 101', 'Standard', 2, 2500.00),
  ('Room 102', 'Standard', 2, 2500.00),
  ('Villa 201', 'Family Villa', 6, 6800.00),
  ('Suite 301', 'Ocean Suite', 4, 5200.00);
