<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('receptionist', 'Reception dashboard', ['Patients' => safe_count('patients')], ['Register a patient', 'Appointments', 'Billing desk']);
