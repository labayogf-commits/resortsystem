<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$pdo = api_db();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $rows = $pdo->query('SELECT * FROM rooms ORDER BY id DESC')->fetchAll();
    api_response(array_map('room_row', $rows));
}

if ($method === 'POST') {
    $input = api_input();
    $name = api_required_string($input, 'name', 100);
    $category = api_required_string($input, 'category', 60);
    $capacity = api_int($input, 'capacity', 1, 1000);
    $rate = api_rate($input);
    try {
        $statement = $pdo->prepare('INSERT INTO rooms (name, category, capacity, nightly_rate) VALUES (?, ?, ?, ?)');
        $statement->execute([$name, $category, $capacity, $rate]);
    } catch (PDOException $error) {
        if ($error->getCode() === '23000') {
            api_fail(409, 'A room with that name already exists.');
        }
        throw $error;
    }
    $room = api_room_by_id($pdo, (int) $pdo->lastInsertId());
    api_response(room_row($room), 201);
}

if ($method === 'PUT') {
    $id = api_id();
    $input = api_input();
    $name = api_required_string($input, 'name', 100);
    $category = api_required_string($input, 'category', 60);
    $capacity = api_int($input, 'capacity', 1, 1000);
    $rate = api_rate($input);
    $active = filter_var($input['isActive'] ?? null, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
    if ($active === null) {
        api_fail(422, 'Invalid isActive value.');
    }
    if (!api_room_by_id($pdo, $id)) {
        api_fail(404, 'Room not found.');
    }
    $capacityCheck = $pdo->prepare(
        "SELECT MAX(guest_count) AS max_guests FROM reservations
         WHERE room_id = ? AND status IN ('pending', 'confirmed', 'checked_in')"
    );
    $capacityCheck->execute([$id]);
    $maxGuests = $capacityCheck->fetchColumn();
    if ($maxGuests !== false && $maxGuests !== null && $capacity < (int) $maxGuests) {
        api_fail(409, 'Capacity cannot be lower than an existing active reservation.');
    }
    try {
        $statement = $pdo->prepare('UPDATE rooms SET name = ?, category = ?, capacity = ?, nightly_rate = ?, is_active = ? WHERE id = ?');
        $statement->execute([$name, $category, $capacity, $rate, (int) $active, $id]);
    } catch (PDOException $error) {
        if ($error->getCode() === '23000') {
            api_fail(409, 'A room with that name already exists.');
        }
        throw $error;
    }
    api_response(room_row(api_room_by_id($pdo, $id)));
}

if ($method === 'PATCH') {
    $id = api_id();
    $input = api_input();
    if (!array_key_exists('isActive', $input)) {
        api_fail(422, 'Only isActive can be changed with PATCH on rooms.');
    }
    $active = filter_var($input['isActive'], FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
    if ($active === null) {
        api_fail(422, 'Invalid isActive value.');
    }
    $statement = $pdo->prepare('UPDATE rooms SET is_active = ? WHERE id = ?');
    $statement->execute([(int) $active, $id]);
    $room = api_room_by_id($pdo, $id);
    if (!$room) {
        api_fail(404, 'Room not found.');
    }
    api_response(room_row($room));
}

if ($method === 'DELETE') {
    $id = api_id();
    try {
        $statement = $pdo->prepare('DELETE FROM rooms WHERE id = ?');
        $statement->execute([$id]);
    } catch (PDOException $error) {
        if ($error->getCode() === '23000') {
            api_fail(409, 'This room has reservation history and cannot be deleted.');
        }
        throw $error;
    }
    if ($statement->rowCount() === 0) {
        api_fail(404, 'Room not found.');
    }
    api_response(['deleted' => true]);
}

header('Allow: GET, POST, PUT, PATCH, DELETE, OPTIONS');
api_fail(405, 'Method not allowed.');
