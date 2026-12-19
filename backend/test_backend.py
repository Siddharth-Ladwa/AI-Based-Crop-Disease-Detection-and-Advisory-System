import os
import io
import sys
import json
import numpy as np
import cv2

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

from app import app, load_ml_model

BACKEND_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(BACKEND_DIR)
SAMPLES_DIR = os.path.join(PROJECT_ROOT, "test_samples")


def _encode_jpg_bytes(img_bgr):
    ok, buf = cv2.imencode(".jpg", img_bgr)
    assert ok
    return io.BytesIO(buf.tobytes())


def run_tests():
    print("--- 1. Testing Model Loading ---")
    load_ml_model()

    with app.test_client() as client:
        print("\n--- 2. Testing GET /health ---")
        res = client.get("/health")
        assert res.status_code == 200
        health = json.loads(res.data.decode("utf-8"))
        print("Health:", health)
        assert health["model_loaded"] is True

        print("\n--- 3. Testing GET /classes & /samples ---")
        res_classes = client.get("/classes?lang=kn")
        assert res_classes.status_code == 200
        assert json.loads(res_classes.data.decode("utf-8"))["total_classes"] == 38

        res_samples = client.get("/samples")
        assert res_samples.status_code == 200
        samples = json.loads(res_samples.data.decode("utf-8"))["samples"]
        print("Samples:", [s["filename"] for s in samples])
        assert len(samples) >= 2

        scorch_path = os.path.join(SAMPLES_DIR, "sample_strawberry_scorch.jpg")
        apple_path = os.path.join(SAMPLES_DIR, "sample_apple_healthy.jpg")

        print("\n--- 4. Testing Real Leaf Validation ---")
        with open(scorch_path, "rb") as f:
            res_val = client.post("/validate-image", data={"image": f, "language": "en"})
        val_data = json.loads(res_val.data.decode("utf-8"))
        print("Real leaf quality score:", val_data.get("quality_score"), "metrics:", val_data.get("metrics"))
        assert res_val.status_code == 200 and val_data["valid"] is True

        print("\n--- 5. Testing Blur, Dark, Overexposed, and Fake Non-Leaf Rejection ---")
        real_img = cv2.imread(scorch_path)
        blurry_img = cv2.GaussianBlur(real_img, (35, 35), 15)
        res_blur = client.post(
            "/validate-image",
            data={"image": (_encode_jpg_bytes(blurry_img), "blurry.jpg"), "language": "en"},
        )
        print("Blurry:", res_blur.status_code, json.loads(res_blur.data.decode("utf-8"))["reason_code"])
        assert res_blur.status_code == 422

        dark_img = np.full((256, 256, 3), 12, dtype=np.uint8)
        cv2.circle(dark_img, (128, 128), 60, (18, 22, 18), -1)
        res_dark = client.post(
            "/validate-image",
            data={"image": (_encode_jpg_bytes(dark_img), "dark.jpg"), "language": "en"},
        )
        print("Dark:", res_dark.status_code, json.loads(res_dark.data.decode("utf-8"))["reason_code"])
        assert res_dark.status_code == 422

        bright_img = np.full((256, 256, 3), 252, dtype=np.uint8)
        cv2.rectangle(bright_img, (50, 50), (200, 200), (240, 240, 240), -1)
        res_bright = client.post(
            "/validate-image",
            data={"image": (_encode_jpg_bytes(bright_img), "bright.jpg"), "language": "en"},
        )
        print("Overexposed:", res_bright.status_code, json.loads(res_bright.data.decode("utf-8"))["reason_code"])
        assert res_bright.status_code == 422

        # Non-leaf fake image (high-contrast blue/red geometric scene, zero foliage)
        fake_img = np.full((256, 256, 3), 210, dtype=np.uint8)
        fake_img[:, :128] = (200, 70, 40)   # Blue block (BGR)
        fake_img[60:190, 80:210] = (50, 40, 210)  # Red block (BGR)
        cv2.line(fake_img, (0, 0), (255, 255), (255, 255, 255), 6)
        res_fake = client.post(
            "/predict",
            data={"image": (_encode_jpg_bytes(fake_img), "fake_object.jpg"), "language": "en"},
        )
        fake_json = json.loads(res_fake.data.decode("utf-8"))
        print("Fake non-leaf:", res_fake.status_code, fake_json.get("reason_code"))
        assert res_fake.status_code == 422 and fake_json.get("reason_code") == "NOT_A_LEAF"

        print("\n--- 6. Testing POST /predict (EN) with Severity & Grad-CAM ---")
        with open(scorch_path, "rb") as f:
            res_pred_en = client.post("/predict", data={"image": f, "language": "en"})
        assert res_pred_en.status_code == 200
        pred_en = json.loads(res_pred_en.data.decode("utf-8"))
        print(
            "EN Result:",
            pred_en["crop"],
            "|",
            pred_en["disease"],
            "| Conf:",
            pred_en["confidence_percentage"],
            "% | Tier:",
            pred_en["confidence_tier"],
            "| Severity:",
            pred_en["severity"],
            "| GradCAM:",
            bool(pred_en.get("gradcam_image")),
        )
        assert pred_en["raw_class"] == "Strawberry___Leaf_scorch"
        assert pred_en.get("gradcam_image", "").startswith("data:image/jpeg;base64,")

        print("\n--- 7. Testing POST /predict (KN) ---")
        with open(apple_path, "rb") as f:
            res_pred_kn = client.post("/predict", data={"image": f, "language": "kn"})
        assert res_pred_kn.status_code == 200
        pred_kn = json.loads(res_pred_kn.data.decode("utf-8"))
        print("KN Result:", pred_kn["crop"], "|", pred_kn["disease"], "| Conf:", pred_kn["confidence_percentage"], "%")
        assert pred_kn["raw_class"] == "Apple___healthy"

        print("\n--- 8. Testing /weather-risk & /dosage-calculate ---")
        res_w = client.get("/weather-risk?district=bengaluru&lang=en")
        assert res_w.status_code == 200
        print("Weather:", json.loads(res_w.data.decode("utf-8"))["risk_label"])

        res_d = client.post(
            "/dosage-calculate",
            json={"is_healthy": False, "severity_level": "moderate", "area_value": 2, "area_unit": "acre", "tank_liters": 15, "language": "en"},
        )
        assert res_d.status_code == 200
        print("Dosage:", json.loads(res_d.data.decode("utf-8"))["estimated_cost_inr"])

        print("\n--- ALL BACKEND TESTS PASSED SUCCESSFULLY! ---")


if __name__ == "__main__":
    run_tests()
