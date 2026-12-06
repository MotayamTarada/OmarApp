<?php
// BROVIAL production configuration. Set DB_PASS and JWT_SECRET in the
// server environment. A missing value prevents production startup.
// Set the company details before issuing real invoices.

declare(strict_types=1);

$env = static function (string $key, string $default): string {
    $value = getenv($key);
    return ($value === false || $value === '') ? $default : $value;
};

return [
    'db' => [
        'host'    => $env('DB_HOST', 'localhost'),      // e.g. localhost or the host from the hosting panel
        'port'    => (int) $env('DB_PORT', '3306'),
        'name'    => $env('DB_NAME', 'u182014959_brovial'),   // the existing database you imported DDL.sql into
        'user'    => $env('DB_USER', 'u182014959_brovial'),
        'pass'    => $env('DB_PASS', 'CHANGE_ME'),   // <-- the password of the Hostinger database user (hPanel > Databases)
        'charset' => 'utf8mb4',
    ],
    'app' => [
        'env'   => $env('APP_ENV', 'production'),
        'debug' => false,                                       // never true in production
    ],
    'jwt' => [
        // At least 32 random bytes, e.g.:  php -r "echo bin2hex(random_bytes(32));"
        // Changing it later logs every user out.
        'secret' => $env('JWT_SECRET', 'CHANGE_ME'),
        'issuer' => 'brovial-api',
        'ttl'    => (int) $env('JWT_TTL', '28800'),             // 8 hours
    ],
    'login_limit' => [
        'max_attempts'       => 5,
        'max_attempts_email' => 20,
        'window_seconds'     => 900,
    ],
    'uploads' => [
        // Absolute path OUTSIDE the web root, writable by PHP. Invoice PDFs are
        // stored in its sibling folder "invoices" (…/brovial_storage/invoices).
        // InfinityFree allows files only inside htdocs ("DO NOT UPLOAD FILES HERE" in /),
        // so storage lives in htdocs/Backend/storage, blocked by Backend/.htaccess and
        // by a deny-all .htaccess in every storage folder.
        'path'            => $env('UPLOAD_PATH', dirname(__DIR__) . '/storage/uploads'),
        'max_image_bytes' => 10 * 1024 * 1024,
        'max_video_bytes' => 100 * 1024 * 1024,
        'max_files'       => 10,
    ],
    'billing' => [
        'vat_rate'         => 19,
        'offer_valid_days' => 30,
        'payment_days'     => 14,
    ],
    // Printed on every invoice and Stornorechnung (§ 14 UStG).
    'company' => [
        'name'     => $env('COMPANY_NAME', 'BROVIAL GmbH'),
        'street'   => $env('COMPANY_STREET', 'Musterstraße 1'),
        'zip'      => $env('COMPANY_ZIP', '10115'),
        'city'     => $env('COMPANY_CITY', 'Berlin'),
        'phone'    => $env('COMPANY_PHONE', '+49 30 1234560'),
        'email'    => $env('COMPANY_EMAIL', 'info@brovial.de'),
        'vat_id'   => $env('COMPANY_VAT_ID', 'DE000000000'),          // USt-IdNr. or Steuernummer
        'iban'     => $env('COMPANY_IBAN', 'DE00 0000 0000 0000 0000 00'),
        'bic'      => $env('COMPANY_BIC', 'XXXXDEXXXXX'),
        'bank'     => $env('COMPANY_BANK', 'Musterbank'),
        'manager'  => $env('COMPANY_MANAGER', 'Max Mustermann'),
        'register' => $env('COMPANY_REGISTER', 'Amtsgericht Berlin, HRB 000000'),
    ],
    'cors' => [
        // Exact HTTPS origin(s) of the Flutter web app, as regexes. No localhost here.
        'allowed_origins' => [
            $env('CORS_ORIGIN', '#^https://(www\.)?brovial\.de$#'),   // the site itself (with and without www)
        ],
    ],
];
