<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$pdo = api_db();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $adminId = authenticated_id($pdo, 'admin_sessions', 'admin_id');
    if ($adminId === null) {
        api_fail(401, 'Admin sign-in required to view service requests.');
    }
    $rows = $pdo->query(
        'SELECT id, guest_name, room_name, category, details, status, created_at
         FROM service_requests ORDER BY FIELD(status, \'pending\', \'in_progress\', \'resolved\'), created_at DESC'
    )->fetchAll();
    api_response(array_map('service_request_row', $rows));
}

if ($method === 'POST') {
    $guestId = authenticated_id($pdo, 'guest_sessions', 'guest_id');
    if ($guestId === null) {
        api_fail(401, 'Guest sign-in required to submit a service request.');
    }
    $input = api_input();
    $category = api_required_string($input, 'category', 80);
    $details = api_required_string($input, 'details', 2000);
    $roomName = $input['roomName'] ?? null;
    if ($roomName !== null && (!is_string($roomName) || strlen($roomName) > 100)) {
        api_fail(422, 'Invalid room name.');
    }
    $guest = $pdo->prepare('SELECT full_name FROM guest_accounts WHERE id = ?');
    $guest->execute([$guestId]);
    $guestName = $guest->fetchColumn();
    if (!is_string($guestName)) {
        api_fail(401, 'Guest account not found. Sign in again.');
    }
    $statement = $pdo->prepare(
        'INSERT INTO service_requests (guest_id, guest_name, room_name, category, details)
         VALUES (?, ?, ?, ?, ?)'
    );
    $statement->execute([$guestId, $guestName, $roomName ?: null, $category, $details]);
    $id = (int) $pdo->lastInsertId();
    $statement = $pdo->prepare(
        'SELECT id, guest_name, room_name, category, details, status, created_at
         FROM service_requests WHERE id = ?'
    );
    $statement->execute([$id]);
    api_response(service_request_row($statement->fetch()), 201);
}

if ($method === 'PATCH') {
    if (authenticated_id($pdo, 'admin_sessions', 'admin_id') === null) {
        api_fail(401, 'Admin sign-in required to update service requests.');
    }
    $id = api_id();
    $input = api_input();
    $status = (string) ($input['status'] ?? '');
    $statusMap = [
        'pending' => 'pending',
        'inProgress' => 'in_progress',
        'resolved' => 'resolved',
    ];
    if (!isset($statusMap[$status])) {
        api_fail(422, 'Invalid service request status.');
    }
    $statement = $pdo->prepare('UPDATE service_requests SET status = ? WHERE id = ?');
    $statement->execute([$statusMap[$status], $id]);
    $statement = $pdo->prepare(
        'SELECT id, guest_name, room_name, category, details, status, created_at
         FROM service_requests WHERE id = ?'
    );
    $statement->execute([$id]);
    $row = $statement->fetch();
    if (!$row) {
        api_fail(404, 'Service request not found.');
    }
    api_response(service_request_row($row));
}

header('Allow: GET, POST, PATCH, OPTIONS');
api_fail(405, 'Method not allowed.');

function authenticated_id(PDO $pdo, string $table, string $idColumn): ?int
{
    $header = api_authorization_header();
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/', $header, $matches)) {
        return null;
    }
    $statement = $pdo->prepare(
        "SELECT {$idColumn} FROM {$table} WHERE token_hash = ? AND expires_at > UTC_TIMESTAMP()"
    );
    $statement->execute([hash('sha256', $matches[1])]);
    $id = $statement->fetchColumn();
    return $id === false ? null : (int) $id;
}

function service_request_row(array $row): array
{
    return [
        'id' => (int) $row['id'],
        'guestName' => $row['guest_name'],
        'roomName' => $row['room_name'] ?? '',
        'category' => $row['category'],
        'details' => $row['details'],
        'status' => ['in_progress' => 'inProgress'][$row['status']] ?? $row['status'],
        'createdAt' => $row['created_at'],
    ];
}
