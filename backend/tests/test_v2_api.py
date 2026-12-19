# -*- coding: utf-8 -*-
"""Integration tests for KrishiRaksha 2.0 v2 API + MySQL persistence."""

import os
import sys
import json
import uuid

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

from sqlalchemy import text
from app import app
from krishi_api.db import db_conn


def run():
    email = f"test_{uuid.uuid4().hex[:8]}@krishiraksha.local"
    pw = "StrongPass123!"
    user_id = None
    try:
        with app.test_client() as client:
            # 1. Health includes db_connected=True
            r = client.get("/health")
            assert r.status_code == 200
            h = r.get_json()
            assert h["model_loaded"] is True and h["db_connected"] is True
            print("OK /health:", h["status"], "db_connected:", h["db_connected"], "classes:", h["classes_count"])

            # 2. Advisories seeded (38)
            r = client.get("/api/advisories?lang=kn")
            assert r.status_code == 200 and r.get_json()["total"] == 38
            print("OK /api/advisories?lang=kn:", r.get_json()["total"])

            # 3. Register + Me
            r = client.post("/api/auth/register", json={"full_name": "Test Farmer", "email": email, "password": pw, "district": "mysuru", "language": "kn"})
            assert r.status_code == 201, r.get_data(as_text=True)
            tok = r.get_json()["token"]
            user_id = r.get_json()["user"]["id"]
            hdr = {"Authorization": f"Bearer {tok}"}
            print("OK /api/auth/register user_id:", user_id)

            r = client.get("/api/auth/me", headers=hdr)
            assert r.status_code == 200 and r.get_json()["user"]["email"] == email

            # 4. Farm + Plot CRUD
            r = client.post("/api/farms", headers=hdr, json={"name": "Green Valley Farm", "district": "mysuru", "area_value": 4.5, "area_unit": "acre", "soil_type": "Red Loam"})
            assert r.status_code == 201
            farm_id = r.get_json()["farm"]["id"]

            r = client.post(f"/api/farms/{farm_id}/plots", headers=hdr, json={"name": "North Plot", "crop_type": "Tomato", "area_value": 1.5})
            assert r.status_code == 201
            plot_id = r.get_json()["plot"]["id"]
            print("OK Farm/Plot created:", farm_id, plot_id)

            # 5. Authenticated /predict persists to MySQL
            sample = os.path.join(os.path.dirname(BACKEND_DIR), "test_samples", "sample_strawberry_scorch.jpg")
            with open(sample, "rb") as f:
                r = client.post("/predict", headers=hdr, data={"image": f, "language": "en", "plot_id": str(plot_id)})
            assert r.status_code == 200, r.get_data(as_text=True)
            pred = r.get_json()
            assert pred.get("scan_id") is not None
            assert pred.get("gradcam_image", "").startswith("data:image/jpeg;base64,")
            print("OK /predict persisted scan_id:", pred["scan_id"], "crop:", pred["crop"], "sev:", pred["severity"]["infected_percentage"])

            # 6. Scans list, Dashboard analytics, Recovery, Calculations, Activities, Assistant, Market, Community
            assert client.get("/api/scans", headers=hdr).status_code == 200
            dash = client.get("/api/analytics/dashboard", headers=hdr).get_json()
            assert dash["metrics"]["total_farms"] == 1 and dash["metrics"]["total_scans"] == 1
            print("OK /api/analytics/dashboard:", dash["metrics"])

            assert client.get("/api/recovery", headers=hdr).status_code == 200
            assert client.post("/api/calculations", headers=hdr, json={"is_healthy": False, "severity_level": "moderate", "area_value": 1.5, "area_unit": "acre", "tank_liters": 15, "language": "en"}).status_code == 201
            assert client.post("/api/activities", headers=hdr, json={"title": "Inspect Plot", "scheduled_date": "2026-12-22", "farm_id": farm_id, "plot_id": plot_id}).status_code == 201
            assert client.post("/api/assistant/chat", headers=hdr, json={"message": "Tomato early blight prevention", "language": "en"}).status_code == 200
            assert client.get("/api/market/prices").status_code == 200
            assert client.post("/api/community/posts", headers=hdr, json={"title": "Leaf spots", "body": "Checking preventive care", "crop_tag": "Tomato"}).status_code == 201
            assert client.post("/api/reports/generate", json={"crop": "Strawberry", "disease": "Leaf Scorch", "confidence_percentage": 99.1, "severity_percentage": 21.4, "severity_label": "Moderate", "advisory": pred["advisory"]}).status_code == 200

            # 7. RBAC: farmer forbidden from admin endpoints
            assert client.get("/api/admin/overview", headers=hdr).status_code == 403
            print("OK RBAC check (farmer blocked from /api/admin/overview with 403)")

            print("\n=== ALL KRISHIRAKSHA 2.0 BACKEND + MYSQL TESTS PASSED! ===")
    finally:
        if user_id:
            with db_conn() as conn:
                conn.execute(text("DELETE FROM users WHERE id = :uid"), {"uid": user_id})


if __name__ == "__main__":
    run()
