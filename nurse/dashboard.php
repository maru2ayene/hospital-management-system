<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('nurse', 'Nurse dashboard', [], ['Assigned patients', 'Vital signs', 'Nursing notes']);
