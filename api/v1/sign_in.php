<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Allow: POST, OPTIONS');
    api_fail(405, 'Method not allowed.');
}
$input = api_input();
$email = strtolower(api_required_string($input, 'email', 190));
$password = $input['password'] ?? null;
if (!filter_var($email, FILTER_VALIDATE_EMAIL) || !is_string($password) || $password === '') {
    api_fail(422, 'Ilagay ang email at password.');
}
$pdo = api_db();
$statement = $pdo->prepare("SELECT id, full_name, email, phone, password_hash, 'guest' AS account_type FROM guest_accounts WHERE email = ?
    UNION ALL
    SELECT id, full_name, email, NULL AS phone, password_hash, 'admin' AS account_type FROM admin_accounts WHERE email = ?");
$statement->execute([$email, $email]);
$accounts = $statement->fetchAll();
$account = null;
usort($accounts, static fn (array $left, array $right): int => ($right['account_type'] === 'admin') <=> ($left['account_type'] === 'admin'));
foreach ($accounts as $candidate) {
    $passwordMatches = password_verify($password, $candidate['password_hash']);
    if (
        !$passwordMatches
        && $candidate['account_type'] === 'admin'
        && password_get_info($candidate['password_hash'])['algoName'] === 'unknown'
        && hash_equals($candidate['password_hash'], $password)
    ) {
        $upgrade = $pdo->prepare('UPDATE admin_accounts SET password_hash = ? WHERE id = ?');
        $upgrade->execute([password_hash($password, PASSWORD_DEFAULT), (int) $candidate['id']]);
        $passwordMatches = true;
    }
    if ($passwordMatches) {
        $account = $candidate;
        break;
    }
}
if (!$account) {
    api_fail(401, 'Hindi tama ang email o password.');
}

$token = bin2hex(random_bytes(32));
$isAdmin = $account['account_type'] === 'admin';
$table = $isAdmin ? 'admin_sessions' : 'guest_sessions';
$idColumn = $isAdmin ? 'admin_id' : 'guest_id';
$lifetime = $isAdmin ? 8 : 30;
$statement = $pdo->prepare("INSERT INTO {$table} ({$idColumn}, token_hash, expires_at) VALUES (?, ?, DATE_ADD(UTC_TIMESTAMP(), INTERVAL {$lifetime} HOUR))");
$statement->execute([(int) $account['id'], hash('sha256', $token)]);
if (!$isAdmin) {
    $activity = $pdo->prepare("INSERT INTO auth_activity (guest_id, email, event_type, ip_address, user_agent) VALUES (?, ?, 'guest_login', ?, ?)");
    $activity->execute([
        (int) $account['id'],
        $email,
        substr((string) ($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45),
        substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 500),
    ]);
}
api_response([
    'role' => $account['account_type'],
    'token' => $token,
    'profile' => [
        'id' => (int) $account['id'],
        'fullName' => $account['full_name'],
        'email' => $account['email'],
        'phone' => $account['phone'],
    ],
]);
