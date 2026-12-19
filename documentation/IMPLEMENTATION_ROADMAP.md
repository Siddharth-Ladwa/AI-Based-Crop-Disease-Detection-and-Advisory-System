# KrishiRaksha 2.0 — Implementation Roadmap

1. **Phase 0:** Existing project & environment audit (`PROJECT_AUDIT.md`).
2. **Phase 1:** System architecture, DB schema, API, and UI/UX documentation.
3. **Phase 2:** XAMPP MySQL database (`krishiraksha_db`), `database/schema.sql`, `database/seed.sql`, `backend/scripts/seed_db.py`, SQLAlchemy ORM models.
4. **Phase 3:** Modular Flask API (`backend/krishi_api/`) integrated cleanly with `backend/app.py` (Auth, RBAC, Farms, Plots, Crop Cycles, Scans, Feedback, Recovery, Advisories, Weather, Dosage, Calendar, Notifications, Assistant, Market, Community, Reports, Analytics, Expert, Admin).
5. **Phase 4:** React + Vite + TypeScript + Tailwind frontend foundation (`frontend/`), design system, EN/KN i18n, AuthContext, React Query, responsive app shell.
6. **Phase 5:** Core farmer modules (Landing, Auth, Dashboard, AI Disease Scanner with quality meter + Grad-CAM + severity + TTS/STT, Crop Encyclopedia, Scan History, Weather Intelligence, Spray Calculator).
7. **Phase 6:** Advanced modules (My Farms/Plots/Cycles, Crop Health Timeline & Recovery Tracker, Calendar & Reminders, Smart Advisory Assistant, Market Intelligence, Community & Expert Assistance, Printable/PDF Diagnosis Reports).
8. **Phase 7:** Expert & Admin dashboards (Review Queue, Moderation, Users, Model Performance & Audit Logs).
9. **Phase 8:** PWA manifest & service worker + offline-friendly shell & draft queue.
10. **Phase 9–10:** Automated backend tests, TypeScript/Vite build verification, live integration verification, final Windows/XAMPP README & `.env.example` files.
