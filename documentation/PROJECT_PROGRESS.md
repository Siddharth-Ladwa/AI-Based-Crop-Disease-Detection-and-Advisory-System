# KrishiRaksha 2.0 — Project Progress Tracker

- [x] **Phase 0:** Existing project audit & 92.86% vs 50.00% discrepancy resolved (`documentation/PROJECT_AUDIT.md`)
- [x] **Phase 1:** Architecture, DB, API, UI/UX, and roadmap documentation created
- [x] **Phase 2:** XAMPP MySQL `krishiraksha_db` initialized (33 InnoDB tables, `utf8mb4_unicode_ci`) and seeded with 38 classes, 76 bilingual advisories, and real model evaluation metrics
- [x] **Phase 3:** Modular Flask v2 backend (`backend/krishi_api/`) wired into preserved `backend/app.py` (Auth, RBAC, Farms, Plots, Crop Cycles, Scans, Feedback, Recovery, Advisories, Weather, Dosage, Calendar, Notifications, Assistant, Market, Community, Reports, Analytics, Expert, Admin)
- [x] **Phase 4:** React 18 + Vite + TypeScript + Tailwind foundation (`frontend/`)
- [x] **Phase 5:** Core farmer modules (Landing, Auth, Dashboard, AI Disease Scanner, Library, History)
- [x] **Phase 6:** Advanced modules (Farms, Health & Recovery, Weather, Spray Calculator, Calendar, Assistant, Market, Community, Printable PDF Reports)
- [x] **Phase 7:** Expert Review Queue & Admin Model Performance Dashboard
- [x] **Phase 8:** PWA manifest, icon, and service worker (`frontend/public/`)
- [x] **Phase 9:** Backend v2 + MySQL integration tests (`tests/test_v2_api.py`), legacy ML suite (`test_backend.py`), and React TypeScript production build (`npm run build`)
- [x] **Phase 10:** Windows + XAMPP setup guide (`README_V2.md`, `database/README.md`, `.env.example`, `frontend/.env.example`)

## Preserved Assets (Untouched / Non-Destructive)
- `backend/models/crop_disease_mobilenetv2.keras` & JSON evaluation artifacts
- `backend/advisory/*`, `backend/utils/*`, `backend/config.py`, `ml_training/*`, `test_samples/*`
- `mobile_app/` (preserved as backup while React `frontend/` serves as KrishiRaksha 2.0 web platform)
