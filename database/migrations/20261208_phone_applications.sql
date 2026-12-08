-- Apply this migration to an existing LeaveHub database that already has
-- accounts and other live data. It only adds the smartphone application table.
CREATE TABLE IF NOT EXISTS `phone_applications` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `application_no` varchar(50) NOT NULL,
  `user_id` int(11) NOT NULL,
  `identity_no` varchar(30) NOT NULL,
  `device_model` varchar(180) NOT NULL,
  `serial_no` varchar(120) NOT NULL,
  `imei` varchar(40) NOT NULL,
  `phone_no` varchar(30) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `purpose` text NOT NULL,
  `status` enum('PENDING','APPROVED','REJECTED') NOT NULL DEFAULT 'PENDING',
  `admin_remarks` text DEFAULT NULL,
  `reviewed_by` int(11) DEFAULT NULL,
  `reviewed_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_phone_application_no` (`application_no`),
  KEY `idx_phone_user` (`user_id`),
  KEY `idx_phone_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
