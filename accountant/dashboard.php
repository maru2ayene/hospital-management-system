<?php
declare(strict_types=1);
require __DIR__ . '/../includes/bootstrap.php';

render_role_dashboard('accountant', 'Accounts dashboard', [], ['Invoices', 'Payments', 'Expenses', 'Financial reports']);
