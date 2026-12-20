<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Accept, Authorization');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');

$environmentFile = dirname(__DIR__, 2) . '/.env';
if (is_file($environmentFile) && is_readable($environmentFile)) {
    foreach (file($environmentFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
        $line = trim($line);
        if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
            continue;
        }
        [$key, $value] = explode('=', $line, 2);
        $key = trim($key);
        $value = trim($value);
        if ($key !== '' && getenv($key) === false) {
            putenv($key . '=' . $value);
            $_ENV[$key] = $value;
        }
    }
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

final class ApiError extends RuntimeException
{
    public int $status;

    public function __construct(int $status, string $message)
    {
        parent::__construct($message);
        $this->status = $status;
    }
}

set_exception_handler(static function (Throwable $error): void {
    $status = $error instanceof ApiError ? $error->status : 500;
    $message = $status >= 500
        ? 'Server error. Check the PHP error log.'
        : $error->getMessage();
    if (
        $error instanceof PDOException
        && (int) ($error->errorInfo[1] ?? 0) === 1054
        && str_contains($error->getMessage(), 'payment_')
    ) {
        $message = 'Database update needed. Import api/database/migrations/20261022_reservation_payment.sql in phpMyAdmin.';
    }
    if ($error instanceof PDOException && (int) ($error->errorInfo[1] ?? 0) === 1146) {
        $message = 'Database setup needed. Import api/database/schema.sql into the database configured by RESORT_DB_NAME.';
    }
    if ($status >= 500) {
        error_log((string) $error);
    }
    http_response_code($status);
    echo json_encode([
        'data' => null,
        'message' => $message,
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
});

function api_response($data, int $status = 200): void
{
    http_response_code($status);
    echo json_encode(['data' => $data, 'message' => null], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function api_fail(int $status, string $message): void
{
    throw new ApiError($status, $message);
}

function api_input(): array
{
    $body = file_get_contents('php://input');
    $data = json_decode($body ?: '[]', true);
    if (!is_array($data)) {
        api_fail(400, 'Request body must be a JSON object.');
    }
    return $data;
}

function api_authorization_header(): string
{
    $authorization = (string) ($_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
    if ($authorization !== '') {
        return $authorization;
    }
    if (function_exists('getallheaders')) {
        foreach (getallheaders() as $name => $value) {
            if (strtolower((string) $name) === 'authorization') {
                return (string) $value;
            }
        }
    }
    return '';
}

function api_id(): int
{
    $id = filter_var($_GET['id'] ?? null, FILTER_VALIDATE_INT);
    if ($id === false || $id === null || $id < 1) {
        api_fail(400, 'A valid id query parameter is required.');
    }
    return $id;
}

function api_db(): PDO
{
    static $pdo = null;
    if ($pdo instanceof PDO) {
        return $pdo;
    }
    $host = getenv('RESORT_DB_HOST') ?: '127.0.0.1';
    $port = getenv('RESORT_DB_PORT') ?: '3306';
    $name = getenv('RESORT_DB_NAME') ?: 'resort_system';
    $user = getenv('RESORT_DB_USER') ?: 'root';
    $password = getenv('RESORT_DB_PASSWORD') ?: '';
    $dsn = "mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4";
    $options = [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ];
    $sslCa = getenv('RESORT_DB_SSL_CA');
    if ($sslCa !== false && $sslCa !== '') {
        $options[PDO::MYSQL_ATTR_SSL_CA] = $sslCa;
        $options[PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] = true;
    } elseif (filter_var(getenv('RESORT_DB_SSL') ?: 'false', FILTER_VALIDATE_BOOLEAN)) {
        $options[PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] = false;
    }
    $pdo = new PDO(
        $dsn,
        $user,
        $password,
        $options
    );
    return $pdo;
}

function room_row(array $row): array
{
    return [
        'id' => (int) $row['id'],
        'name' => $row['name'],
        'category' => $row['category'],
        'capacity' => (int) $row['capacity'],
        'nightlyRate' => (float) $row['nightly_rate'],
        'isActive' => (bool) $row['is_active'],
    ];
}

function reservation_row(array $row): array
{
    $status = [
        'checked_in' => 'checkedIn',
        'checked_out' => 'checkedOut',
    ][$row['status']] ?? $row['status'];
    return [
        'id' => (int) $row['id'],
        'guestName' => $row['guest_name'],
        'phone' => $row['phone'],
        'roomId' => (int) $row['room_id'],
        'roomName' => $row['room_name'] ?? null,
        'checkIn' => $row['check_in'],
        'checkOut' => $row['check_out'],
        'guestCount' => (int) $row['guest_count'],
        'paymentMethod' => $row['payment_method'] ?? 'cash',
        'paymentReference' => $row['payment_reference'] ?? '',
        'status' => $status,
        'notes' => $row['notes'] ?? '',
    ];
}

function api_required_string(array $data, string $key, int $maxLength): string
{
    if (!isset($data[$key]) || !is_string($data[$key])) {
        api_fail(422, "Invalid {$key} value.");
    }
    $value = trim($data[$key]);
    $length = function_exists('mb_strlen') ? mb_strlen($value) : strlen($value);
    if ($value === '' || $length > $maxLength) {
        api_fail(422, "Invalid {$key} value.");
    }
    return $value;
}

function api_int(array $data, string $key, int $min, int $max): int
{
    $value = filter_var($data[$key] ?? null, FILTER_VALIDATE_INT);
    if ($value === false || $value < $min || $value > $max) {
        api_fail(422, "Invalid {$key} value.");
    }
    return $value;
}

function api_rate(array $data): float
{
    $value = filter_var($data['nightlyRate'] ?? null, FILTER_VALIDATE_FLOAT);
    if ($value === false || $value <= 0 || $value > 100000000) {
        api_fail(422, 'Invalid nightlyRate value.');
    }
    return (float) $value;
}

function api_room_by_id(PDO $pdo, int $id, bool $lock = false): ?array
{
    $query = 'SELECT * FROM rooms WHERE id = ?' . ($lock ? ' FOR UPDATE' : '');
    $statement = $pdo->prepare($query);
    $statement->execute([$id]);
    $room = $statement->fetch();
    return $room ?: null;
}

function api_reservation_by_id(PDO $pdo, int $id): ?array
{
    $statement = $pdo->prepare('SELECT r.*, rooms.name AS room_name FROM reservations r JOIN rooms ON rooms.id = r.room_id WHERE r.id = ?');
    $statement->execute([$id]);
    $booking = $statement->fetch();
    return $booking ?: null;
}

function api_valid_dates(array $data): array
{
    $checkIn = trim((string) ($data['checkIn'] ?? ''));
    $checkOut = trim((string) ($data['checkOut'] ?? ''));
    $start = DateTimeImmutable::createFromFormat('!Y-m-d', $checkIn);
    $end = DateTimeImmutable::createFromFormat('!Y-m-d', $checkOut);
    if (!$start || !$end || $start->format('Y-m-d') !== $checkIn || $end->format('Y-m-d') !== $checkOut) {
        api_fail(422, 'Use YYYY-MM-DD for check-in and check-out dates.');
    }
    if ($end <= $start) {
        api_fail(422, 'Check-out must be after check-in.');
    }
    if ($start < new DateTimeImmutable('today')) {
        api_fail(422, 'Check-in must be today or a future date.');
    }
    return [$checkIn, $checkOut];
}

function api_ensure_room_free(PDO $pdo, int $roomId, string $checkIn, string $checkOut, ?int $ignoreId = null): void
{
    $sql = "SELECT id FROM reservations
            WHERE room_id = ? AND status IN ('pending', 'confirmed', 'checked_in')
              AND check_in < ? AND check_out > ?";
    $params = [$roomId, $checkOut, $checkIn];
    if ($ignoreId !== null) {
        $sql .= ' AND id <> ?';
        $params[] = $ignoreId;
    }
    $sql .= ' LIMIT 1';
    $statement = $pdo->prepare($sql);
    $statement->execute($params);
    if ($statement->fetch()) {
        api_fail(409, 'This room already has a reservation for those dates.');
    }
}
