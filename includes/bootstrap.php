<?php
/**
 * Loaded at the top of every page: config, database, helpers, session.
 */
declare(strict_types=1);

define('HMS_ROOT', dirname(__DIR__));

$GLOBALS['hms_config'] = require HMS_ROOT . '/config/app.php';
require_once HMS_ROOT . '/config/database.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/schema.php';
require_once __DIR__ . '/auth.php';
require_once __DIR__ . '/layout.php';

date_default_timezone_set((string)config('timezone', 'UTC'));

if (config('debug')) {
    ini_set('display_errors', '1');
    error_reporting(E_ALL);
} else {
    ini_set('display_errors', '0');
}

header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: SAMEORIGIN');
header('Referrer-Policy: same-origin');

start_secure_session();
