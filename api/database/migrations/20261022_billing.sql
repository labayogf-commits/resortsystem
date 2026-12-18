ALTER TABLE reservations
  ADD COLUMN total_amount DECIMAL(12,2) NOT NULL DEFAULT 0 AFTER payment_reference,
  ADD COLUMN payment_status ENUM('unpaid', 'paid') NOT NULL DEFAULT 'unpaid' AFTER total_amount,
  ADD KEY ix_reservations_payment_status (payment_status);

UPDATE reservations r
JOIN rooms ON rooms.id = r.room_id
SET r.total_amount = rooms.nightly_rate * DATEDIFF(r.check_out, r.check_in)
WHERE r.total_amount = 0;
