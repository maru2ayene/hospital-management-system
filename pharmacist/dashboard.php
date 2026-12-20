<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('pharmacist', 'Pharmacy dashboard', [], ['Prescription queue', 'Medicine stock', 'Dispensing history']);
