<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('admin', 'Administrator dashboard', ['Users' => safe_count('users'), 'Patients' => safe_count('patients')], ['Users and roles', 'Permissions', 'Audit log', 'System settings']);
