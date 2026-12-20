<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('doctor', 'Doctor dashboard', ['Patients' => safe_count('patients')], ['My appointments', 'Patient records', 'Prescriptions', 'Lab orders']);
