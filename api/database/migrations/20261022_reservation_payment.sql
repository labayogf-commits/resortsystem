USE resort_system;

ALTER TABLE reservations
  ADD COLUMN payment_method ENUM('gcash', 'cash', 'paymaya') NOT NULL DEFAULT 'cash' AFTER guest_count,
  ADD COLUMN payment_reference VARCHAR(120) NULL AFTER payment_method;
