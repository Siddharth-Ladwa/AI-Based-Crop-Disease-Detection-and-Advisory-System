# KrishiRaksha 2.0 (ಕೃಷಿರಕ್ಷಾ) — Windows + XAMPP Setup Guide

## Architecture
- **Frontend:** `frontend/` — React 18 + Vite + TypeScript + Tailwind CSS + Recharts + PWA (`http://localhost:5173`)
- **Backend:** `backend/app.py` + `backend/krishi_api/` — Flask REST API + MobileNetV2 (38 classes) + OpenCV Quality/OOD/Severity/Grad-CAM (`http://127.0.0.1:5000`)
- **Database:** `database/schema.sql` — XAMPP MariaDB/MySQL `krishiraksha_db` (`localhost:3306`, phpMyAdmin: `http://localhost/phpmyadmin`)
- **Backup Legacy Frontend:** `mobile_app/` (preserved intact)

## Quick Start (Windows PowerShell)

### 1. Start XAMPP MySQL
Open XAMPP Control Panel and start **MySQL** (and **Apache** if using phpMyAdmin).

### 2. Initialize & Seed Database (First Time Only)
```powershell
cmd /c '"C:\xampp\mysql\bin\mysql.exe" -u root < "d:\societal project\crop_disease_system\database\schema.sql"'
cmd /c '"C:\xampp\mysql\bin\mysql.exe" -u root < "d:\societal project\crop_disease_system\database\seed.sql"'
cd "d:\societal project\crop_disease_system\backend"
python scripts/seed_db.py
```

### 3. Configure Environment (Optional)
Copy `.env.example` to `.env` (and `frontend/.env.example` to `frontend/.env`) if you want custom MySQL credentials, `SECRET_KEY`, `OPENAI_API_KEY`, or `AGMARKNET_API_KEY`.

### 4. Start Flask Backend (Terminal 1)
```powershell
cd "d:\societal project\crop_disease_system\backend"
python run.py
```

### 5. Start React Frontend (Terminal 2)
```powershell
cd "d:\societal project\crop_disease_system\frontend"
npm run dev
```
Open **http://localhost:5173**!

## Running Automated Tests
```powershell
cd "d:\societal project\crop_disease_system\backend"
python test_backend.py
python tests/test_v2_api.py

cd "d:\societal project\crop_disease_system\frontend"
npm run build
```

## Notes & Known Limitations
- **Model Accuracy Discrepancy Resolved:** Earlier README/model_config.json cited an older 80-samples/class run (`50.00%`). Saved `evaluation_results.json` reflects `fast_retrain.py` (`140` samples/class, `798` held-out test images, **`92.86%`** test accuracy, macro F1 **`0.9271`**). Per-class metrics show Tomato Early Blight (`F1 0.67`) and Tomato Spider Mites (`F1 0.74`) are the weakest classes.
- **Market Prices:** Live AGMARKNET data requires `AGMARKNET_API_KEY` in `.env`; no fabricated live prices are shown.
- **AI Assistant:** Uses verified 38-class bilingual advisory DB by default; set `OPENAI_API_KEY` in `.env` to enable OpenAI chat.
- **Offline PWA:** Caches the application shell and static assets; server-side MobileNetV2 inference requires backend connectivity.
- **Reports:** Generates printable bilingual HTML reports with browser Save-as-PDF (preserves Kannada Unicode cleanly).
