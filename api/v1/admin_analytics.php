<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    header('Allow: GET, OPTIONS');
    api_fail(405, 'Method not allowed.');
}
$header = api_authorization_header();
if (!preg_match('/^Bearer ([a-f0-9]{64})$/', $header, $matches)) {
    api_fail(401, 'Kailangan ng admin sign-in.');
}
$pdo = api_db();
$statement = $pdo->prepare('SELECT a.id, a.full_name, a.email FROM admin_sessions s JOIN admin_accounts a ON a.id = s.admin_id WHERE s.token_hash = ? AND s.expires_at > UTC_TIMESTAMP()');
$statement->execute([hash('sha256', $matches[1])]);
if (!$statement->fetch()) {
    api_fail(401, 'Nag-expire ang admin session. Mag-log in muli.');
}

$counts = $pdo->query("SELECT
    (SELECT COUNT(*) FROM guest_accounts) AS total_guests,
    (SELECT COUNT(*) FROM guest_accounts WHERE created_at >= UTC_DATE()) AS guests_today,
    (SELECT COUNT(*) FROM auth_activity WHERE event_type = 'guest_registered' AND created_at >= DATE_SUB(UTC_TIMESTAMP(), INTERVAL 30 DAY)) AS registrations_30d,
    (SELECT COUNT(*) FROM auth_activity WHERE event_type = 'guest_login' AND created_at >= DATE_SUB(UTC_TIMESTAMP(), INTERVAL 30 DAY)) AS logins_30d,
    (SELECT COUNT(DISTINCT guest_id) FROM auth_activity WHERE event_type = 'guest_login' AND created_at >= DATE_SUB(UTC_TIMESTAMP(), INTERVAL 30 DAY)) AS active_guests_30d")->fetch();
$recent = $pdo->query("SELECT email, event_type AS event, ip_address AS ipAddress, created_at AS createdAt FROM auth_activity ORDER BY id DESC LIMIT 50")->fetchAll();
$daily = $pdo->query("SELECT DATE(created_at) AS day,
    SUM(event_type = 'guest_registered') AS registrations,
    SUM(event_type = 'guest_login') AS logins
    FROM auth_activity WHERE created_at >= DATE_SUB(UTC_DATE(), INTERVAL 6 DAY)
    GROUP BY DATE(created_at) ORDER BY day")->fetchAll();
api_response([
    'totals' => array_map('intval', $counts),
    'recentActivity' => array_map(static fn (array $row): array => [
        'email' => $row['email'],
        'event' => $row['event'],
        'ipAddress' => $row['ipAddress'],
        'createdAt' => $row['createdAt'],
    ], $recent),
    'dailyActivity' => array_map(static fn (array $row): array => [
        'day' => $row['day'],
        'registrations' => (int) $row['registrations'],
        'logins' => (int) $row['logins'],
    ], $daily),
]);
