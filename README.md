# MediCare HMS: Hospital Management System

PHP 8+ / MySQL / Bootstrap 5 hospital system with nine role-based dashboards.

## Build status
- [x] Phase 1: folder structure, configuration, database (47 tables) and demo data
- [ ] Phase 2: authentication, sessions, RBAC engine
- [ ] Phases 3 to 12: dashboards, modules, reports, testing, deployment

## Install (XAMPP)
1. Copy this folder to `C:\xampp\htdocs\hospital-management-system`.
2. Start **Apache** and **MySQL** in the XAMPP control panel.
3. Open phpMyAdmin > **Import** > choose `database/hospital_management_system.sql` > Go.
   (The file creates the `hospital_management_system` database itself.)
4. Check `config/database.php` (host, user, password) and `config/app.php` (`base_url`, timezone).

## Demo accounts (password for all: `Hospital@123`, change after first login)
| Role | Username |
|---|---|
| System Administrator | admin |
| Hospital Manager | manager |
| Doctor | dr.abel, dr.hana |
| Nurse | nurse.sara |
| Receptionist | reception |
| Pharmacist | pharmacist |
| Laboratory Technician | labtech |
| Accountant / Cashier | accountant |
| Patient | patient.kidus, patient.selam |

## Design notes
- Permissions are `module.action` slugs (e.g. `patients.view`) with six actions: view, create, edit, delete, approve, report.
- `user_permissions` holds per-user grants/revocations on top of role defaults.
- Admin and Manager have no `medical_records` permission by default (clinical data needs an explicit grant, and is audited).
- Patient rows are linked through `patients.user_id`; every patient query must filter by the session's patient ID.
- Lab results become visible to patients only when `laboratory_results.released_at` is set.
- `payments` is append-only and `invoices.is_locked` blocks edits after completion.
- Extra tables beyond the 38 requested: doctor_schedules, medical_record_history, nurse_patient_assignments, vital_signs, nursing_notes, laboratory_test_categories, service_charges, expenses, login_attempts.
