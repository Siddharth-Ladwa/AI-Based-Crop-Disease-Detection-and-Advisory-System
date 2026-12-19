-- KrishiRaksha 2.0 - Base Idempotent Seed Data
USE `krishiraksha_db`;

INSERT IGNORE INTO `roles` (`name`, `description`) VALUES
  ('farmer', 'Standard farmer account managing farms, plots, scans, and advisories.'),
  ('expert', 'Verified agricultural expert reviewing uncertain diagnoses and community posts.'),
  ('admin', 'System administrator managing users, knowledge base, audit logs, and model metrics.');

INSERT IGNORE INTO `system_settings` (`setting_key`, `setting_value`) VALUES
  ('platform_name', 'KrishiRaksha 2.0'),
  ('confidence_threshold', '0.65'),
  ('tta_enabled', 'true'),
  ('default_language', 'en');

INSERT IGNORE INTO `market_data_sources` (`name`, `source_type`, `is_live`, `notes`) VALUES
  ('Unconfigured Demo Reference', 'demo_placeholder', 0, 'Live AGMARKNET / data.gov.in API key not configured. Replace with live provider key in .env to enable real-time mandi rates.');

INSERT IGNORE INTO `model_versions` (`version_tag`, `architecture`, `checkpoint_path`, `num_classes`, `is_active`, `notes`) VALUES
  ('mobilenetv2-pv38-v2', 'MobileNetV2 Transfer Learning (3-View TTA)', 'backend/models/crop_disease_mobilenetv2.keras', 38, 1, 'Retrained on 140 samples/class (5,320 images); 798 held-out test samples.');
