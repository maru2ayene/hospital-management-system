<?php
declare(strict_types=1);

/* ================= Session ================= */

function start_secure_session(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        return;
    }

    $https = !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off';
    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');
    session_name((string)config('session_name', 'HMSSESSID'));
    session_set_cookie_params([
        'lifetime' => 0,
        'path'     => (string)config('base_url', '') ?: '/',
        'secure'   => $https,
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
    session_start();

    // Idle timeout
    $maxIdle = (int)config('session_lifetime', 1800);
    if (isset($_SESSION['user']) && time() - (int)($_SESSION['last_activity'] ?? 0) > $maxIdle) {
        $_SESSION = [];
        session_regenerate_id(true);
        flash('warning', 'You were signed out after a period of inactivity. Sign in again to continue.');
    }
    $_SESSION['last_activity'] = time();
}

function is_logged_in(): bool
{
    return !empty($_SESSION['user']['id']);
}

function current_user(): ?array
{
    return $_SESSION['user'] ?? null;
}

function current_role(): ?string
{
    return $_SESSION['user']['role'] ?? null;
}

function logout_user(): void
{
    $_SESSION = [];
    session_regenerate_id(true);
}

function dashboard_path_for(?string $role): ?string
{
    $map = (array)config('dashboards', []);
    return $role !== null && isset($map[$role]) ? $map[$role] : null;
}

/* ================= Access control ================= */

function require_login(): void
{
    if (!is_logged_in()) {
        flash('warning', 'Sign in to continue.');
        redirect('/login.php');
    }
}

/** Only the listed roles may open the page. */
function require_role(string ...$roles): void
{
    require_login();
    if (!in_array(current_role(), $roles, true)) {
        http_response_code(403);
        $home = dashboard_path_for(current_role()) ?? '/login.php';
        echo '<!doctype html><meta charset="utf-8"><title>Access denied</title>'
           . '<body style="font-family:system-ui,sans-serif;max-width:32rem;margin:4rem auto;padding:0 1rem">'
           . '<h1>Access denied</h1>'
           . '<p>Your account does not have permission to open this page.</p>'
           . '<p><a href="' . e(url($home)) . '">Go to your dashboard</a></p></body>';
        exit;
    }
}

/* ================= Sign in ================= */

/** Roles may be stored as "Laboratory Technician" or "lab_technician"; map them to the config keys. */
function normalize_role(string $raw): string
{
    $s = trim((string)preg_replace('/[^a-z]+/', '_', strtolower($raw)), '_');
    $alias = [
        'system_administrator'  => 'admin',
        'administrator'         => 'admin',
        'hospital_manager'      => 'manager',
        'laboratory_technician' => 'laboratory',
        'lab_technician'        => 'laboratory',
        'laboratory_tech'       => 'laboratory',
        'lab_tech'              => 'laboratory',
        'lab'                   => 'laboratory',
        'accountant_cashier'    => 'accountant',
        'cashier'               => 'accountant',
    ];
    return $alias[$s] ?? $s;
}

function find_user(string $username): ?array
{
    Schema::requireAuth();
    $m = Schema::auth();

    $select = [
        "u.`{$m['u_id']}` AS uid",
        "u.`{$m['u_username']}` AS uname",
        "u.`{$m['u_password']}` AS phash",
        "r.`{$m['r_slug']}` AS rslug",
    ];
    if ($m['u_status']) {
        $select[] = "u.`{$m['u_status']}` AS ustatus";
    }
    if ($m['u_name']) {
        $select[] = "u.`{$m['u_name']}` AS ufull";
    }

    $sql = 'SELECT ' . implode(', ', $select)
         . ' FROM `users` u LEFT JOIN `roles` r ON r.`' . $m['r_id'] . '` = u.`' . $m['u_role_id'] . '`'
         . ' WHERE u.`' . $m['u_username'] . '` = ? LIMIT 1';

    $st = Database::connect()->prepare($sql);
    $st->execute([$username]);
    $row = $st->fetch();
    return $row === false ? null : $row;
}

function user_is_active(mixed $status): bool
{
    if ($status === null) {
        return true; // no status column
    }
    return in_array(strtolower(trim((string)$status)), ['active', '1', 'enabled', 'true', 'yes'], true);
}

/* ---------- Lockout (login_attempts table) ---------- */

function failed_attempt_count(string $username): int
{
    $a = Schema::attempts();
    if (!$a['a_username'] || !$a['a_time']) {
        return 0;
    }
    $u = "`{$a['a_username']}`";
    $t = "`{$a['a_time']}`";
    $window = max(1, (int)config('lockout_minutes', 15));

    $sql = "SELECT COUNT(*) FROM `login_attempts` WHERE $u = ? AND $t > (NOW() - INTERVAL $window MINUTE)";
    $params = [$username];
    if ($a['a_success']) {
        $s = "`{$a['a_success']}`";
        // Count only failures after the last successful sign-in.
        $sql .= " AND $s = 0 AND $t > COALESCE((SELECT MAX($t) FROM `login_attempts` WHERE $u = ? AND $s = 1), '1000-01-01 00:00:00')";
        $params[] = $username;
    }

    try {
        $st = Database::connect()->prepare($sql);
        $st->execute($params);
        return (int)$st->fetchColumn();
    } catch (Throwable $e) {
        error_log('Lockout check failed: ' . $e->getMessage());
        return 0;
    }
}

function is_locked_out(string $username): bool
{
    return failed_attempt_count($username) >= (int)config('max_login_attempts', 5);
}

function record_attempt(string $username, bool $success): void
{
    $a = Schema::attempts();
    if (!$a['a_username']) {
        return;
    }

    $cols = ["`{$a['a_username']}`"];
    $ph   = ['?'];
    $vals = [mb_substr($username, 0, 100)];

    if ($a['a_ip']) {
        $cols[] = "`{$a['a_ip']}`";
        $ph[]   = '?';
        $vals[] = client_ip();
    }
    if ($a['a_time']) {
        $cols[] = "`{$a['a_time']}`";
        $ph[]   = 'NOW()';
    }
    if ($a['a_success']) {
        $cols[] = "`{$a['a_success']}`";
        $ph[]   = '?';
        $vals[] = $success ? 1 : 0;
    }
    if ($a['a_agent']) {
        $cols[] = "`{$a['a_agent']}`";
        $ph[]   = '?';
        $vals[] = mb_substr((string)($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 255);
    }

    try {
        $sql = 'INSERT INTO `login_attempts` (' . implode(', ', $cols) . ') VALUES (' . implode(', ', $ph) . ')';
        Database::connect()->prepare($sql)->execute($vals);
    } catch (Throwable $e) {
        error_log('Could not record login attempt: ' . $e->getMessage());
    }
}

/**
 * Try to sign in. Returns [true, ''] on success or [false, 'message for the user'].
 */
function attempt_login(string $username, string $password): array
{
    $generic = 'Wrong username or password.';

    if ($username === '' || $password === '') {
        return [false, 'Enter your username and password.'];
    }

    try {
        if (is_locked_out($username)) {
            return [false, 'Too many failed attempts. Try again in ' . (int)config('lockout_minutes', 15) . ' minutes.'];
        }

        $row = find_user($username);

        if ($row === null) {
            // Same work as a real check, so timing does not reveal which usernames exist.
            static $dummy = null;
            $dummy ??= password_hash('dummy-password', PASSWORD_DEFAULT);
            password_verify($password, $dummy);
            record_attempt($username, false);
            return [false, $generic];
        }

        if (!password_verify($password, (string)$row['phash'])) {
            record_attempt($username, false);
            return [false, $generic];
        }

        if (!user_is_active($row['ustatus'] ?? null)) {
            record_attempt($username, false);
            return [false, 'This account is not active. Contact the administrator.'];
        }

        $role = normalize_role((string)($row['rslug'] ?? ''));
        if (dashboard_path_for($role) === null) {
            return [false, 'Your account has no valid role. Contact the administrator.'];
        }

        // Success
        session_regenerate_id(true);
        unset($_SESSION['_csrf']);
        $_SESSION['user'] = [
            'id'       => $row['uid'],
            'username' => (string)$row['uname'],
            'name'     => (string)(($row['ufull'] ?? '') !== '' ? $row['ufull'] : $row['uname']),
            'role'     => $role,
        ];
        $_SESSION['last_activity'] = time();
        record_attempt($username, true);

        $m = Schema::auth();
        try {
            $db = Database::connect();
            if ($m['u_last_login']) {
                $db->prepare("UPDATE `users` SET `{$m['u_last_login']}` = NOW() WHERE `{$m['u_id']}` = ?")
                   ->execute([$row['uid']]);
            }
            if (password_needs_rehash((string)$row['phash'], PASSWORD_DEFAULT)) {
                $db->prepare("UPDATE `users` SET `{$m['u_password']}` = ? WHERE `{$m['u_id']}` = ?")
                   ->execute([password_hash($password, PASSWORD_DEFAULT), $row['uid']]);
            }
        } catch (Throwable $e) {
            error_log('Post-login update failed: ' . $e->getMessage());
        }

        return [true, ''];
    } catch (Throwable $e) {
        error_log('Login error: ' . $e->getMessage());
        return [false, config('debug')
            ? 'Setup problem: ' . $e->getMessage()
            : 'Sign-in is unavailable right now. Contact the administrator.'];
    }
}
