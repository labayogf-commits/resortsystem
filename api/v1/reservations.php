<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$pdo = api_db();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $rows = $pdo->query(
        'SELECT r.*, rooms.name AS room_name
         FROM reservations r JOIN rooms ON rooms.id = r.room_id
         ORDER BY r.check_in DESC, r.id DESC'
    )->fetchAll();
    api_response(array_map('reservation_row', $rows));
}

if ($method === 'POST') {
    $input = api_input();
    $guestName = api_required_string($input, 'guestName', 120);
    $phone = api_required_string($input, 'phone', 40);
    $roomId = api_int($input, 'roomId', 1, PHP_INT_MAX);
    $guestCount = api_int($input, 'guestCount', 1, 1000);
    $paymentMethod = (string) ($input['paymentMethod'] ?? '');
    if (!in_array($paymentMethod, ['gcash', 'cash', 'paymaya'], true)) {
        api_fail(422, 'Choose GCash, cash, or PayMaya as the payment method.');
    }
    $paymentReference = $input['paymentReference'] ?? '';
    if (!is_string($paymentReference) || strlen($paymentReference) > 120) {
        api_fail(422, 'Invalid payment reference.');
    }
    $rawNotes = $input['notes'] ?? '';
    if (!is_string($rawNotes)) {
        api_fail(422, 'Invalid notes value.');
    }
    $notes = trim($rawNotes);
    if (strlen($notes) > 4000) {
        api_fail(422, 'Notes are too long.');
    }
    [$checkIn, $checkOut] = api_valid_dates($input);

    $pdo->beginTransaction();
    try {
        $room = api_room_by_id($pdo, $roomId, true);
        if (!$room || !(bool) $room['is_active']) {
            api_fail(409, 'The selected room is not available for new bookings.');
        }
        if ($guestCount > (int) $room['capacity']) {
            api_fail(422, 'Guest count is above the room capacity.');
        }
        api_ensure_room_free($pdo, $roomId, $checkIn, $checkOut);
        $nights = (new DateTimeImmutable($checkOut))->diff(new DateTimeImmutable($checkIn))->days;
        $totalAmount = (float) $room['nightly_rate'] * $nights;
        $statement = $pdo->prepare(
            'INSERT INTO reservations (guest_name, phone, room_id, check_in, check_out, guest_count, payment_method, payment_reference, total_amount, status, notes)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, \'pending\', ?)'
        );
        $statement->execute([
            $guestName,
            $phone,
            $roomId,
            $checkIn,
            $checkOut,
            $guestCount,
            $paymentMethod,
            trim($paymentReference) ?: null,
            $totalAmount,
            $notes,
        ]);
        $id = (int) $pdo->lastInsertId();
        $pdo->commit();
    } catch (Throwable $error) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $error;
    }
    api_response(reservation_row(api_reservation_by_id($pdo, $id)), 201);
}

if ($method === 'PATCH') {
    $header = api_authorization_header();
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/', $header, $matches)) {
        api_fail(401, 'Admin sign-in required to approve reservations.');
    }
    $session = $pdo->prepare(
        'SELECT 1 FROM admin_sessions WHERE token_hash = ? AND expires_at > UTC_TIMESTAMP()'
    );
    $session->execute([hash('sha256', $matches[1])]);
    if (!$session->fetchColumn()) {
        api_fail(401, 'Admin session expired. Sign in again.');
    }
    $id = api_id();
    $input = api_input();
    $status = (string) ($input['status'] ?? '');
    $statusMap = [
        'pending' => 'pending',
        'confirmed' => 'confirmed',
        'checkedIn' => 'checked_in',
        'checkedOut' => 'checked_out',
        'cancelled' => 'cancelled',
    ];
    if (!array_key_exists($status, $statusMap)) {
        api_fail(422, 'Invalid reservation status.');
    }
    $dbStatus = $statusMap[$status];
    $booking = api_reservation_by_id($pdo, $id);
    if (!$booking) {
        api_fail(404, 'Reservation not found.');
    }
    if ($dbStatus === 'confirmed') {
        $pdo->beginTransaction();
        try {
            $room = api_room_by_id($pdo, (int) $booking['room_id'], true);
            if (!$room || !(bool) $room['is_active']) {
                api_fail(409, 'The room is not available for new confirmed bookings.');
            }
            if ((int) $booking['guest_count'] > (int) $room['capacity']) {
                api_fail(409, 'The guest count exceeds this room capacity.');
            }
            api_ensure_room_free($pdo, (int) $booking['room_id'], $booking['check_in'], $booking['check_out'], $id);
            $statement = $pdo->prepare('UPDATE reservations SET status = ? WHERE id = ?');
            $statement->execute([$dbStatus, $id]);
            $pdo->commit();
        } catch (Throwable $error) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $error;
        }
    } else {
        $statement = $pdo->prepare('UPDATE reservations SET status = ? WHERE id = ?');
        $statement->execute([$dbStatus, $id]);
    }
    api_response(reservation_row(api_reservation_by_id($pdo, $id)));
}

header('Allow: GET, POST, PATCH, OPTIONS');
api_fail(405, 'Method not allowed.');
