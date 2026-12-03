<?php
// Legacy entry point: provides $pdo for scripts that `require 'conectionDB.php'`.
// Credentials now live in config/config.php (database: brovial_db).

declare(strict_types=1);

require_once __DIR__ . '/src/autoload.php';

use Brovial\Helpers\Database;

try {
    $pdo = Database::connection();
} catch (PDOException $e) {
    // Log the details server-side; never send them to the client.
    error_log('BROVIAL DB connection failed: ' . $e->getMessage());
    http_response_code(500);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => false,
        'message' => 'Datenbankverbindung fehlgeschlagen',
        'data'    => null,
    ], JSON_UNESCAPED_UNICODE);
    exit;
}
