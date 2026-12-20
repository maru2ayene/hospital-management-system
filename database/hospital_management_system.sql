-- ============================================================
-- Hospital Management System - database schema
-- Import via phpMyAdmin (Import tab) or: mysql -u root < hospital_management_system.sql
-- ============================================================
CREATE DATABASE IF NOT EXISTS hospital_management_system CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE hospital_management_system;
SET FOREIGN_KEY_CHECKS = 0;
SET NAMES utf8mb4;

-- ---------- ACCESS CONTROL ----------
CREATE TABLE roles (
  id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(60) NOT NULL UNIQUE,
  slug VARCHAR(30) NOT NULL UNIQUE,
  description VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE permissions (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  module VARCHAR(50) NOT NULL,
  action ENUM('view','create','edit','delete','approve','report') NOT NULL,
  slug VARCHAR(80) NOT NULL UNIQUE,           -- e.g. patients.view
  description VARCHAR(255) NULL,
  UNIQUE KEY uq_module_action (module, action)
) ENGINE=InnoDB;

CREATE TABLE role_permissions (
  role_id TINYINT UNSIGNED NOT NULL,
  permission_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (role_id, permission_id),
  FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE,
  FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE users (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_code VARCHAR(20) NOT NULL UNIQUE,       -- unique user ID shown to humans
  username VARCHAR(50) NOT NULL UNIQUE,
  email VARCHAR(120) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(120) NOT NULL,
  phone VARCHAR(30) NULL,
  role_id TINYINT UNSIGNED NOT NULL,
  status ENUM('active','inactive','pending','suspended') NOT NULL DEFAULT 'pending',
  is_online TINYINT(1) NOT NULL DEFAULT 0,
  must_change_password TINYINT(1) NOT NULL DEFAULT 0,
  failed_attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
  locked_until DATETIME NULL,
  last_login_at DATETIME NULL,
  last_login_ip VARCHAR(45) NULL,
  last_activity_at DATETIME NULL,
  remember_selector CHAR(24) NULL,
  remember_token_hash CHAR(64) NULL,
  remember_expires DATETIME NULL,
  reset_token_hash CHAR(64) NULL,
  reset_expires DATETIME NULL,
  created_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_users_role (role_id), KEY idx_users_status (status), KEY idx_users_remember (remember_selector),
  FOREIGN KEY (role_id) REFERENCES roles(id)
) ENGINE=InnoDB;

CREATE TABLE user_permissions (          -- per-user overrides (grant=1 / revoke=0)
  user_id INT UNSIGNED NOT NULL,
  permission_id INT UNSIGNED NOT NULL,
  is_granted TINYINT(1) NOT NULL DEFAULT 1,
  granted_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, permission_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- ORGANISATION ----------
CREATE TABLE departments (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL UNIQUE,
  description VARCHAR(255) NULL,
  head_doctor_id INT UNSIGNED NULL,
  status ENUM('active','inactive') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE employees (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  employee_code VARCHAR(20) NOT NULL UNIQUE,
  user_id INT UNSIGNED NULL UNIQUE,
  department_id INT UNSIGNED NULL,
  job_title VARCHAR(80) NOT NULL,
  hire_date DATE NULL,
  salary DECIMAL(12,2) NULL,
  gender ENUM('male','female','other') NULL,
  date_of_birth DATE NULL,
  address VARCHAR(255) NULL,
  status ENUM('active','on_leave','terminated') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE doctors (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  doctor_code VARCHAR(20) NOT NULL UNIQUE,
  user_id INT UNSIGNED NOT NULL UNIQUE,
  department_id INT UNSIGNED NOT NULL,
  specialization VARCHAR(100) NOT NULL,
  license_number VARCHAR(60) NOT NULL UNIQUE,
  qualification VARCHAR(150) NULL,
  experience_years TINYINT UNSIGNED DEFAULT 0,
  consultation_fee DECIMAL(10,2) NOT NULL DEFAULT 0,
  is_available TINYINT(1) NOT NULL DEFAULT 1,
  bio TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (department_id) REFERENCES departments(id)
) ENGINE=InnoDB;
ALTER TABLE departments ADD CONSTRAINT fk_dept_head FOREIGN KEY (head_doctor_id) REFERENCES doctors(id) ON DELETE SET NULL;

CREATE TABLE doctor_schedules (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  doctor_id INT UNSIGNED NOT NULL,
  day_of_week TINYINT UNSIGNED NOT NULL,        -- 1=Mon ... 7=Sun
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  slot_minutes TINYINT UNSIGNED NOT NULL DEFAULT 30,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uq_doc_day_start (doctor_id, day_of_week, start_time),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE nurses (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nurse_code VARCHAR(20) NOT NULL UNIQUE,
  user_id INT UNSIGNED NOT NULL UNIQUE,
  department_id INT UNSIGNED NULL,
  license_number VARCHAR(60) NULL UNIQUE,
  shift ENUM('morning','evening','night') NOT NULL DEFAULT 'morning',
  qualification VARCHAR(150) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE attendance (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  work_date DATE NOT NULL,
  check_in TIME NULL, check_out TIME NULL,
  status ENUM('present','absent','late','leave') NOT NULL DEFAULT 'present',
  notes VARCHAR(255) NULL,
  UNIQUE KEY uq_att (user_id, work_date),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- PATIENTS ----------
CREATE TABLE patients (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  patient_code VARCHAR(20) NOT NULL UNIQUE,      -- generated unique patient ID
  user_id INT UNSIGNED NULL UNIQUE,              -- portal account (ownership key)
  first_name VARCHAR(60) NOT NULL,
  last_name VARCHAR(60) NOT NULL,
  gender ENUM('male','female','other') NOT NULL,
  date_of_birth DATE NOT NULL,
  blood_group ENUM('A+','A-','B+','B-','AB+','AB-','O+','O-') NULL,
  phone VARCHAR(30) NOT NULL,
  email VARCHAR(120) NULL,
  address VARCHAR(255) NULL,
  national_id VARCHAR(40) NULL UNIQUE,
  allergies TEXT NULL,
  chronic_conditions TEXT NULL,
  emergency_name VARCHAR(100) NULL,
  emergency_phone VARCHAR(30) NULL,
  emergency_relation VARCHAR(50) NULL,
  registered_by INT UNSIGNED NULL,
  status ENUM('active','inactive','deceased') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_patient_name (last_name, first_name), KEY idx_patient_phone (phone),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (registered_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE appointments (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  appointment_code VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  department_id INT UNSIGNED NOT NULL,
  appointment_date DATE NOT NULL,
  appointment_time TIME NOT NULL,
  reason VARCHAR(255) NULL,
  status ENUM('pending','approved','completed','cancelled') NOT NULL DEFAULT 'pending',
  checked_in_at DATETIME NULL,
  checked_out_at DATETIME NULL,
  cancel_reason VARCHAR(255) NULL,
  booked_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_doctor_slot (doctor_id, appointment_date, appointment_time),
  KEY idx_appt_patient (patient_id), KEY idx_appt_date (appointment_date),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id),
  FOREIGN KEY (department_id) REFERENCES departments(id),
  FOREIGN KEY (booked_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------- CLINICAL ----------
CREATE TABLE medical_records (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  record_code VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,               -- responsible doctor
  appointment_id INT UNSIGNED NULL,
  symptoms TEXT NULL,
  examination_notes TEXT NULL,
  clinical_notes TEXT NULL,
  is_released TINYINT(1) NOT NULL DEFAULT 0,     -- patient sees only when released
  released_at DATETIME NULL,
  updated_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_mr_patient (patient_id),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id),
  FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE diagnoses (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  medical_record_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  icd_code VARCHAR(20) NULL,
  diagnosis VARCHAR(255) NOT NULL,
  severity ENUM('mild','moderate','severe','critical') NULL,
  notes TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id)
) ENGINE=InnoDB;

CREATE TABLE treatment_plans (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  medical_record_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  plan TEXT NOT NULL,
  instructions TEXT NULL,
  start_date DATE NULL, end_date DATE NULL,
  status ENUM('active','completed','cancelled') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id) ON DELETE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(id)
) ENGINE=InnoDB;

CREATE TABLE medical_record_history (      -- update history for every record change
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  medical_record_id INT UNSIGNED NOT NULL,
  changed_by INT UNSIGNED NOT NULL,
  field_name VARCHAR(60) NOT NULL,
  old_value TEXT NULL, new_value TEXT NULL,
  changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id) ON DELETE CASCADE,
  FOREIGN KEY (changed_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE nurse_patient_assignments (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nurse_id INT UNSIGNED NOT NULL,
  patient_id INT UNSIGNED NOT NULL,
  assigned_by INT UNSIGNED NULL,
  assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  released_at DATETIME NULL,
  FOREIGN KEY (nurse_id) REFERENCES nurses(id) ON DELETE CASCADE,
  FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE vital_signs (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  patient_id INT UNSIGNED NOT NULL,
  recorded_by INT UNSIGNED NOT NULL,
  temperature_c DECIMAL(4,1) NULL, pulse_bpm SMALLINT NULL,
  bp_systolic SMALLINT NULL, bp_diastolic SMALLINT NULL,
  respiratory_rate SMALLINT NULL, spo2 TINYINT NULL,
  weight_kg DECIMAL(5,1) NULL, height_cm DECIMAL(5,1) NULL,
  recorded_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE,
  FOREIGN KEY (recorded_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE nursing_notes (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  patient_id INT UNSIGNED NOT NULL,
  nurse_id INT UNSIGNED NOT NULL,
  note_type ENUM('observation','care_plan','medication_administration','handover') NOT NULL DEFAULT 'observation',
  note TEXT NOT NULL,
  prescription_item_id INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE,
  FOREIGN KEY (nurse_id) REFERENCES nurses(id)
) ENGINE=InnoDB;

-- ---------- PHARMACY ----------
CREATE TABLE medicine_categories (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL UNIQUE,
  description VARCHAR(255) NULL
) ENGINE=InnoDB;

CREATE TABLE suppliers (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL UNIQUE,
  contact_person VARCHAR(100) NULL, phone VARCHAR(30) NULL, email VARCHAR(120) NULL, address VARCHAR(255) NULL,
  status ENUM('active','inactive') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE medicines (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  medicine_code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  category_id INT UNSIGNED NOT NULL,
  manufacturer VARCHAR(120) NULL,
  description TEXT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  reorder_level INT UNSIGNED NOT NULL DEFAULT 20,
  status ENUM('active','discontinued') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_med_name (name),
  FOREIGN KEY (category_id) REFERENCES medicine_categories(id)
) ENGINE=InnoDB;

CREATE TABLE medicine_purchases (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  purchase_code VARCHAR(20) NOT NULL UNIQUE,
  supplier_id INT UNSIGNED NOT NULL,
  medicine_id INT UNSIGNED NOT NULL,
  batch_number VARCHAR(40) NOT NULL,
  quantity INT UNSIGNED NOT NULL,
  unit_cost DECIMAL(10,2) NOT NULL,
  expiry_date DATE NOT NULL,
  purchase_date DATE NOT NULL,
  received_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id),
  FOREIGN KEY (medicine_id) REFERENCES medicines(id),
  FOREIGN KEY (received_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE medicine_stock (            -- one row per batch
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  medicine_id INT UNSIGNED NOT NULL,
  supplier_id INT UNSIGNED NULL,
  purchase_id INT UNSIGNED NULL,
  batch_number VARCHAR(40) NOT NULL,
  quantity INT UNSIGNED NOT NULL DEFAULT 0,
  expiry_date DATE NOT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_batch (medicine_id, batch_number),
  KEY idx_stock_expiry (expiry_date),
  FOREIGN KEY (medicine_id) REFERENCES medicines(id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL,
  FOREIGN KEY (purchase_id) REFERENCES medicine_purchases(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE prescriptions (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  prescription_code VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  medical_record_id INT UNSIGNED NULL,
  status ENUM('pending','approved','dispensed','cancelled') NOT NULL DEFAULT 'pending',
  notes TEXT NULL,
  dispensed_by INT UNSIGNED NULL,
  dispensed_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_rx_patient (patient_id),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id),
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id) ON DELETE SET NULL,
  FOREIGN KEY (dispensed_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE prescription_items (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  prescription_id INT UNSIGNED NOT NULL,
  medicine_id INT UNSIGNED NOT NULL,
  dosage VARCHAR(80) NOT NULL,
  frequency VARCHAR(80) NOT NULL,
  duration_days SMALLINT UNSIGNED NOT NULL,
  quantity INT UNSIGNED NOT NULL,
  instructions VARCHAR(255) NULL,
  dispensed_quantity INT UNSIGNED NOT NULL DEFAULT 0,
  FOREIGN KEY (prescription_id) REFERENCES prescriptions(id) ON DELETE CASCADE,
  FOREIGN KEY (medicine_id) REFERENCES medicines(id)
) ENGINE=InnoDB;
ALTER TABLE nursing_notes ADD CONSTRAINT fk_nn_rxitem FOREIGN KEY (prescription_item_id) REFERENCES prescription_items(id) ON DELETE SET NULL;

-- ---------- LABORATORY ----------
CREATE TABLE laboratory_test_categories (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL UNIQUE,
  description VARCHAR(255) NULL
) ENGINE=InnoDB;

CREATE TABLE laboratory_tests (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  test_code VARCHAR(20) NOT NULL UNIQUE,
  category_id INT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  sample_type VARCHAR(50) NULL,
  reference_range VARCHAR(150) NULL,
  unit VARCHAR(30) NULL,
  price DECIMAL(10,2) NOT NULL,
  status ENUM('active','inactive') NOT NULL DEFAULT 'active',
  FOREIGN KEY (category_id) REFERENCES laboratory_test_categories(id)
) ENGINE=InnoDB;

CREATE TABLE laboratory_requests (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_code VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  test_id INT UNSIGNED NOT NULL,
  medical_record_id INT UNSIGNED NULL,
  priority ENUM('routine','urgent','stat') NOT NULL DEFAULT 'routine',
  clinical_info VARCHAR(255) NULL,
  status ENUM('requested','sample_collected','processing','completed','verified','released','cancelled') NOT NULL DEFAULT 'requested',
  assigned_to INT UNSIGNED NULL,
  sample_collected_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_lr_patient (patient_id), KEY idx_lr_status (status),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id),
  FOREIGN KEY (test_id) REFERENCES laboratory_tests(id),
  FOREIGN KEY (medical_record_id) REFERENCES medical_records(id) ON DELETE SET NULL,
  FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE laboratory_results (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_id INT UNSIGNED NOT NULL UNIQUE,
  result_value TEXT NOT NULL,
  result_unit VARCHAR(30) NULL,
  interpretation ENUM('normal','abnormal','critical') NULL,
  remarks TEXT NULL,
  report_file VARCHAR(255) NULL,
  recorded_by INT UNSIGNED NOT NULL,
  verified_by INT UNSIGNED NULL, verified_at DATETIME NULL,
  released_by INT UNSIGNED NULL, released_at DATETIME NULL,    -- patients see only after release
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (request_id) REFERENCES laboratory_requests(id) ON DELETE CASCADE,
  FOREIGN KEY (recorded_by) REFERENCES users(id),
  FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (released_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------- ROOMS, BEDS, ADMISSIONS ----------
CREATE TABLE rooms (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  room_number VARCHAR(20) NOT NULL UNIQUE,
  department_id INT UNSIGNED NULL,
  room_type ENUM('general','private','semi_private','icu','emergency','operating') NOT NULL DEFAULT 'general',
  floor TINYINT NULL,
  daily_rate DECIMAL(10,2) NOT NULL DEFAULT 0,
  status ENUM('active','maintenance','closed') NOT NULL DEFAULT 'active',
  FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE beds (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  room_id INT UNSIGNED NOT NULL,
  bed_number VARCHAR(20) NOT NULL,
  status ENUM('available','occupied','maintenance','reserved') NOT NULL DEFAULT 'available',
  UNIQUE KEY uq_room_bed (room_id, bed_number),
  FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE admissions (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  admission_code VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  doctor_id INT UNSIGNED NOT NULL,
  bed_id INT UNSIGNED NOT NULL,
  admitted_at DATETIME NOT NULL,
  reason VARCHAR(255) NULL,
  status ENUM('admitted','discharged') NOT NULL DEFAULT 'admitted',
  admitted_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_adm_patient (patient_id), KEY idx_adm_status (status),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(id),
  FOREIGN KEY (bed_id) REFERENCES beds(id),
  FOREIGN KEY (admitted_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE discharges (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  admission_id INT UNSIGNED NOT NULL UNIQUE,
  discharged_at DATETIME NOT NULL,
  discharge_summary TEXT NULL,
  follow_up_instructions TEXT NULL,
  discharged_by INT UNSIGNED NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (admission_id) REFERENCES admissions(id),
  FOREIGN KEY (discharged_by) REFERENCES users(id)
) ENGINE=InnoDB;

-- ---------- FINANCE ----------
CREATE TABLE service_charges (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  service_code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  category ENUM('consultation','laboratory','medicine','room','procedure','other') NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  status ENUM('active','inactive') NOT NULL DEFAULT 'active'
) ENGINE=InnoDB;

CREATE TABLE invoices (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  invoice_number VARCHAR(20) NOT NULL UNIQUE,
  patient_id INT UNSIGNED NOT NULL,
  appointment_id INT UNSIGNED NULL,
  admission_id INT UNSIGNED NULL,
  subtotal DECIMAL(12,2) NOT NULL DEFAULT 0,
  discount DECIMAL(12,2) NOT NULL DEFAULT 0,
  tax DECIMAL(12,2) NOT NULL DEFAULT 0,
  total DECIMAL(12,2) NOT NULL DEFAULT 0,
  amount_paid DECIMAL(12,2) NOT NULL DEFAULT 0,
  status ENUM('unpaid','partially_paid','paid','refunded') NOT NULL DEFAULT 'unpaid',
  issued_by INT UNSIGNED NOT NULL,
  issue_date DATE NOT NULL,
  due_date DATE NULL,
  is_locked TINYINT(1) NOT NULL DEFAULT 0,       -- completed transactions cannot be edited
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_inv_patient (patient_id), KEY idx_inv_status (status),
  FOREIGN KEY (patient_id) REFERENCES patients(id),
  FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE SET NULL,
  FOREIGN KEY (admission_id) REFERENCES admissions(id) ON DELETE SET NULL,
  FOREIGN KEY (issued_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE invoice_items (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  invoice_id INT UNSIGNED NOT NULL,
  item_type ENUM('consultation','laboratory','medicine','room','procedure','other') NOT NULL,
  description VARCHAR(255) NOT NULL,
  reference_id INT UNSIGNED NULL,
  quantity INT UNSIGNED NOT NULL DEFAULT 1,
  unit_price DECIMAL(10,2) NOT NULL,
  line_total DECIMAL(12,2) NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE payments (                  -- append-only: never updated or deleted by the app
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  receipt_number VARCHAR(20) NOT NULL UNIQUE,
  invoice_id INT UNSIGNED NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  method ENUM('cash','bank_transfer','card','mobile_payment') NOT NULL,
  transaction_ref VARCHAR(60) NULL,
  received_by INT UNSIGNED NOT NULL,
  paid_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_pay_date (paid_at),
  FOREIGN KEY (invoice_id) REFERENCES invoices(id),
  FOREIGN KEY (received_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE refunds (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  refund_code VARCHAR(20) NOT NULL UNIQUE,
  payment_id INT UNSIGNED NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  reason VARCHAR(255) NOT NULL,
  status ENUM('requested','approved','rejected','processed') NOT NULL DEFAULT 'requested',
  requested_by INT UNSIGNED NOT NULL,
  approved_by INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  processed_at DATETIME NULL,
  FOREIGN KEY (payment_id) REFERENCES payments(id),
  FOREIGN KEY (requested_by) REFERENCES users(id),
  FOREIGN KEY (approved_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE expenses (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category VARCHAR(60) NOT NULL,
  description VARCHAR(255) NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  expense_date DATE NOT NULL,
  recorded_by INT UNSIGNED NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (recorded_by) REFERENCES users(id)
) ENGINE=InnoDB;

-- ---------- INVENTORY, NOTIFICATIONS, LOGS, SETTINGS ----------
CREATE TABLE inventory (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  item_code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  category VARCHAR(60) NOT NULL,
  quantity INT NOT NULL DEFAULT 0,
  reorder_level INT NOT NULL DEFAULT 10,
  unit VARCHAR(20) NULL,
  location VARCHAR(80) NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE notifications (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,           -- delivered only to this user
  type VARCHAR(40) NOT NULL,
  title VARCHAR(150) NOT NULL,
  message VARCHAR(500) NOT NULL,
  related_table VARCHAR(40) NULL,
  related_id INT UNSIGNED NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  KEY idx_notif_user (user_id, is_read),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_activity_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  role_slug VARCHAR(30) NOT NULL,
  activity_name VARCHAR(80) NOT NULL,
  description VARCHAR(500) NULL,
  related_table VARCHAR(40) NULL,
  related_id INT UNSIGNED NULL,
  status ENUM('success','failure') NOT NULL DEFAULT 'success',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  KEY idx_ual_user (user_id, created_at),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE audit_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NULL,
  username VARCHAR(50) NULL,
  role_slug VARCHAR(30) NULL,
  action VARCHAR(80) NOT NULL,
  record_table VARCHAR(40) NULL,
  record_id INT UNSIGNED NULL,
  old_values JSON NULL, new_values JSON NULL,
  ip_address VARCHAR(45) NULL,
  user_agent VARCHAR(255) NULL,
  status ENUM('success','failure') NOT NULL DEFAULT 'success',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  KEY idx_audit_user (user_id), KEY idx_audit_date (created_at),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE login_attempts (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  identifier VARCHAR(120) NOT NULL,
  ip_address VARCHAR(45) NOT NULL,
  was_successful TINYINT(1) NOT NULL DEFAULT 0,
  attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  KEY idx_la (identifier, attempted_at), KEY idx_la_ip (ip_address, attempted_at)
) ENGINE=InnoDB;

CREATE TABLE system_settings (
  setting_key VARCHAR(60) PRIMARY KEY,
  setting_value TEXT NULL,
  description VARCHAR(255) NULL,
  updated_by INT UNSIGNED NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;


-- ===== SEED: roles =====
INSERT INTO roles (name,slug,description) VALUES
('System Administrator','admin','Full system administration (no automatic clinical access)'),
('Hospital Manager','manager','Operational and financial oversight'),
('Doctor','doctor','Clinical care and prescribing'),
('Nurse','nurse','Nursing care and monitoring'),
('Receptionist','receptionist','Registration, appointments and admissions desk'),
('Pharmacist','pharmacist','Pharmacy and dispensing'),
('Laboratory Technician','laboratory','Laboratory processing and results'),
('Accountant / Cashier','accountant','Billing, payments and financial reports'),
('Patient','patient','Patient portal (own records only)');

-- ===== SEED: permissions (module x action) =====
INSERT INTO permissions (module,action,slug,description) VALUES
('dashboard','view','dashboard.view','View dashboard'),
('dashboard','create','dashboard.create','Create dashboard'),
('dashboard','edit','dashboard.edit','Edit dashboard'),
('dashboard','delete','dashboard.delete','Delete dashboard'),
('dashboard','approve','dashboard.approve','Approve dashboard'),
('dashboard','report','dashboard.report','Report dashboard'),
('users','view','users.view','View users'),
('users','create','users.create','Create users'),
('users','edit','users.edit','Edit users'),
('users','delete','users.delete','Delete users'),
('users','approve','users.approve','Approve users'),
('users','report','users.report','Report users'),
('roles','view','roles.view','View roles'),
('roles','create','roles.create','Create roles'),
('roles','edit','roles.edit','Edit roles'),
('roles','delete','roles.delete','Delete roles'),
('roles','approve','roles.approve','Approve roles'),
('roles','report','roles.report','Report roles'),
('permissions','view','permissions.view','View permissions'),
('permissions','create','permissions.create','Create permissions'),
('permissions','edit','permissions.edit','Edit permissions'),
('permissions','delete','permissions.delete','Delete permissions'),
('permissions','approve','permissions.approve','Approve permissions'),
('permissions','report','permissions.report','Report permissions'),
('patients','view','patients.view','View patients'),
('patients','create','patients.create','Create patients'),
('patients','edit','patients.edit','Edit patients'),
('patients','delete','patients.delete','Delete patients'),
('patients','approve','patients.approve','Approve patients'),
('patients','report','patients.report','Report patients'),
('doctors','view','doctors.view','View doctors'),
('doctors','create','doctors.create','Create doctors'),
('doctors','edit','doctors.edit','Edit doctors'),
('doctors','delete','doctors.delete','Delete doctors'),
('doctors','approve','doctors.approve','Approve doctors'),
('doctors','report','doctors.report','Report doctors'),
('nurses','view','nurses.view','View nurses'),
('nurses','create','nurses.create','Create nurses'),
('nurses','edit','nurses.edit','Edit nurses'),
('nurses','delete','nurses.delete','Delete nurses'),
('nurses','approve','nurses.approve','Approve nurses'),
('nurses','report','nurses.report','Report nurses'),
('employees','view','employees.view','View employees'),
('employees','create','employees.create','Create employees'),
('employees','edit','employees.edit','Edit employees'),
('employees','delete','employees.delete','Delete employees'),
('employees','approve','employees.approve','Approve employees'),
('employees','report','employees.report','Report employees'),
('departments','view','departments.view','View departments'),
('departments','create','departments.create','Create departments'),
('departments','edit','departments.edit','Edit departments'),
('departments','delete','departments.delete','Delete departments'),
('departments','approve','departments.approve','Approve departments'),
('departments','report','departments.report','Report departments'),
('appointments','view','appointments.view','View appointments'),
('appointments','create','appointments.create','Create appointments'),
('appointments','edit','appointments.edit','Edit appointments'),
('appointments','delete','appointments.delete','Delete appointments'),
('appointments','approve','appointments.approve','Approve appointments'),
('appointments','report','appointments.report','Report appointments'),
('medical_records','view','medical_records.view','View medical records'),
('medical_records','create','medical_records.create','Create medical records'),
('medical_records','edit','medical_records.edit','Edit medical records'),
('medical_records','delete','medical_records.delete','Delete medical records'),
('medical_records','approve','medical_records.approve','Approve medical records'),
('medical_records','report','medical_records.report','Report medical records'),
('diagnoses','view','diagnoses.view','View diagnoses'),
('diagnoses','create','diagnoses.create','Create diagnoses'),
('diagnoses','edit','diagnoses.edit','Edit diagnoses'),
('diagnoses','delete','diagnoses.delete','Delete diagnoses'),
('diagnoses','approve','diagnoses.approve','Approve diagnoses'),
('diagnoses','report','diagnoses.report','Report diagnoses'),
('treatment_plans','view','treatment_plans.view','View treatment plans'),
('treatment_plans','create','treatment_plans.create','Create treatment plans'),
('treatment_plans','edit','treatment_plans.edit','Edit treatment plans'),
('treatment_plans','delete','treatment_plans.delete','Delete treatment plans'),
('treatment_plans','approve','treatment_plans.approve','Approve treatment plans'),
('treatment_plans','report','treatment_plans.report','Report treatment plans'),
('prescriptions','view','prescriptions.view','View prescriptions'),
('prescriptions','create','prescriptions.create','Create prescriptions'),
('prescriptions','edit','prescriptions.edit','Edit prescriptions'),
('prescriptions','delete','prescriptions.delete','Delete prescriptions'),
('prescriptions','approve','prescriptions.approve','Approve prescriptions'),
('prescriptions','report','prescriptions.report','Report prescriptions'),
('vital_signs','view','vital_signs.view','View vital signs'),
('vital_signs','create','vital_signs.create','Create vital signs'),
('vital_signs','edit','vital_signs.edit','Edit vital signs'),
('vital_signs','delete','vital_signs.delete','Delete vital signs'),
('vital_signs','approve','vital_signs.approve','Approve vital signs'),
('vital_signs','report','vital_signs.report','Report vital signs'),
('nursing_notes','view','nursing_notes.view','View nursing notes'),
('nursing_notes','create','nursing_notes.create','Create nursing notes'),
('nursing_notes','edit','nursing_notes.edit','Edit nursing notes'),
('nursing_notes','delete','nursing_notes.delete','Delete nursing notes'),
('nursing_notes','approve','nursing_notes.approve','Approve nursing notes'),
('nursing_notes','report','nursing_notes.report','Report nursing notes'),
('laboratory_requests','view','laboratory_requests.view','View laboratory requests'),
('laboratory_requests','create','laboratory_requests.create','Create laboratory requests'),
('laboratory_requests','edit','laboratory_requests.edit','Edit laboratory requests'),
('laboratory_requests','delete','laboratory_requests.delete','Delete laboratory requests'),
('laboratory_requests','approve','laboratory_requests.approve','Approve laboratory requests'),
('laboratory_requests','report','laboratory_requests.report','Report laboratory requests'),
('laboratory_results','view','laboratory_results.view','View laboratory results'),
('laboratory_results','create','laboratory_results.create','Create laboratory results'),
('laboratory_results','edit','laboratory_results.edit','Edit laboratory results'),
('laboratory_results','delete','laboratory_results.delete','Delete laboratory results'),
('laboratory_results','approve','laboratory_results.approve','Approve laboratory results'),
('laboratory_results','report','laboratory_results.report','Report laboratory results'),
('laboratory_tests','view','laboratory_tests.view','View laboratory tests'),
('laboratory_tests','create','laboratory_tests.create','Create laboratory tests'),
('laboratory_tests','edit','laboratory_tests.edit','Edit laboratory tests'),
('laboratory_tests','delete','laboratory_tests.delete','Delete laboratory tests'),
('laboratory_tests','approve','laboratory_tests.approve','Approve laboratory tests'),
('laboratory_tests','report','laboratory_tests.report','Report laboratory tests'),
('medicines','view','medicines.view','View medicines'),
('medicines','create','medicines.create','Create medicines'),
('medicines','edit','medicines.edit','Edit medicines'),
('medicines','delete','medicines.delete','Delete medicines'),
('medicines','approve','medicines.approve','Approve medicines'),
('medicines','report','medicines.report','Report medicines'),
('medicine_stock','view','medicine_stock.view','View medicine stock'),
('medicine_stock','create','medicine_stock.create','Create medicine stock'),
('medicine_stock','edit','medicine_stock.edit','Edit medicine stock'),
('medicine_stock','delete','medicine_stock.delete','Delete medicine stock'),
('medicine_stock','approve','medicine_stock.approve','Approve medicine stock'),
('medicine_stock','report','medicine_stock.report','Report medicine stock'),
('suppliers','view','suppliers.view','View suppliers'),
('suppliers','create','suppliers.create','Create suppliers'),
('suppliers','edit','suppliers.edit','Edit suppliers'),
('suppliers','delete','suppliers.delete','Delete suppliers'),
('suppliers','approve','suppliers.approve','Approve suppliers'),
('suppliers','report','suppliers.report','Report suppliers'),
('purchases','view','purchases.view','View purchases'),
('purchases','create','purchases.create','Create purchases'),
('purchases','edit','purchases.edit','Edit purchases'),
('purchases','delete','purchases.delete','Delete purchases'),
('purchases','approve','purchases.approve','Approve purchases'),
('purchases','report','purchases.report','Report purchases'),
('rooms','view','rooms.view','View rooms'),
('rooms','create','rooms.create','Create rooms'),
('rooms','edit','rooms.edit','Edit rooms'),
('rooms','delete','rooms.delete','Delete rooms'),
('rooms','approve','rooms.approve','Approve rooms'),
('rooms','report','rooms.report','Report rooms'),
('beds','view','beds.view','View beds'),
('beds','create','beds.create','Create beds'),
('beds','edit','beds.edit','Edit beds'),
('beds','delete','beds.delete','Delete beds'),
('beds','approve','beds.approve','Approve beds'),
('beds','report','beds.report','Report beds'),
('admissions','view','admissions.view','View admissions'),
('admissions','create','admissions.create','Create admissions'),
('admissions','edit','admissions.edit','Edit admissions'),
('admissions','delete','admissions.delete','Delete admissions'),
('admissions','approve','admissions.approve','Approve admissions'),
('admissions','report','admissions.report','Report admissions'),
('invoices','view','invoices.view','View invoices'),
('invoices','create','invoices.create','Create invoices'),
('invoices','edit','invoices.edit','Edit invoices'),
('invoices','delete','invoices.delete','Delete invoices'),
('invoices','approve','invoices.approve','Approve invoices'),
('invoices','report','invoices.report','Report invoices'),
('payments','view','payments.view','View payments'),
('payments','create','payments.create','Create payments'),
('payments','edit','payments.edit','Edit payments'),
('payments','delete','payments.delete','Delete payments'),
('payments','approve','payments.approve','Approve payments'),
('payments','report','payments.report','Report payments'),
('refunds','view','refunds.view','View refunds'),
('refunds','create','refunds.create','Create refunds'),
('refunds','edit','refunds.edit','Edit refunds'),
('refunds','delete','refunds.delete','Delete refunds'),
('refunds','approve','refunds.approve','Approve refunds'),
('refunds','report','refunds.report','Report refunds'),
('inventory','view','inventory.view','View inventory'),
('inventory','create','inventory.create','Create inventory'),
('inventory','edit','inventory.edit','Edit inventory'),
('inventory','delete','inventory.delete','Delete inventory'),
('inventory','approve','inventory.approve','Approve inventory'),
('inventory','report','inventory.report','Report inventory'),
('notifications','view','notifications.view','View notifications'),
('notifications','create','notifications.create','Create notifications'),
('notifications','edit','notifications.edit','Edit notifications'),
('notifications','delete','notifications.delete','Delete notifications'),
('notifications','approve','notifications.approve','Approve notifications'),
('notifications','report','notifications.report','Report notifications'),
('audit_logs','view','audit_logs.view','View audit logs'),
('audit_logs','create','audit_logs.create','Create audit logs'),
('audit_logs','edit','audit_logs.edit','Edit audit logs'),
('audit_logs','delete','audit_logs.delete','Delete audit logs'),
('audit_logs','approve','audit_logs.approve','Approve audit logs'),
('audit_logs','report','audit_logs.report','Report audit logs'),
('activity_logs','view','activity_logs.view','View activity logs'),
('activity_logs','create','activity_logs.create','Create activity logs'),
('activity_logs','edit','activity_logs.edit','Edit activity logs'),
('activity_logs','delete','activity_logs.delete','Delete activity logs'),
('activity_logs','approve','activity_logs.approve','Approve activity logs'),
('activity_logs','report','activity_logs.report','Report activity logs'),
('settings','view','settings.view','View settings'),
('settings','create','settings.create','Create settings'),
('settings','edit','settings.edit','Edit settings'),
('settings','delete','settings.delete','Delete settings'),
('settings','approve','settings.approve','Approve settings'),
('settings','report','settings.report','Report settings'),
('backup','view','backup.view','View backup'),
('backup','create','backup.create','Create backup'),
('backup','edit','backup.edit','Edit backup'),
('backup','delete','backup.delete','Delete backup'),
('backup','approve','backup.approve','Approve backup'),
('backup','report','backup.report','Report backup'),
('reports','view','reports.view','View reports'),
('reports','create','reports.create','Create reports'),
('reports','edit','reports.edit','Edit reports'),
('reports','delete','reports.delete','Delete reports'),
('reports','approve','reports.approve','Approve reports'),
('reports','report','reports.report','Report reports');

-- ===== SEED: role_permissions (least privilege; patient rows are further restricted to own data in code) =====
INSERT INTO role_permissions (role_id,permission_id) VALUES
(1,1),(1,7),(1,8),(1,9),(1,10),(1,11),(1,12),(1,13),(1,14),(1,15),(1,16),(1,17),(1,18),(1,19),(1,20),(1,21),(1,22),(1,23),(1,24),(1,25),(1,26),(1,27),(1,30),(1,31),(1,32),(1,33),(1,34),(1,35),(1,36),(1,37),(1,38),(1,39),(1,40),(1,41),(1,42),(1,43),(1,44),(1,45),(1,46),(1,47),(1,48),(1,49),(1,50),(1,51),(1,52),(1,53),(1,54),(1,55),(1,60),(1,139),(1,145),(1,181),(1,187),(1,192),(1,193),(1,198),(1,199),(1,201),(1,205),(1,206),(1,211),(1,216),(2,1),(2,25),(2,30),(2,31),(2,36),(2,37),(2,42),(2,43),(2,48),(2,49),(2,50),(2,51),(2,54),(2,55),(2,60),(2,139),(2,140),(2,141),(2,145),(2,146),(2,147),(2,175),(2,180),(2,121),(2,157),(2,162),(2,163),(2,168),(2,181),(2,211),(2,216),(3,1),(3,25),(3,55),(3,57),(3,61),(3,62),(3,63),(3,67),(3,68),(3,69),(3,73),(3,74),(3,75),(3,79),(3,80),(3,81),(3,97),(3,98),(3,103),(3,107),(3,109),(3,115),(3,151),(3,152),(3,153),(3,85),(3,91),(3,181),(3,211),(4,1),(4,25),(4,61),(4,73),(4,79),(4,85),(4,86),(4,87),(4,91),(4,92),(4,93),(4,145),(4,147),(4,151),(4,152),(4,153),(4,181),(5,1),(5,25),(5,26),(5,27),(5,31),(5,55),(5,56),(5,57),(5,145),(5,139),(5,151),(5,152),(5,181),(6,1),(6,25),(6,79),(6,81),(6,83),(6,115),(6,116),(6,117),(6,120),(6,121),(6,122),(6,123),(6,126),(6,127),(6,128),(6,129),(6,133),(6,134),(6,135),(6,138),(6,181),(6,211),(6,216),(7,1),(7,25),(7,97),(7,99),(7,103),(7,104),(7,105),(7,107),(7,109),(7,110),(7,111),(7,181),(7,211),(7,216),(8,1),(8,25),(8,157),(8,158),(8,159),(8,162),(8,163),(8,164),(8,168),(8,169),(8,170),(8,173),(8,181),(8,211),(8,216),(9,1),(9,25),(9,55),(9,56),(9,61),(9,79),(9,103),(9,157),(9,163),(9,151),(9,181);

-- ===== SEED: departments =====
INSERT INTO departments (name,description) VALUES
('Cardiology','Cardiology department'),
('Neurology','Neurology department'),
('Pediatrics','Pediatrics department'),
('Dentistry','Dentistry department'),
('Dermatology','Dermatology department'),
('Orthopedics','Orthopedics department'),
('Gynecology','Gynecology department'),
('Emergency','Emergency department'),
('General Medicine','General Medicine department'),
('Surgery','Surgery department'),
('Radiology','Radiology department');

-- ===== SEED: users  (demo password for ALL accounts: Hospital@123 -- change immediately) =====
INSERT INTO users (user_code,username,email,password_hash,full_name,phone,role_id,status,must_change_password) VALUES
('USR-0001','admin','admin@hospital.test','$2b$12$.U7FjaY0LcUb9sBXS3uYw.PHjMVZ8svT3y12hlW59jvpNDx5YeC4a','System Administrator','+251900000001',1,'active',0),
('USR-0002','manager','manager@hospital.test','$2b$12$FQdKd1qg9fS0sQnXX/ochu/LER7UGf2zGgoj99PCgWfFxyyRo2jRG','Meron Alemu','+251900000002',2,'active',0),
('USR-0003','dr.abel','abel@hospital.test','$2b$12$ZMZo2JYfh.wtuqt52dVdye03fQLNq1Qwtzaury0SvoYn25Lm7KF1.','Dr. Abel Tesfaye','+251900000003',3,'active',0),
('USR-0004','dr.hana','hana@hospital.test','$2b$12$o029Wjt8fN4NQjGqOt9x0e56XT1ysZpmFFn/7RTFKNLc08xsw/3/a','Dr. Hana Girma','+251900000004',3,'active',0),
('USR-0005','nurse.sara','sara@hospital.test','$2b$12$TR.V6vbJ92NuvgssXi/B/.KFjizWOlPcqExQsTOmaNu/S122KZLNS','Sara Bekele','+251900000005',4,'active',0),
('USR-0006','reception','reception@hospital.test','$2b$12$w1s8Lr31/CDHi.x4UKzLteUX3Q9zr.OmSZxqMy.PAhPmRqYC5SQjG','Liya Mulugeta','+251900000006',5,'active',0),
('USR-0007','pharmacist','pharmacy@hospital.test','$2b$12$lEcKy93vMRmPwSUHYFd6GuwMVJlpy29IXpa3yNIkaVYnpVLpnaGmi','Daniel Kebede','+251900000007',6,'active',0),
('USR-0008','labtech','lab@hospital.test','$2b$12$rBiS1mM98h7q7iurjY2Q2eaqwVcUhMisHoTLLSU3rWh87Ir7k.y4m','Rahel Tadesse','+251900000008',7,'active',0),
('USR-0009','accountant','finance@hospital.test','$2b$12$yGNNi3yi5aJbeE3zHpyUDuRst6bv6OoCo/rzpfQ7ExcSzmkG1o/.y','Yonas Haile','+251900000009',8,'active',0),
('USR-0010','patient.kidus','kidus@example.test','$2b$12$7ft22GHf.seaNtRvabEO8e3tAizly3rYVCSITvEOSpHcsPb7I0bsK','Kidus Mekonnen','+251911000010',9,'active',0),
('USR-0011','patient.selam','selam@example.test','$2b$12$Fld83zNLkMnVZo6cVNuOsendfnQ2PHeHQDisX3cLTOMx8hlrjdfN2','Selam Worku','+251911000011',9,'active',0);

-- ===== SEED: doctors, schedules, nurses, employees =====
INSERT INTO doctors (doctor_code,user_id,department_id,specialization,license_number,qualification,experience_years,consultation_fee,bio) VALUES
('DOC-0001',3,1,'Cardiologist','ETH-MD-1001','MD, Cardiology',12,50.00,'Interventional cardiology and heart failure care.'),
('DOC-0002',4,9,'General Practitioner','ETH-MD-1002','MD, Family Medicine',8,30.00,'Primary care and chronic disease management.');
UPDATE departments SET head_doctor_id=1 WHERE id=1;
INSERT INTO doctor_schedules (doctor_id,day_of_week,start_time,end_time,slot_minutes) VALUES
(1,1,'09:00','13:00',30),(1,3,'09:00','13:00',30),(1,5,'09:00','13:00',30),
(2,1,'08:00','16:00',30),(2,2,'08:00','16:00',30),(2,3,'08:00','16:00',30),(2,4,'08:00','16:00',30),(2,5,'08:00','16:00',30);
INSERT INTO nurses (nurse_code,user_id,department_id,license_number,shift,qualification) VALUES ('NUR-0001',5,9,'ETH-RN-2001','morning','BSc Nursing');
INSERT INTO employees (employee_code,user_id,department_id,job_title,hire_date,salary,gender) VALUES
('EMP-0001',1,NULL,'System Administrator','2022-01-10',1200.00,'male'),
('EMP-0002',2,NULL,'Hospital Manager','2021-05-03',1800.00,'female'),
('EMP-0003',6,NULL,'Receptionist','2023-02-14',600.00,'female'),
('EMP-0004',7,NULL,'Pharmacist','2022-09-01',900.00,'male'),
('EMP-0005',8,NULL,'Laboratory Technician','2022-11-20',850.00,'female'),
('EMP-0006',9,NULL,'Accountant','2021-08-16',950.00,'male');
INSERT INTO attendance (user_id,work_date,check_in,check_out,status) VALUES
(3,CURDATE(),'08:55','13:05','present'),(5,CURDATE(),'07:58',NULL,'present'),(6,CURDATE(),'08:10',NULL,'late');

-- ===== SEED: patients =====
INSERT INTO patients (patient_code,user_id,first_name,last_name,gender,date_of_birth,blood_group,phone,email,address,national_id,allergies,chronic_conditions,emergency_name,emergency_phone,emergency_relation,registered_by) VALUES
('PAT-000001',10,'Kidus','Mekonnen','male','1988-04-12','O+','+251911000010','kidus@example.test','Sample Street 12','NID-100001','Penicillin','Hypertension','Ruth Mekonnen','+251911000099','Spouse',6),
('PAT-000002',11,'Selam','Worku','female','1995-09-30','A+','+251911000011','selam@example.test','Sample Street 45','NID-100002',NULL,NULL,'Abebe Worku','+251911000098','Father',6),
('PAT-000003',NULL,'Tigist','Alemayehu','female','1975-01-21','B+','+251911000012',NULL,'Sample Street 77','NID-100003','None known','Type 2 diabetes','Hiwot Alemayehu','+251911000097','Sister',6),
('PAT-000004',NULL,'Samuel','Desta','male','2016-06-02','AB+','+251911000013',NULL,'Sample Street 3','NID-100004',NULL,NULL,'Mulu Desta','+251911000096','Mother',6),
('PAT-000005',NULL,'Bethlehem','Assefa','female','1962-11-08','O-','+251911000014',NULL,'Sample Street 90','NID-100005','Sulfa drugs','Arthritis','Dawit Assefa','+251911000095','Son',6);

-- ===== SEED: appointments =====
INSERT INTO appointments (appointment_code,patient_id,doctor_id,department_id,appointment_date,appointment_time,reason,status,booked_by) VALUES
('APT-000001',1,1,1,DATE_SUB(CURDATE(),INTERVAL 7 DAY),'09:00:00','Chest discomfort follow-up','completed',6),
('APT-000002',2,2,9,DATE_SUB(CURDATE(),INTERVAL 3 DAY),'10:30:00','Persistent cough','completed',6),
('APT-000003',1,1,1,DATE_ADD(CURDATE(),INTERVAL 5 DAY),'09:30:00','Routine cardiac review','approved',10),
('APT-000004',2,2,9,DATE_ADD(CURDATE(),INTERVAL 2 DAY),'11:00:00','General check-up','pending',11),
('APT-000005',3,2,9,CURDATE(),'14:00:00','Diabetes review','approved',6),
('APT-000006',5,2,9,DATE_ADD(CURDATE(),INTERVAL 1 DAY),'09:00:00','Joint pain','cancelled',6);

-- ===== SEED: clinical =====
INSERT INTO medical_records (record_code,patient_id,doctor_id,appointment_id,symptoms,examination_notes,clinical_notes,is_released,released_at,updated_by) VALUES
('MR-000001',1,1,1,'Chest tightness on exertion, mild dyspnea','BP 150/95, regular rhythm, no murmurs','ECG normal. Start antihypertensive therapy and recheck in 2 weeks.',1,NOW(),3),
('MR-000002',2,2,2,'Dry cough for 10 days, mild fever','Clear chest, throat erythema','Likely viral upper respiratory infection. Supportive care.',1,NOW(),4);
INSERT INTO diagnoses (medical_record_id,doctor_id,icd_code,diagnosis,severity,notes) VALUES
(1,1,'I10','Essential hypertension','moderate','Lifestyle modification advised.'),
(2,2,'J06.9','Acute upper respiratory infection','mild',NULL);
INSERT INTO treatment_plans (medical_record_id,doctor_id,plan,instructions,start_date,status) VALUES
(1,1,'Antihypertensive therapy with low-sodium diet','Monitor BP daily; return if headache or chest pain worsens.',CURDATE(),'active'),
(2,2,'Rest, fluids and symptomatic treatment','Return if fever persists beyond 3 days.',CURDATE(),'completed');

-- ===== SEED: pharmacy =====
INSERT INTO medicine_categories (name,description) VALUES ('Antihypertensives','Blood pressure medicines'),('Analgesics','Pain relief'),('Antibiotics','Bacterial infections'),('Antidiabetics','Diabetes control'),('Cough & Cold','Respiratory symptom relief');
INSERT INTO suppliers (name,contact_person,phone,email,address) VALUES
('MediSupply PLC','Henok Bayu','+251911200001','sales@medisupply.test','Industrial Zone 1'),
('PharmaLink Distributors','Almaz Tefera','+251911200002','orders@pharmalink.test','Commerce Avenue 8');
INSERT INTO medicines (medicine_code,name,category_id,manufacturer,description,unit_price,reorder_level) VALUES
('MED-0001','Amlodipine 5mg',1,'Acme Pharma','Calcium channel blocker',0.40,100),
('MED-0002','Paracetamol 500mg',2,'Acme Pharma','Analgesic / antipyretic',0.10,300),
('MED-0003','Amoxicillin 500mg',3,'HealWell Labs','Penicillin antibiotic',0.35,150),
('MED-0004','Metformin 500mg',4,'HealWell Labs','Biguanide antidiabetic',0.15,200),
('MED-0005','Cough Syrup 100ml',5,'Acme Pharma','Expectorant syrup',2.50,40),
('MED-0006','Ibuprofen 400mg',2,'HealWell Labs','NSAID',0.20,150);
INSERT INTO medicine_purchases (purchase_code,supplier_id,medicine_id,batch_number,quantity,unit_cost,expiry_date,purchase_date,received_by) VALUES
('PUR-000001',1,1,'AML-2401',1000,0.25,DATE_ADD(CURDATE(),INTERVAL 18 MONTH),DATE_SUB(CURDATE(),INTERVAL 40 DAY),7),
('PUR-000002',1,2,'PCM-2402',2000,0.05,DATE_ADD(CURDATE(),INTERVAL 24 MONTH),DATE_SUB(CURDATE(),INTERVAL 40 DAY),7),
('PUR-000003',2,3,'AMX-2403',800,0.20,DATE_ADD(CURDATE(),INTERVAL 20 DAY),DATE_SUB(CURDATE(),INTERVAL 60 DAY),7),
('PUR-000004',2,4,'MET-2404',900,0.08,DATE_ADD(CURDATE(),INTERVAL 14 MONTH),DATE_SUB(CURDATE(),INTERVAL 30 DAY),7),
('PUR-000005',2,5,'CSY-2405',60,1.50,DATE_ADD(CURDATE(),INTERVAL 10 MONTH),DATE_SUB(CURDATE(),INTERVAL 30 DAY),7),
('PUR-000006',1,6,'IBU-2406',90,0.10,DATE_ADD(CURDATE(),INTERVAL 12 MONTH),DATE_SUB(CURDATE(),INTERVAL 20 DAY),7);
INSERT INTO medicine_stock (medicine_id,supplier_id,purchase_id,batch_number,quantity,expiry_date)
SELECT medicine_id,supplier_id,id,batch_number,quantity,expiry_date FROM medicine_purchases;
-- demo: make Ibuprofen low-stock and Amoxicillin near-expiry so alerts have data
UPDATE medicine_stock SET quantity=60 WHERE medicine_id=6;
INSERT INTO prescriptions (prescription_code,patient_id,doctor_id,medical_record_id,status,notes,dispensed_by,dispensed_at) VALUES
('RX-000001',1,1,1,'dispensed','Take with water in the morning.',7,NOW()),
('RX-000002',2,2,2,'approved','Avoid cold drinks.',NULL,NULL),
('RX-000003',3,2,NULL,'pending','Monthly refill.',NULL,NULL);
INSERT INTO prescription_items (prescription_id,medicine_id,dosage,frequency,duration_days,quantity,instructions,dispensed_quantity) VALUES
(1,1,'5mg','Once daily',30,30,'Morning, after breakfast',30),
(2,2,'500mg','Every 6 hours as needed',5,20,'Max 4 doses/day',0),
(2,5,'10ml','Three times daily',5,1,'After meals',0),
(3,4,'500mg','Twice daily',30,60,'With meals',0);

-- ===== SEED: laboratory =====
INSERT INTO laboratory_test_categories (name,description) VALUES ('Hematology','Blood cell tests'),('Biochemistry','Chemistry panels'),('Microbiology','Cultures and sensitivity'),('Urinalysis','Urine tests');
INSERT INTO laboratory_tests (test_code,category_id,name,sample_type,reference_range,unit,price) VALUES
('LAB-001',1,'Complete Blood Count','Blood','See panel','',8.00),
('LAB-002',2,'Fasting Blood Glucose','Blood','70 - 100','mg/dL',4.00),
('LAB-003',2,'Lipid Profile','Blood','Total chol < 200','mg/dL',12.00),
('LAB-004',4,'Urinalysis','Urine','Negative','',3.00);
INSERT INTO laboratory_requests (request_code,patient_id,doctor_id,test_id,medical_record_id,priority,clinical_info,status,assigned_to,sample_collected_at) VALUES
('LRQ-000001',1,1,3,1,'routine','Hypertension work-up','released',8,DATE_SUB(NOW(),INTERVAL 6 DAY)),
('LRQ-000002',3,2,2,NULL,'routine','Diabetes monitoring','processing',8,NOW()),
('LRQ-000003',2,2,1,2,'urgent','Persistent fever','requested',NULL,NULL);
INSERT INTO laboratory_results (request_id,result_value,result_unit,interpretation,remarks,recorded_by,verified_by,verified_at,released_by,released_at) VALUES
(1,'Total cholesterol 212','mg/dL','abnormal','Borderline high. Dietary advice given.',8,3,DATE_SUB(NOW(),INTERVAL 5 DAY),3,DATE_SUB(NOW(),INTERVAL 5 DAY));

-- ===== SEED: rooms, beds, admissions, nursing =====
INSERT INTO rooms (room_number,department_id,room_type,floor,daily_rate) VALUES
('101',9,'general',1,20.00),('102',9,'general',1,20.00),('201',1,'private',2,60.00),('ICU-1',8,'icu',3,150.00),('ER-1',8,'emergency',1,80.00);
INSERT INTO beds (room_id,bed_number,status) VALUES (1,'A','occupied'),(1,'B','available'),(2,'A','available'),(2,'B','maintenance'),(3,'A','available'),(4,'A','available'),(4,'B','available'),(5,'A','available');
INSERT INTO admissions (admission_code,patient_id,doctor_id,bed_id,admitted_at,reason,status,admitted_by) VALUES
('ADM-000001',3,2,1,DATE_SUB(NOW(),INTERVAL 2 DAY),'Uncontrolled blood glucose','admitted',6);
INSERT INTO nurse_patient_assignments (nurse_id,patient_id,assigned_by) VALUES (1,3,2);
INSERT INTO vital_signs (patient_id,recorded_by,temperature_c,pulse_bpm,bp_systolic,bp_diastolic,respiratory_rate,spo2,weight_kg) VALUES
(3,5,36.8,82,128,82,16,98,71.5),(3,5,37.1,88,132,85,18,97,71.5);
INSERT INTO nursing_notes (patient_id,nurse_id,note_type,note) VALUES (3,1,'observation','Patient comfortable, tolerating oral intake. Glucose monitored before meals.');

-- ===== SEED: finance =====
INSERT INTO service_charges (service_code,name,category,price) VALUES
('SRV-001','General Consultation','consultation',30.00),('SRV-002','Specialist Consultation','consultation',50.00),
('SRV-003','General Ward (per day)','room',20.00),('SRV-004','ICU (per day)','room',150.00),('SRV-005','Dressing / Minor Procedure','procedure',15.00);
INSERT INTO invoices (invoice_number,patient_id,appointment_id,subtotal,discount,tax,total,amount_paid,status,issued_by,issue_date,due_date,is_locked) VALUES
('INV-000001',1,1,50.00,0,0,50.00,50.00,'paid',9,DATE_SUB(CURDATE(),INTERVAL 7 DAY),DATE_SUB(CURDATE(),INTERVAL 7 DAY),1),
('INV-000002',1,NULL,24.00,0,0,24.00,0,'unpaid',9,DATE_SUB(CURDATE(),INTERVAL 5 DAY),DATE_ADD(CURDATE(),INTERVAL 10 DAY),0),
('INV-000003',2,2,35.00,0,0,35.00,20.00,'partially_paid',9,DATE_SUB(CURDATE(),INTERVAL 3 DAY),DATE_ADD(CURDATE(),INTERVAL 11 DAY),0);
INSERT INTO invoice_items (invoice_id,item_type,description,quantity,unit_price,line_total) VALUES
(1,'consultation','Specialist consultation - Cardiology',1,50.00,50.00),
(2,'laboratory','Lipid Profile',1,12.00,12.00),(2,'medicine','Amlodipine 5mg x30',30,0.40,12.00),
(3,'consultation','General consultation',1,30.00,30.00),(3,'medicine','Cough Syrup 100ml',2,2.50,5.00);
INSERT INTO payments (receipt_number,invoice_id,amount,method,transaction_ref,received_by,paid_at) VALUES
('RCT-000001',1,50.00,'cash',NULL,9,DATE_SUB(NOW(),INTERVAL 7 DAY)),
('RCT-000002',3,20.00,'mobile_payment','MP-889231',9,DATE_SUB(NOW(),INTERVAL 3 DAY));
INSERT INTO expenses (category,description,amount,expense_date,recorded_by) VALUES
('Utilities','Electricity and water',420.00,DATE_SUB(CURDATE(),INTERVAL 10 DAY),9),
('Supplies','Cleaning and sanitation supplies',150.00,DATE_SUB(CURDATE(),INTERVAL 4 DAY),9);
INSERT INTO inventory (item_code,name,category,quantity,reorder_level,unit,location) VALUES
('INV-G-001','Surgical gloves (box)','Consumables',80,30,'box','Store A'),
('INV-G-002','Syringes 5ml','Consumables',400,200,'pcs','Store A'),
('INV-G-003','Hospital bed linen set','Linen',12,20,'set','Laundry'),
('INV-G-004','Face masks (box)','Consumables',45,25,'box','Store B');

-- ===== SEED: notifications, activity, audit, settings =====
INSERT INTO notifications (user_id,type,title,message,related_table,related_id,is_read) VALUES
(3,'appointment','New appointment','Kidus Mekonnen booked APT-000003.','appointments',3,0),
(6,'appointment','Appointment request','Selam Worku requested APT-000004.','appointments',4,0),
(7,'prescription','New prescription','RX-000002 is awaiting dispensing.','prescriptions',2,0),
(7,'stock','Low stock alert','Ibuprofen 400mg is below the reorder level.','medicines',6,0),
(7,'expiry','Expiry alert','Amoxicillin batch AMX-2403 expires within 30 days.','medicine_stock',3,0),
(8,'lab','New test request','LRQ-000003 (Complete Blood Count) is waiting.','laboratory_requests',3,0),
(9,'invoice','Pending payment','INV-000002 is unpaid.','invoices',2,0),
(10,'appointment','Appointment confirmed','Your appointment APT-000003 has been approved.','appointments',3,0),
(10,'lab','Lab result released','Your Lipid Profile result is available.','laboratory_requests',1,1),
(1,'security','System ready','Demo data loaded. Change all demo passwords.',NULL,NULL,0),
(2,'inventory','Low inventory','Hospital bed linen set is below the reorder level.','inventory',3,0);
INSERT INTO user_activity_logs (user_id,role_slug,activity_name,description,related_table,related_id) VALUES
(6,'receptionist','Patient registered','Registered PAT-000001','patients',1),
(3,'doctor','Medical record created','Created MR-000001','medical_records',1),
(7,'pharmacist','Prescription dispensed','Dispensed RX-000001','prescriptions',1);
INSERT INTO audit_logs (user_id,username,role_slug,action,record_table,record_id,ip_address,status) VALUES
(1,'admin','admin','Database seeded','system_settings',NULL,'127.0.0.1','success');
INSERT INTO system_settings (setting_key,setting_value,description) VALUES
('hospital_name','MediCare General Hospital','Displayed in header and printed documents'),
('hospital_address','Sample Address, City','Printed documents'),
('hospital_phone','+251900000000','Contact phone'),
('hospital_email','info@hospital.test','Contact email'),
('currency','USD','Currency code used in billing'),
('appointment_cancel_hours','24','Patients may cancel up to N hours before the appointment'),
('low_stock_default','20','Default reorder level'),
('expiry_alert_days','60','Days before expiry to alert pharmacists'),
('session_timeout_minutes','30','Idle session timeout');
