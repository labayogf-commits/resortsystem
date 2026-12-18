<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Allow: POST, OPTIONS');
    api_fail(405, 'Method not allowed.');
}
$input = api_input();
$action = $input['action'] ?? '';
$email = strtolower(api_required_string($input, 'email', 190));
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    api_fail(422, 'Maglagay ng wastong email address.');
}
$password = $input['password'] ?? null;
if (!is_string($password) || $password === '' || strlen($password) > 200) {
    api_fail(422, 'Ilagay ang wastong admin password.');
}
if ($action === 'register' && strlen($password) < 10) {
    api_fail(422, 'Ang admin password ay dapat may 10 hanggang 200 character.');
}
$pdo = api_db();
if ($action === 'register') {
    $host = strtolower((string) (parse_url('http://' . ($_SERVER['HTTP_HOST'] ?? ''), PHP_URL_HOST) ?: ''));
    if (!in_array($host, ['localhost', '127.0.0.1', '::1'], true)) {
        api_fail(403, 'Sa localhost lang puwedeng i-register ang unang admin account.');
    }
    if ((int) $pdo->query('SELECT COUNT(*) FROM admin_accounts')->fetchColumn() > 0) {
        api_fail(409, 'May admin account na. Mag-log in gamit ang kasalukuyang admin account.');
    }
    $name = api_required_string($input, 'fullName', 120);
    try {
        $statement = $pdo->prepare('INSERT INTO admin_accounts (full_name, email, password_hash) VALUES (?, ?, ?)');
        $statement->execute([$name, $email, password_hash($password, PASSWORD_DEFAULT)]);
    } catch (PDOException $error) {
        if ($error->getCode() === '23000') {
            api_fail(409, 'May admin account na gamit ang email na ito.');
        }
        throw $error;
    }
} elseif ($action !== 'login') {
    api_fail(422, 'Hindi kilalang admin action.');
}

$statement = $pdo->prepare('SELECT id, full_name, email, password_hash FROM admin_accounts WHERE email = ?');
$statement->execute([$email]);
$admin = $statement->fetch();
$passwordMatches = $admin && password_verify($password, $admin['password_hash']);
if (
    $admin
    && !$passwordMatches
    && password_get_info($admin['password_hash'])['algoName'] === 'unknown'
    && hash_equals($admin['password_hash'], $password)
) {
    $upgrade = $pdo->prepare('UPDATE admin_accounts SET password_hash = ? WHERE id = ?');
    $upgrade->execute([password_hash($password, PASSWORD_DEFAULT), (int) $admin['id']]);
    $passwordMatches = true;
}
if (!$admin || !$passwordMatches) {
    api_fail(401, 'Hindi tama ang email o password.');
}
$token = bin2hex(random_bytes(32));
$statement = $pdo->prepare('INSERT INTO admin_sessions (admin_id, token_hash, expires_at) VALUES (?, ?, DATE_ADD(UTC_TIMESTAMP(), INTERVAL 8 HOUR))');
$statement->execute([(int) $admin['id'], hash('sha256', $token)]);
api_response([
    'token' => $token,
    'admin' => ['id' => (int) $admin['id'], 'fullName' => $admin['full_name'], 'email' => $admin['email']],
]);
