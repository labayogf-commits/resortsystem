<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$pdo = api_db();
$method = $_SERVER['REQUEST_METHOD'];
if (!admin_authenticated($pdo)) {
    api_fail(401, 'Admin sign-in required to view billing records.');
}

if ($method === 'GET') {
    $rows = $pdo->query(
        "SELECT r.id, r.guest_name, r.phone, rooms.name AS room_name,
                r.check_in, r.check_out, r.guest_count, r.payment_method,
                r.payment_reference, r.total_amount, r.payment_status, r.status AS reservation_status
         FROM reservations r JOIN rooms ON rooms.id = r.room_id
         WHERE r.status <> 'cancelled'
         ORDER BY r.check_in DESC, r.id DESC"
    )->fetchAll();
    api_response(array_map('billing_row', $rows));
}

if ($method === 'PATCH') {
    $id = api_id();
    $input = api_input();
    $paymentStatus = (string) ($input['paymentStatus'] ?? '');
    if (!in_array($paymentStatus, ['unpaid', 'paid'], true)) {
        api_fail(422, 'Payment status must be paid or unpaid.');
    }
    $statement = $pdo->prepare('UPDATE reservations SET payment_status = ? WHERE id = ? AND status <> \'cancelled\'');
    $statement->execute([$paymentStatus, $id]);
    $row = billing_by_id($pdo, $id);
    if (!$row) {
        api_fail(404, 'Invoice not found.');
    }
    api_response(billing_row($row));
}

header('Allow: GET, PATCH, OPTIONS');
api_fail(405, 'Method not allowed.');

function admin_authenticated(PDO $pdo): bool
{
    $header = api_authorization_header();
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/', $header, $matches)) {
        return false;
    }
    $statement = $pdo->prepare(
        'SELECT 1 FROM admin_sessions WHERE token_hash = ? AND expires_at > UTC_TIMESTAMP()'
    );
    $statement->execute([hash('sha256', $matches[1])]);
    return (bool) $statement->fetchColumn();
}

function billing_by_id(PDO $pdo, int $id): ?array
{
    $statement = $pdo->prepare(
        "SELECT r.id, r.guest_name, r.phone, rooms.name AS room_name,
                r.check_in, r.check_out, r.guest_count, r.payment_method,
                r.payment_reference, r.total_amount, r.payment_status, r.status AS reservation_status
         FROM reservations r JOIN rooms ON rooms.id = r.room_id
         WHERE r.id = ? AND r.status <> 'cancelled'"
    );
    $statement->execute([$id]);
    $row = $statement->fetch();
    return $row ?: null;
}

function billing_row(array $row): array
{
    $paymentMethod = $row['payment_method'];
    $reservationStatus = [
        'checked_in' => 'checkedIn',
        'checked_out' => 'checkedOut',
    ][$row['reservation_status']] ?? $row['reservation_status'];
    return [
        'id' => (int) $row['id'],
        'guestName' => $row['guest_name'],
        'phone' => $row['phone'],
        'roomName' => $row['room_name'],
        'checkIn' => $row['check_in'],
        'checkOut' => $row['check_out'],
        'guestCount' => (int) $row['guest_count'],
        'paymentMethod' => $paymentMethod,
        'paymentReference' => $row['payment_reference'] ?? '',
        'totalAmount' => (float) $row['total_amount'],
        'paymentStatus' => $row['payment_status'],
        'reservationStatus' => $reservationStatus,
    ];
}
