<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

http_response_code(200);
echo json_encode([
    'service' => 'resort-system-api',
    'status' => 'ok',
    'endpoints' => [
        'rooms' => '/api/v1/rooms.php',
        'signIn' => '/api/v1/sign_in.php',
        'adminAuth' => '/api/v1/admin_auth.php',
    ],
], JSON_UNESCAPED_SLASHES);
