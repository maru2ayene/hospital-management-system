<?php
declare(strict_types=1);
require __DIR__ . '/includes/bootstrap.php';

if (is_logged_in()) {
    $home = dashboard_path_for(current_role());
    if ($home !== null) {
        redirect($home);
    }
    logout_user(); // role no longer valid
}

$errors   = [];
$username = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $username = trim((string)($_POST['username'] ?? ''));

    if (!csrf_check($_POST['_csrf'] ?? null)) {
        $errors[] = ['type' => 'error', 'message' => 'The form expired. Try again.'];
    } else {
        [$ok, $message] = attempt_login($username, (string)($_POST['password'] ?? ''));
        if ($ok) {
            redirect(dashboard_path_for(current_role()));
        }
        $errors[] = ['type' => 'error', 'message' => $message];
    }
}

header('Cache-Control: no-store, max-age=0');
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Sign in | <?= e(config('app_name')) ?></title>
  <link rel="stylesheet" href="<?= e(url('/assets/css/hms-auth.css')) ?>">
</head>
<body>
  <div class="login">
    <aside class="login-side">
      <h1><?= e(config('app_name')) ?></h1>
      <p>Hospital records, appointments, laboratory and billing in one place.</p>
    </aside>
    <main class="login-main">
      <form class="login-form" method="post" action="<?= e(url('/login.php')) ?>" autocomplete="off">
        <h2>Sign in</h2>
        <?php render_flash($errors); ?>
        <?= csrf_field() ?>
        <div class="field">
          <label for="username">Username</label>
          <input id="username" name="username" type="text" value="<?= e($username) ?>" required autofocus autocapitalize="none" spellcheck="false">
        </div>
        <div class="field">
          <label for="password">Password</label>
          <input id="password" name="password" type="password" required autocomplete="current-password">
        </div>
        <button class="btn" type="submit">Sign in</button>
        <p class="hint">After <?= (int)config('max_login_attempts', 5) ?> wrong passwords the account is locked for <?= (int)config('lockout_minutes', 15) ?> minutes.</p>
      </form>
    </main>
  </div>
</body>
</html>
