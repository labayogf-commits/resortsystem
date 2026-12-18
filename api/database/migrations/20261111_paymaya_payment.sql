ALTER TABLE reservations
  MODIFY COLUMN payment_method ENUM('gcash', 'cash', 'bank_transfer', 'paymaya') NOT NULL DEFAULT 'cash';

UPDATE reservations
SET payment_method = 'paymaya'
WHERE payment_method = 'bank_transfer';

ALTER TABLE reservations
  MODIFY COLUMN payment_method ENUM('gcash', 'cash', 'paymaya') NOT NULL DEFAULT 'cash';
