<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('manager', 'Manager dashboard', ['Patients' => safe_count('patients')], ['Hospital reports', 'Staff overview', 'Finance summary', 'Departments']);
