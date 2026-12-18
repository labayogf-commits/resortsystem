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
