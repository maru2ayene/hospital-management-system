<?php
/**
 * Setup check for Phase 2. Open it once in the browser, read the result,
 * then DELETE this file. It only answers on localhost.
 */
declare(strict_types=1);
require __DIR__ . '/includes/bootstrap.php';

if (!in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true)) {
    http_response_code(403);
    exit('Local access only.');
}

ini_set('display_errors', '1');
error_reporting(E_ALL);
$pdo = Database::connect();

function badge(bool $ok): string
{
    return $ok ? '<b style="color:#17603a">OK</b>' : '<b style="color:#b3261e">PROBLEM</b>';
}
function dump_table(array $rows): void
{
    if (!$rows) { echo '<p><i>No rows.</i></p>'; return; }
    echo '<table border="1" cellpadding="5" cellspacing="0"><tr>';
    foreach (array_keys($rows[0]) as $h) { echo '<th>' . e($h) . '</th>'; }
    echo '</tr>';
    foreach ($rows as $r) {
        echo '<tr>';
        foreach ($r as $v) { echo '<td>' . e($v ?? 'NULL') . '</td>'; }
        echo '</tr>';
    }
    echo '</table>';
}
?>
<!doctype html>
<meta charset="utf-8">
<title>Phase 2 setup check</title>
<body style="font-family:system-ui,sans-serif;max-width:60rem;margin:2rem auto;padding:0 1rem;line-height:1.5">
<h1>Phase 2 setup check</h1>
<p>Delete <code>check_schema.php</code> when you are done.</p>

<h2>1. Columns found for sign-in</h2>
<?php
$required = ['u_id', 'u_username', 'u_password', 'u_role_id', 'r_id', 'r_slug'];
$rows = [];
foreach (Schema::auth() as $k => $v) {
    $rows[] = ['need' => in_array($k, $required, true) ? 'required' : 'optional', 'item' => $k, 'column found' => $v ?? 'NOT FOUND'];
}
dump_table($rows);
$authOk = true;
foreach ($required as $k) { if (Schema::auth()[$k] === null) { $authOk = false; } }
echo '<p>Sign-in columns: ' . badge($authOk) . '</p>';
?>

<h2>2. Columns found for the lockout (login_attempts)</h2>
<?php
$rows = [];
foreach (Schema::attempts() as $k => $v) { $rows[] = ['item' => $k, 'column found' => $v ?? 'NOT FOUND']; }
dump_table($rows);
$a = Schema::attempts();
$lockOk = $a['a_username'] && $a['a_time'] && $a['a_success'];
echo '<p>Lockout: ' . badge((bool)$lockOk) . ($lockOk ? '' : ' (lockout is switched off until the username, time and numeric success columns are found)') . '</p>';
$cols = $pdo->query("SELECT COLUMN_NAME AS name, COLUMN_TYPE AS type, IS_NULLABLE AS nullable, COLUMN_DEFAULT AS def FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'login_attempts' ORDER BY ORDINAL_POSITION")->fetchAll();
echo '<p>Actual columns in login_attempts:</p>';
dump_table($cols);
?>

<h2>3. Roles</h2>
<?php
$roles = $pdo->query('SELECT * FROM `roles`')->fetchAll();
$slugCol = Schema::auth()['r_slug'];
foreach ($roles as &$r) {
    $key = $slugCol ? normalize_role((string)($r[$slugCol] ?? '')) : '';
    $r['=> dashboard key'] = $key;
    $r['dashboard configured'] = dashboard_path_for($key) !== null ? 'yes' : 'NO';
}
unset($r);
dump_table($roles);
?>

<h2>4. Users and demo password</h2>
<p>Checks whether each account's stored password matches <code>Hospital@123</code>.</p>
<?php
$m = Schema::auth();
if ($authOk) {
    $sel = "u.`{$m['u_username']}` AS username, u.`{$m['u_password']}` AS phash, r.`{$m['r_slug']}` AS role";
    if ($m['u_status']) { $sel .= ", u.`{$m['u_status']}` AS status"; }
    $users = $pdo->query("SELECT $sel FROM `users` u LEFT JOIN `roles` r ON r.`{$m['r_id']}` = u.`{$m['u_role_id']}` ORDER BY u.`{$m['u_username']}`")->fetchAll();
    $allOk = true;
    foreach ($users as &$u) {
        $match = password_verify('Hospital@123', (string)$u['phash']);
        $allOk = $allOk && $match;
        $u['password = Hospital@123'] = $match ? 'yes' : 'NO';
        $u['active'] = user_is_active($u['status'] ?? null) ? 'yes' : 'NO';
        unset($u['phash']);
    }
    unset($u);
    dump_table($users);
    echo '<p>Demo passwords: ' . badge($allOk) . '</p>';
} else {
    echo '<p>Skipped: fix section 1 first.</p>';
}
?>
</body>
