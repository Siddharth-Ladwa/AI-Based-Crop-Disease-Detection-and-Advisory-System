# KrishiRaksha 2.0 — Database Design (`krishiraksha_db`)

## Engine & Normalization
- **Engine:** MySQL / MariaDB (`InnoDB`, `utf8mb4_unicode_ci` for full Kannada Unicode support)
- **Schema file:** `database/schema.sql`
- **Seed file:** `database/seed.sql` (plus `backend/scripts/seed_db.py` to seed all 38 real classes & bilingual advisories directly from `backend/advisory/` and `backend/models/`)

## Core Entity Relationships
- `roles` ↔ `user_roles` ↔ `users` (1 user may have roles: `farmer`, `expert`, `admin`)
- `users` → `user_preferences`, `user_sessions`, `notifications`, `audit_logs`
- `users` → `farms` → `farm_plots` → `crop_cycles` → `disease_scans`
- `disease_scans` → `scan_predictions` (top-3), `image_quality_reports`, `severity_reports`, `gradcam_assets`, `scan_feedback`
- `disease_classes` → `crop_advisories` → `advisory_translations` (`en` / `kn`)
- `crop_cycles` → `recovery_records`, `crop_health_observations`
- `farms` → `farm_activities` → `reminders`
- `users` → `spray_calculations` → `spray_calculation_items`
- `users` → `weather_records`, `disease_risk_reports`
- `users` → `community_posts` → `community_comments`, `community_votes`, `content_reports`
- `users` → `assistant_conversations` → `assistant_messages`
- `market_data_sources` → `market_prices`
- `model_versions` → `model_evaluation_runs`
- `system_settings`

## Integrity & Security Rules
- Foreign keys with explicit `ON DELETE CASCADE` / `ON DELETE SET NULL`.
- Passwords hashed with Werkzeug PBKDF2/scrypt (`password_hash`).
- Uploaded image files saved under `backend/storage/` (never raw BLOBs in MySQL).
- Soft deletion (`deleted_at`) on `farms`, `farm_plots`, `disease_scans`, and `community_posts`.
