# Database Initialization Guide (Windows + XAMPP + MySQL)

1. Open **XAMPP Control Panel** and start **MySQL** (port `3306`) and **Apache** (for phpMyAdmin).
2. Open **http://localhost/phpmyadmin** or run via PowerShell:
   ```powershell
   & "C:\xampp\mysql\bin\mysql.exe" -u root < "d:\societal project\crop_disease_system\database\schema.sql"
   & "C:\xampp\mysql\bin\mysql.exe" -u root < "d:\societal project\crop_disease_system\database\seed.sql"
   ```
3. Populate all 38 bilingual crop disease classes, advisories, model evaluation metrics, and optional demo accounts:
   ```powershell
   cd "d:\societal project\crop_disease_system\backend"
   python scripts/seed_db.py
   ```
