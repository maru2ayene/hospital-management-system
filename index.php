<?php
declare(strict_types=1);
require __DIR__ . '/includes/bootstrap.php';

$home = is_logged_in() ? dashboard_path_for(current_role()) : null;
redirect($home ?? '/login.php');
