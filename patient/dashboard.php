<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('patient', 'My health portal', [], ['My appointments', 'My lab results', 'My invoices', 'My profile']);
