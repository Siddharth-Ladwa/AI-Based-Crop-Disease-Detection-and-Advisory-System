# KrishiRaksha 2.0 — API Documentation

## Preserved Legacy Endpoints (100% Backwards-Compatible)
- `GET /health` — Backend, ML model, TTA, and MySQL connectivity health
- `GET /classes?lang=en|kn` — All 38 classes with localized names
- `GET /samples` / `GET /samples/<filename>` — Bundled sample leaf images
- `POST /validate-image` — Multi-gate image quality check (resolution, brightness, glare, blur, leaf presence)
- `POST /predict` — Full AI diagnosis (quality gate, 3-view TTA, OOD entropy gate, calibrated confidence, top-3, severity %, Grad-CAM, advisory). Optionally persists to MySQL when user is authenticated (accepts optional `plot_id`, `crop_cycle_id`).
- `GET /weather-risk?district=...&lat=...&lon=...&is_healthy=...&lang=...` — Open-Meteo outbreak risk & spray window
- `POST /dosage-calculate` — Spray water, tank count, formulation quantity, estimated ₹ cost (persists if authenticated)

## New `/api/*` Endpoints (JSON + Bearer/Cookie Auth)
- **Auth:** `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `POST /api/auth/forgot-password`, `POST /api/auth/reset-password`, `GET /api/auth/me`, `PUT /api/auth/profile`, `PUT /api/auth/password`, `PUT /api/auth/preferences`
- **Farms / Plots / Cycles:** `GET|POST /api/farms`, `GET|PUT|DELETE /api/farms/<id>`, `GET|POST /api/farms/<id>/plots`, `PUT|DELETE /api/plots/<id>`, `GET|POST /api/plots/<id>/cycles`, `PUT|DELETE /api/cycles/<id>`
- **Scans & Feedback:** `GET /api/scans`, `GET|DELETE /api/scans/<id>`, `POST /api/scans/<id>/feedback`, `GET /api/storage/<path>`
- **Recovery:** `GET /api/recovery`, `POST /api/recovery/observations`
- **Advisories:** `GET /api/advisories`, `GET /api/advisories/<raw_class_or_id>`
- **Calculations:** `GET /api/calculations`, `POST /api/calculations`, `DELETE /api/calculations/<id>`
- **Weather:** `GET /api/weather/history`
- **Calendar & Notifications:** `GET|POST /api/activities`, `PUT|DELETE /api/activities/<id>`, `GET /api/notifications`, `PUT /api/notifications/<id>/read`, `PUT /api/notifications/read-all`
- **Assistant:** `GET /api/assistant/conversations`, `GET /api/assistant/conversations/<id>`, `POST /api/assistant/chat`
- **Market:** `GET /api/market/prices`
- **Community:** `GET|POST /api/community/posts`, `POST /api/community/posts/<id>/comments`, `POST /api/community/posts/<id>/vote`, `POST /api/community/posts/<id>/report`
- **Reports:** `POST /api/reports/generate`, `GET /api/reports/<id>` (returns downloadable HTML/PDF report)
- **Analytics:** `GET /api/analytics/dashboard`, `GET /api/analytics/crop-health`, `GET /api/analytics/disease-trends`
- **Expert & Admin (RBAC):** `GET /api/expert/reviews`, `POST /api/expert/reviews/<id>`, `GET /api/admin/overview`, `GET /api/admin/users`, `PUT /api/admin/users/<id>/role`, `GET /api/admin/audit-logs`, `GET /api/admin/model-performance`, `GET|PUT /api/admin/community/reports`
