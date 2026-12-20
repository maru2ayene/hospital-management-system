<?php
/** Application-wide configuration. */
declare(strict_types=1);

return [
    'app_name'            => 'MediCare HMS',
    'base_url'            => '/hospital-management-system',   // folder name under htdocs
    'timezone'            => 'Africa/Addis_Ababa',
    'session_name'        => 'HMSSESSID',
    'session_lifetime'    => 1800,   // idle timeout (seconds)
    'max_login_attempts'  => 5,
    'lockout_minutes'     => 15,
    'remember_days'       => 14,
    'per_page'            => 15,
    'upload_max_bytes'    => 5 * 1024 * 1024,
    'upload_allowed_mime' => ['application/pdf', 'image/jpeg', 'image/png'],
    'debug'               => false,

    // role slug => dashboard path (relative to base_url)
    'dashboards' => [
        'admin'        => '/admin/dashboard.php',
        'manager'      => '/manager/dashboard.php',
        'doctor'       => '/doctor/dashboard.php',
        'nurse'        => '/nurse/dashboard.php',
        'receptionist' => '/receptionist/dashboard.php',
        'pharmacist'   => '/pharmacist/dashboard.php',
        'laboratory'   => '/laboratory/dashboard.php',
        'accountant'   => '/accountant/dashboard.php',
        'patient'      => '/patient/dashboard.php',
    ],
];
