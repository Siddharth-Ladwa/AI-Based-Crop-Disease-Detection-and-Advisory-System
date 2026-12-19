# KrishiRaksha 2.0 — System Architecture

```text
React + Vite + TypeScript + Tailwind + PWA (frontend/, :5173)
  │  Axios + TanStack React Query + Cookie/Bearer Auth + EN/KN i18n
  ▼
Python Flask REST API (backend/app.py + backend/krishi_api/, :5000)
  ├── Preserved Legacy ML Routes: /health, /classes, /samples, /validate-image, /predict, /weather-risk, /dosage-calculate
  ├── Auth & RBAC Blueprint:      /api/auth/* (Farmer, Expert, Admin)
  ├── Farms & Plots Blueprint:    /api/farms/*, /api/plots/*, /api/crop-cycles/*
  ├── Scans & Feedback Blueprint: /api/scans/*, /api/reports/*
  ├── Recovery & Calendar:        /api/recovery/*, /api/activities/*, /api/notifications/*
  ├── Knowledge & Assistant:      /api/advisories/*, /api/assistant/*, /api/market/*, /api/community/*
  ├── Analytics & Admin:          /api/analytics/*, /api/admin/*, /api/expert/*
  ├── Existing ML Pipeline:       MobileNetV2 + Quality/OOD Gate + 3-View TTA + Severity + Grad-CAM
  └── Managed Upload Storage:     backend/storage/ (scans, gradcam, community)
  │
  ▼
SQLAlchemy 2.x + PyMySQL
  │
  ▼
XAMPP MySQL / MariaDB 10.4 (krishiraksha_db, localhost:3306)
```

## Key Design Decisions
- **Safe coexistence:** `backend/krishi_api/` houses modular blueprints, SQLAlchemy models, services, and auth middleware, while `backend/app.py` stays intact and registers all v2 blueprints.
- **Persistent storage:** User accounts, farms, plots, crop cycles, scans, predictions, quality/severity reports, advisories, weather logs, spray calculations, recovery observations, calendar activities, notifications, community posts, assistant history, market prices, model evaluations, and audit logs live in MySQL (`krishiraksha_db`).
- **Offline PWA shell:** React registers a service worker + manifest for installability and cached shell/encyclopedia while clearly flagging that server-side MobileNetV2 inference requires connectivity.
