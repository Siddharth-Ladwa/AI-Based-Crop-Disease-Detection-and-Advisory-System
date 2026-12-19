-- KrishiRaksha 2.0 - Relational MySQL / MariaDB Schema (XAMPP Compatible)
-- Engine: InnoDB | Charset: utf8mb4_unicode_ci (full Kannada Unicode support)

CREATE DATABASE IF NOT EXISTS `krishiraksha_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `krishiraksha_db`;

-- ============================================================
-- 1. USER & ACCESS MANAGEMENT
-- ============================================================
CREATE TABLE IF NOT EXISTS `users` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(120) NOT NULL,
  `email` VARCHAR(160) NOT NULL,
  `phone` VARCHAR(32) NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `district` VARCHAR(80) DEFAULT 'bengaluru',
  `state` VARCHAR(80) DEFAULT 'Karnataka',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `roles` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(40) NOT NULL,
  `description` VARCHAR(255) NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `user_roles` (
  `user_id` INT UNSIGNED NOT NULL,
  `role_id` INT UNSIGNED NOT NULL,
  `assigned_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`, `role_id`),
  CONSTRAINT `fk_ur_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ur_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `user_preferences` (
  `user_id` INT UNSIGNED NOT NULL,
  `language` VARCHAR(8) NOT NULL DEFAULT 'en',
  `tts_rate` DECIMAL(3,2) NOT NULL DEFAULT 1.00,
  `notifications_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `weather_alerts_enabled` TINYINT(1) NOT NULL DEFAULT 1,
  `default_district` VARCHAR(80) DEFAULT 'bengaluru',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  CONSTRAINT `fk_pref_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `user_sessions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `token_hash` VARCHAR(128) NOT NULL,
  `expires_at` DATETIME NOT NULL,
  `revoked_at` DATETIME NULL,
  `user_agent` VARCHAR(255) NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_sessions_token_hash` (`token_hash`),
  KEY `idx_sessions_user` (`user_id`),
  CONSTRAINT `fk_sess_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 2. FARM MANAGEMENT
-- ============================================================
CREATE TABLE IF NOT EXISTS `farms` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `name` VARCHAR(140) NOT NULL,
  `location` VARCHAR(180) NULL,
  `district` VARCHAR(80) NOT NULL DEFAULT 'bengaluru',
  `state` VARCHAR(80) NOT NULL DEFAULT 'Karnataka',
  `area_value` DECIMAL(10,2) NOT NULL DEFAULT 1.00,
  `area_unit` VARCHAR(24) NOT NULL DEFAULT 'acre',
  `soil_type` VARCHAR(80) NULL,
  `irrigation_type` VARCHAR(80) NULL,
  `description` TEXT NULL,
  `deleted_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_farms_user` (`user_id`),
  CONSTRAINT `fk_farms_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `farm_plots` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `farm_id` INT UNSIGNED NOT NULL,
  `name` VARCHAR(120) NOT NULL,
  `crop_type` VARCHAR(80) NOT NULL,
  `crop_variety` VARCHAR(100) NULL,
  `sowing_date` DATE NULL,
  `expected_harvest_date` DATE NULL,
  `area_value` DECIMAL(10,2) NOT NULL DEFAULT 0.50,
  `area_unit` VARCHAR(24) NOT NULL DEFAULT 'acre',
  `growth_stage` VARCHAR(60) NULL,
  `irrigation_method` VARCHAR(60) NULL,
  `deleted_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_plots_farm` (`farm_id`),
  CONSTRAINT `fk_plots_farm` FOREIGN KEY (`farm_id`) REFERENCES `farms`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `crop_cycles` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `plot_id` INT UNSIGNED NOT NULL,
  `season_name` VARCHAR(80) NOT NULL,
  `crop_type` VARCHAR(80) NOT NULL,
  `start_date` DATE NOT NULL,
  `expected_end_date` DATE NULL,
  `status` VARCHAR(32) NOT NULL DEFAULT 'active',
  `notes` TEXT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_cycles_plot` (`plot_id`),
  CONSTRAINT `fk_cycles_plot` FOREIGN KEY (`plot_id`) REFERENCES `farm_plots`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 3. DISEASE CLASSES, ADVISORIES & AI MODEL METADATA
-- ============================================================
CREATE TABLE IF NOT EXISTS `disease_classes` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `raw_class` VARCHAR(160) NOT NULL,
  `crop_en` VARCHAR(100) NOT NULL,
  `crop_kn` VARCHAR(120) NOT NULL,
  `disease_en` VARCHAR(180) NOT NULL,
  `disease_kn` VARCHAR(220) NOT NULL,
  `is_healthy` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_disease_raw_class` (`raw_class`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `crop_advisories` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `disease_class_id` INT UNSIGNED NOT NULL,
  `is_verified` TINYINT(1) NOT NULL DEFAULT 1,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_adv_class` (`disease_class_id`),
  CONSTRAINT `fk_adv_class` FOREIGN KEY (`disease_class_id`) REFERENCES `disease_classes`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `advisory_translations` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `advisory_id` INT UNSIGNED NOT NULL,
  `language` VARCHAR(8) NOT NULL,
  `crop_name` VARCHAR(120) NOT NULL,
  `disease_name` VARCHAR(220) NOT NULL,
  `overview` TEXT NOT NULL,
  `symptoms` TEXT NOT NULL,
  `causes` TEXT NOT NULL,
  `spread` TEXT NOT NULL,
  `prevention` TEXT NOT NULL,
  `treatment` TEXT NOT NULL,
  `precautions` TEXT NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_adv_lang` (`advisory_id`, `language`),
  CONSTRAINT `fk_adv_trans` FOREIGN KEY (`advisory_id`) REFERENCES `crop_advisories`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `model_versions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `version_tag` VARCHAR(60) NOT NULL,
  `architecture` VARCHAR(120) NOT NULL,
  `checkpoint_path` VARCHAR(255) NOT NULL,
  `num_classes` INT NOT NULL DEFAULT 38,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `notes` TEXT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_model_version` (`version_tag`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `model_evaluation_runs` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `model_version_id` INT UNSIGNED NOT NULL,
  `training_accuracy` DECIMAL(6,4) NULL,
  `validation_accuracy` DECIMAL(6,4) NULL,
  `testing_accuracy` DECIMAL(6,4) NULL,
  `precision_macro` DECIMAL(6,4) NULL,
  `recall_macro` DECIMAL(6,4) NULL,
  `f1_score_macro` DECIMAL(6,4) NULL,
  `num_test_samples` INT NULL,
  `per_class_json` LONGTEXT NULL,
  `evaluated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_eval_model` FOREIGN KEY (`model_version_id`) REFERENCES `model_versions`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 4. DISEASE SCANS, PREDICTIONS, QUALITY, SEVERITY & GRAD-CAM
-- ============================================================
CREATE TABLE IF NOT EXISTS `disease_scans` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NULL,
  `farm_id` INT UNSIGNED NULL,
  `plot_id` INT UNSIGNED NULL,
  `crop_cycle_id` INT UNSIGNED NULL,
  `disease_class_id` INT UNSIGNED NULL,
  `raw_class` VARCHAR(160) NOT NULL,
  `crop_name` VARCHAR(120) NOT NULL,
  `disease_name` VARCHAR(220) NOT NULL,
  `is_healthy` TINYINT(1) NOT NULL DEFAULT 0,
  `confidence` DECIMAL(6,4) NOT NULL,
  `confidence_percentage` DECIMAL(6,2) NOT NULL,
  `confidence_tier` VARCHAR(24) NOT NULL DEFAULT 'moderate',
  `is_low_confidence` TINYINT(1) NOT NULL DEFAULT 0,
  `language` VARCHAR(8) NOT NULL DEFAULT 'en',
  `image_path` VARCHAR(255) NULL,
  `source_type` VARCHAR(24) NOT NULL DEFAULT 'upload',
  `notes` TEXT NULL,
  `expert_status` VARCHAR(32) NOT NULL DEFAULT 'unreviewed',
  `deleted_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_scans_user_date` (`user_id`, `created_at`),
  KEY `idx_scans_plot` (`plot_id`),
  KEY `idx_scans_class` (`raw_class`),
  CONSTRAINT `fk_scans_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_scans_farm` FOREIGN KEY (`farm_id`) REFERENCES `farms`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_scans_plot` FOREIGN KEY (`plot_id`) REFERENCES `farm_plots`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_scans_cycle` FOREIGN KEY (`crop_cycle_id`) REFERENCES `crop_cycles`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_scans_class` FOREIGN KEY (`disease_class_id`) REFERENCES `disease_classes`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `scan_predictions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scan_id` INT UNSIGNED NOT NULL,
  `rank_order` TINYINT UNSIGNED NOT NULL,
  `raw_class` VARCHAR(160) NOT NULL,
  `crop_name` VARCHAR(120) NOT NULL,
  `disease_name` VARCHAR(220) NOT NULL,
  `confidence_percentage` DECIMAL(6,2) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_pred_scan` (`scan_id`),
  CONSTRAINT `fk_pred_scan` FOREIGN KEY (`scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `image_quality_reports` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scan_id` INT UNSIGNED NOT NULL,
  `quality_score` INT NOT NULL,
  `sharpness` DECIMAL(10,2) NULL,
  `brightness` DECIMAL(10,2) NULL,
  `foliage_ratio` DECIMAL(6,3) NULL,
  `width` INT NULL,
  `height` INT NULL,
  `warnings_json` TEXT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_qual_scan` (`scan_id`),
  CONSTRAINT `fk_qual_scan` FOREIGN KEY (`scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `severity_reports` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scan_id` INT UNSIGNED NOT NULL,
  `infected_percentage` DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  `severity_level` VARCHAR(32) NOT NULL,
  `severity_label` VARCHAR(120) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_sev_scan` (`scan_id`),
  CONSTRAINT `fk_sev_scan` FOREIGN KEY (`scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `gradcam_assets` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scan_id` INT UNSIGNED NOT NULL,
  `image_path` VARCHAR(255) NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_grad_scan` (`scan_id`),
  CONSTRAINT `fk_grad_scan` FOREIGN KEY (`scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `scan_feedback` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scan_id` INT UNSIGNED NOT NULL,
  `user_id` INT UNSIGNED NULL,
  `corrected_class` VARCHAR(160) NULL,
  `comment` TEXT NULL,
  `review_status` VARCHAR(32) NOT NULL DEFAULT 'pending',
  `reviewed_by` INT UNSIGNED NULL,
  `expert_notes` TEXT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `reviewed_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_fb_scan` (`scan_id`),
  CONSTRAINT `fk_fb_scan` FOREIGN KEY (`scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_fb_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_fb_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 5. WEATHER, DOSAGE CALCULATIONS & RECOVERY TRACKING
-- ============================================================
CREATE TABLE IF NOT EXISTS `weather_records` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NULL,
  `district` VARCHAR(80) NOT NULL,
  `temperature_c` DECIMAL(5,2) NULL,
  `humidity_pct` DECIMAL(5,2) NULL,
  `wind_kmh` DECIMAL(5,2) NULL,
  `rain_prob_24h` INT NULL,
  `risk_score` INT NULL,
  `risk_level` VARCHAR(24) NULL,
  `source` VARCHAR(40) NOT NULL,
  `spray_window_advice` TEXT NULL,
  `recorded_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_weather_district` (`district`, `recorded_at`),
  CONSTRAINT `fk_weather_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `spray_calculations` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NULL,
  `plot_id` INT UNSIGNED NULL,
  `is_healthy` TINYINT(1) NOT NULL DEFAULT 0,
  `severity_level` VARCHAR(32) NOT NULL,
  `area_value` DECIMAL(10,2) NOT NULL,
  `area_unit` VARCHAR(24) NOT NULL,
  `acres_equivalent` DECIMAL(10,2) NOT NULL,
  `tank_liters` DECIMAL(8,2) NOT NULL,
  `total_water_liters` DECIMAL(10,2) NOT NULL,
  `tanks_needed` INT NOT NULL,
  `per_tank_dose_ml` DECIMAL(10,2) NOT NULL,
  `total_formulation_ml` DECIMAL(10,2) NOT NULL,
  `product_guidance` VARCHAR(255) NOT NULL,
  `estimated_cost_inr` VARCHAR(80) NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_calc_user` (`user_id`),
  CONSTRAINT `fk_calc_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_calc_plot` FOREIGN KEY (`plot_id`) REFERENCES `farm_plots`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `recovery_records` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `plot_id` INT UNSIGNED NULL,
  `crop_name` VARCHAR(120) NOT NULL,
  `disease_name` VARCHAR(220) NOT NULL,
  `baseline_scan_id` INT UNSIGNED NULL,
  `latest_scan_id` INT UNSIGNED NULL,
  `severity_pct` DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  `status` VARCHAR(32) NOT NULL DEFAULT 'monitoring',
  `notes` TEXT NULL,
  `observed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_rec_user` (`user_id`),
  CONSTRAINT `fk_rec_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_rec_plot` FOREIGN KEY (`plot_id`) REFERENCES `farm_plots`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_rec_base` FOREIGN KEY (`baseline_scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_rec_latest` FOREIGN KEY (`latest_scan_id`) REFERENCES `disease_scans`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 6. CALENDAR, REMINDERS & NOTIFICATIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS `farm_activities` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `farm_id` INT UNSIGNED NULL,
  `plot_id` INT UNSIGNED NULL,
  `title` VARCHAR(160) NOT NULL,
  `activity_type` VARCHAR(48) NOT NULL DEFAULT 'inspection',
  `scheduled_date` DATE NOT NULL,
  `scheduled_time` TIME NULL,
  `status` VARCHAR(24) NOT NULL DEFAULT 'pending',
  `notes` TEXT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_act_user_date` (`user_id`, `scheduled_date`),
  CONSTRAINT `fk_act_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_act_farm` FOREIGN KEY (`farm_id`) REFERENCES `farms`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_act_plot` FOREIGN KEY (`plot_id`) REFERENCES `farm_plots`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `notifications` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(160) NOT NULL,
  `message` TEXT NOT NULL,
  `category` VARCHAR(40) NOT NULL DEFAULT 'system',
  `is_read` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_notif_user` (`user_id`, `is_read`),
  CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 7. COMMUNITY, MARKET, ASSISTANT & AUDITING
-- ============================================================
CREATE TABLE IF NOT EXISTS `community_posts` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(180) NOT NULL,
  `body` TEXT NOT NULL,
  `crop_tag` VARCHAR(80) NULL,
  `image_path` VARCHAR(255) NULL,
  `is_expert_verified` TINYINT(1) NOT NULL DEFAULT 0,
  `upvotes` INT NOT NULL DEFAULT 0,
  `deleted_at` DATETIME NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_posts_user` (`user_id`),
  CONSTRAINT `fk_posts_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `community_comments` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `post_id` INT UNSIGNED NOT NULL,
  `user_id` INT UNSIGNED NOT NULL,
  `body` TEXT NOT NULL,
  `is_expert_reply` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_comments_post` (`post_id`),
  CONSTRAINT `fk_comm_post` FOREIGN KEY (`post_id`) REFERENCES `community_posts`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_comm_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `content_reports` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `post_id` INT UNSIGNED NOT NULL,
  `reporter_id` INT UNSIGNED NOT NULL,
  `reason` VARCHAR(255) NOT NULL,
  `status` VARCHAR(24) NOT NULL DEFAULT 'open',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_rep_post` FOREIGN KEY (`post_id`) REFERENCES `community_posts`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_rep_user` FOREIGN KEY (`reporter_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `market_data_sources` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(120) NOT NULL,
  `source_type` VARCHAR(40) NOT NULL,
  `is_live` TINYINT(1) NOT NULL DEFAULT 0,
  `notes` TEXT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_market_src_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `market_prices` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `source_id` INT UNSIGNED NOT NULL,
  `crop_name` VARCHAR(100) NOT NULL,
  `market_name` VARCHAR(120) NOT NULL,
  `district` VARCHAR(80) NOT NULL,
  `min_price_inr` DECIMAL(10,2) NOT NULL,
  `max_price_inr` DECIMAL(10,2) NOT NULL,
  `modal_price_inr` DECIMAL(10,2) NOT NULL,
  `unit` VARCHAR(32) NOT NULL DEFAULT 'Quintal',
  `recorded_date` DATE NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_market_crop` (`crop_name`, `district`),
  CONSTRAINT `fk_market_source` FOREIGN KEY (`source_id`) REFERENCES `market_data_sources`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `assistant_conversations` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(160) NOT NULL,
  `crop_context` VARCHAR(120) NULL,
  `language` VARCHAR(8) NOT NULL DEFAULT 'en',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_asst_user` (`user_id`),
  CONSTRAINT `fk_asst_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `assistant_messages` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `conversation_id` INT UNSIGNED NOT NULL,
  `sender` VARCHAR(16) NOT NULL,
  `content` TEXT NOT NULL,
  `provider` VARCHAR(40) NOT NULL DEFAULT 'advisory_kb',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_msg_conv` (`conversation_id`),
  CONSTRAINT `fk_msg_conv` FOREIGN KEY (`conversation_id`) REFERENCES `assistant_conversations`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `audit_logs` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NULL,
  `action` VARCHAR(80) NOT NULL,
  `entity_type` VARCHAR(60) NULL,
  `entity_id` VARCHAR(60) NULL,
  `details` TEXT NULL,
  `ip_address` VARCHAR(64) NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_audit_action` (`action`, `created_at`),
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `system_settings` (
  `setting_key` VARCHAR(80) NOT NULL,
  `setting_value` TEXT NOT NULL,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
