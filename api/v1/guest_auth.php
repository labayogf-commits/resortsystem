<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$method = $_SERVER['REQUEST_METHOD'];
$input = api_input();
$email = strtolower(api_required_string($input, 'email', 190));
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    api_fail(422, 'Maglagay ng wastong email address.');
}
$password = $input['password'] ?? null;
if (!is_string($password) || strlen($password) < 8 || strlen($password) > 200) {
    api_fail(422, 'Ang password ay dapat may 8 hanggang 200 character.');
}
$pdo = api_db();

if ($method === 'POST' && ($input['action'] ?? '') === 'register') {
    $name = api_required_string($input, 'fullName', 120);
    $phone = api_required_string($input, 'phone', 40);
    $adminCheck = $pdo->prepare('SELECT 1 FROM admin_accounts WHERE email = ?');
    $adminCheck->execute([$email]);
    if ($adminCheck->fetchColumn()) {
        api_fail(409, 'Admin account ang gumagamit ng email na ito. Mag-sign in bilang admin.');
    }
    try {
        $statement = $pdo->prepare('INSERT INTO guest_accounts (full_name, email, phone, password_hash) VALUES (?, ?, ?, ?)');
        $statement->execute([$name, $email, $phone, password_hash($password, PASSWORD_DEFAULT)]);
        $guestId = (int) $pdo->lastInsertId();
        guest_auth_activity($pdo, $guestId, $email, 'guest_registered');
    } catch (PDOException $error) {
        if ($error->getCode() === '23000') {
            api_fail(409, 'May account na gamit ang email na ito.');
        }
        throw $error;
    }
} elseif ($method !== 'POST' || ($input['action'] ?? '') !== 'login') {
    header('Allow: POST, OPTIONS');
    api_fail(405, 'Method not allowed.');
}

$statement = $pdo->prepare('SELECT id, full_name, email, phone, password_hash FROM guest_accounts WHERE email = ?');
$statement->execute([$email]);
$guest = $statement->fetch();
if (!$guest || !password_verify($password, $guest['password_hash'])) {
    api_fail(401, 'Hindi tama ang email o password.');
}
$guestId = (int) $guest['id'];
guest_auth_activity($pdo, $guestId, $email, 'guest_login');
$token = bin2hex(random_bytes(32));
$statement = $pdo->prepare('INSERT INTO guest_sessions (guest_id, token_hash, expires_at) VALUES (?, ?, DATE_ADD(UTC_TIMESTAMP(), INTERVAL 30 DAY))');
$statement->execute([(int) $guest['id'], hash('sha256', $token)]);
api_response([
    'token' => $token,
    'guest' => [
        'id' => $guestId,
        'fullName' => $guest['full_name'],
        'email' => $guest['email'],
        'phone' => $guest['phone'],
    ],
]);

function guest_auth_activity(PDO $pdo, int $guestId, string $email, string $event): void
{
    $statement = $pdo->prepare('INSERT INTO auth_activity (guest_id, email, event_type, ip_address, user_agent) VALUES (?, ?, ?, ?, ?)');
    $statement->execute([
        $guestId,
        $email,
        $event,
        substr((string) ($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45),
        substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 500),
    ]);
}
