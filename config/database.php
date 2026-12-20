<?php
/**
 * Database connection (PDO singleton).
 * Edit the constants below to match your XAMPP MySQL setup.
 */
declare(strict_types=1);

final class Database
{
    private const HOST    = '127.0.0.1';
    private const NAME    = 'hospital_management_system';
    private const USER    = 'root';
    private const PASS    = 'NewPass123';          // XAMPP default is empty
    private const CHARSET = 'utf8mb4';

    private static ?PDO $pdo = null;

    public static function connect(): PDO
    {
        if (self::$pdo === null) {
            $dsn = sprintf('mysql:host=%s;dbname=%s;charset=%s', self::HOST, self::NAME, self::CHARSET);
            try {
                self::$pdo = new PDO($dsn, self::USER, self::PASS, [
                    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                    PDO::ATTR_EMULATE_PREPARES   => false,   // real prepared statements
                ]);
            } catch (PDOException $e) {
                error_log('DB connection failed: ' . $e->getMessage());
                http_response_code(500);
                exit('Service temporarily unavailable. Please contact the administrator.');
            }
        }
        return self::$pdo;
    }
}
