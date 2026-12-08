-- Adds an admin-managed smartphone inventory to an existing LeaveHub database.
-- Run after 20261208_phone_applications.sql has created phone_applications.
CREATE TABLE IF NOT EXISTS `phone_devices` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `asset_code` varchar(50) NOT NULL,
  `device_model` varchar(180) NOT NULL,
  `serial_no` varchar(120) NOT NULL,
  `imei` varchar(40) NOT NULL,
  `availability_status` enum('AVAILABLE','PENDING','ASSIGNED','INACTIVE') NOT NULL DEFAULT 'AVAILABLE',
  `created_by` int(11) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_phone_device_asset` (`asset_code`),
  UNIQUE KEY `uq_phone_device_serial` (`serial_no`),
  UNIQUE KEY `uq_phone_device_imei` (`imei`),
  KEY `idx_phone_device_status` (`availability_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

ALTER TABLE `phone_applications`
  ADD COLUMN `device_id` int(11) DEFAULT NULL AFTER `user_id`,
  ADD KEY `idx_phone_application_device` (`device_id`);
