<?php
declare(strict_types=1);

function role_label(?string $role): string
{
    return [
        'admin'        => 'System Administrator',
        'manager'      => 'Hospital Manager',
        'doctor'       => 'Doctor',
        'nurse'        => 'Nurse',
        'receptionist' => 'Receptionist',
        'pharmacist'   => 'Pharmacist',
        'laboratory'   => 'Laboratory Technician',
        'accountant'   => 'Accountant / Cashier',
        'patient'      => 'Patient',
    ][$role ?? ''] ?? 'User';
}

function render_flash(array $extra = []): void
{
    foreach (array_merge(pull_flash(), $extra) as $f) {
        $type = in_array($f['type'], ['error', 'warning', 'success'], true) ? $f['type'] : 'warning';
        echo '<div class="notice notice-' . e($type) . '" role="alert">' . e($f['message']) . '</div>';
    }
}

function render_header(string $title): void
{
    header('Cache-Control: no-store, max-age=0');
    $user = current_user();
    ?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title><?= e($title) ?> | <?= e(config('app_name')) ?></title>
  <link rel="stylesheet" href="<?= e(url('/assets/css/hms-auth.css')) ?>">
</head>
<body>
  <header class="topbar">
    <div class="brand"><?= e(config('app_name')) ?></div>
    <?php if ($user): ?>
    <div class="who">
      <div><?= e($user['name']) ?> <span><?= e(role_label($user['role'])) ?></span></div>
      <form method="post" action="<?= e(url('/logout.php')) ?>">
        <?= csrf_field() ?>
        <button class="btn btn-quiet" type="submit">Sign out</button>
      </form>
    </div>
    <?php endif; ?>
  </header>
  <main class="page">
<?php
}

function render_footer(): void
{
    echo "  </main>\n</body>\n</html>\n";
}

/** Count rows in a table; returns '-' if the table does not exist. Table name is checked, never user input. */
function safe_count(string $table): string
{
    if (!preg_match('/^[a-z_]+$/', $table)) {
        return '-';
    }
    try {
        return (string)Database::connect()->query("SELECT COUNT(*) FROM `$table`")->fetchColumn();
    } catch (Throwable $e) {
        return '-';
    }
}

/**
 * Starter dashboard used by all nine roles.
 * $facts   = ['Label' => 'value', ...]
 * $modules = list of module names planned for later phases
 */
function render_role_dashboard(string $role, string $title, array $facts, array $modules): void
{
    require_role($role);
    $user = current_user();

    render_header($title);
    render_flash();
    ?>
    <h1><?= e($title) ?></h1>
    <p class="lead">Signed in as <?= e($user['name']) ?> (<?= e(role_label($role)) ?>).</p>

    <?php if ($facts): ?>
    <section class="panel">
      <h2>Overview</h2>
      <dl class="facts">
        <?php foreach ($facts as $label => $value): ?>
        <div><dt><?= e($label) ?></dt><dd><?= e($value) ?></dd></div>
        <?php endforeach; ?>
      </dl>
    </section>
    <?php endif; ?>

    <section class="panel">
      <h2>Your modules</h2>
      <ul class="modules">
        <?php foreach ($modules as $m): ?>
        <li><span><?= e($m) ?></span><span class="status">Not built yet</span></li>
        <?php endforeach; ?>
      </ul>
    </section>
<?php
    render_footer();
}
