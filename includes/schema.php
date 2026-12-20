<?php
/**
 * Finds the real column names in users / roles / login_attempts, so the login
 * code still works if your SQL file names a column slightly differently
 * (password vs password_hash, created_at vs attempted_at, and so on).
 * Run check_schema.php to see what was detected.
 */
declare(strict_types=1);

final class Schema
{
    /** table => [lowercase column => ['name' => real name, 'type' => data type]] */
    private static ?array $cols = null;
    private static ?array $auth = null;
    private static ?array $att  = null;

    private static function load(): void
    {
        self::$cols = [];
        $sql = "SELECT TABLE_NAME AS tbl, COLUMN_NAME AS col, DATA_TYPE AS dtype
                FROM INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE()
                  AND TABLE_NAME IN ('users', 'roles', 'login_attempts')";
        foreach (Database::connect()->query($sql)->fetchAll() as $r) {
            self::$cols[strtolower($r['tbl'])][strtolower($r['col'])] = [
                'name' => $r['col'],
                'type' => strtolower((string)$r['dtype']),
            ];
        }
    }

    public static function columns(string $table): array
    {
        if (self::$cols === null) {
            self::load();
        }
        return self::$cols[$table] ?? [];
    }

    /** First candidate name that exists in the table (real spelling), or null. */
    public static function pick(string $table, array $candidates): ?string
    {
        $have = self::columns($table);
        foreach ($candidates as $c) {
            if (isset($have[strtolower($c)])) {
                return $have[strtolower($c)]['name'];
            }
        }
        return null;
    }

    public static function type(string $table, ?string $col): ?string
    {
        return $col === null ? null : (self::columns($table)[strtolower($col)]['type'] ?? null);
    }

    /** Columns used for signing in. */
    public static function auth(): array
    {
        return self::$auth ??= [
            'u_id'         => self::pick('users', ['id', 'user_id']),
            'u_username'   => self::pick('users', ['username', 'user_name', 'login']),
            'u_password'   => self::pick('users', ['password_hash', 'password', 'pass_hash']),
            'u_role_id'    => self::pick('users', ['role_id']),
            'u_status'     => self::pick('users', ['status', 'is_active', 'active']),
            'u_name'       => self::pick('users', ['full_name', 'fullname', 'name']),
            'u_last_login' => self::pick('users', ['last_login_at', 'last_login']),
            'r_id'         => self::pick('roles', ['id', 'role_id']),
            'r_slug'       => self::pick('roles', ['slug', 'role_slug', 'code', 'name', 'role_name']),
        ];
    }

    /** Columns used for the lockout. */
    public static function attempts(): array
    {
        if (self::$att === null) {
            $success = self::pick('login_attempts', ['success', 'was_successful', 'is_success', 'successful']);
            // The lockout logic compares with 0/1, so only use a numeric column.
            if (!in_array(self::type('login_attempts', $success), ['tinyint', 'smallint', 'int', 'bit'], true)) {
                $success = null;
            }
            self::$att = [
                'a_username' => self::pick('login_attempts', ['username', 'login', 'identifier', 'email']),
                'a_ip'       => self::pick('login_attempts', ['ip_address', 'ip']),
                'a_time'     => self::pick('login_attempts', ['attempted_at', 'created_at', 'attempt_time', 'attempted_on']),
                'a_success'  => $success,
                'a_agent'    => self::pick('login_attempts', ['user_agent']),
            ];
        }
        return self::$att;
    }

    /** Throws if a column that sign-in cannot work without is missing. */
    public static function requireAuth(): void
    {
        $required = ['u_id', 'u_username', 'u_password', 'u_role_id', 'r_id', 'r_slug'];
        $missing  = [];
        foreach ($required as $key) {
            if (self::auth()[$key] === null) {
                $missing[] = $key;
            }
        }
        if ($missing) {
            throw new RuntimeException('Cannot find these columns: ' . implode(', ', $missing) . '. Open check_schema.php.');
        }
    }
}
