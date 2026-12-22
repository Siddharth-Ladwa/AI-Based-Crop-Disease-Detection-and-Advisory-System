# -*- coding: utf-8 -*-
"""
KrishiRaksha (ಕೃಷಿರಕ್ಷಾ) - Real-World Crop Disease Detection & Advisory API.
Features:
- Multi-gate image quality & fake/non-leaf rejection (blur, exposure, foliage, OOD entropy)
- Test-Time Augmentation (TTA) & honest probability calibration
- Leaf severity (%) estimation & Grad-CAM visual explainability
- Weather-aware outbreak risk & smart spray dosage calculator
"""

import os
import sys
import json
import uuid
import logging
from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
from werkzeug.utils import secure_filename
import numpy as np
import cv2
import tensorflow as tf
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input

current_dir = os.path.dirname(os.path.abspath(__file__))
if current_dir not in sys.path:
    sys.path.insert(0, current_dir)

from config import Config
from advisory.advisory_data import get_advisory_for_class
from utils.image_quality import inspect_image_quality
from utils.severity import estimate_leaf_severity
from utils.explainability import generate_gradcam_overlay
from utils.agritech import get_weather_outbreak_risk, calculate_spray_dosage, DISTRICTS
from krishi_api import register_v2_blueprints
from krishi_api.db import check_db_health, db_conn
from krishi_api.routes_scans import persist_scan_to_db
from krishi_api.auth import get_current_user
from krishi_api import gemini_service
from sqlalchemy import text

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")

app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = Config.MAX_CONTENT_LENGTH
_cors_origins = [o.strip() for o in os.environ.get("CORS_ORIGINS", "http://localhost:5173,http://127.0.0.1:5173,http://localhost:8080,http://127.0.0.1:8080").split(",") if o.strip()]
CORS(app, resources={r"/*": {"origins": _cors_origins}}, supports_credentials=True)
register_v2_blueprints(app)
os.makedirs(Config.UPLOAD_FOLDER, exist_ok=True)


@app.after_request
def add_cors_headers(response):
    origin = request.headers.get("Origin")
    if origin in _cors_origins:
        response.headers["Access-Control-Allow-Origin"] = origin
        response.headers["Access-Control-Allow-Credentials"] = "true"
    else:
        response.headers.setdefault("Access-Control-Allow-Origin", "*")
    response.headers["Access-Control-Allow-Methods"] = "GET, POST, PUT, DELETE, OPTIONS"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type, Authorization, X-Requested-With, Accept"
    return response


MODEL = None
CLASS_NAMES = []


def allowed_file(filename):
    return "." in filename and filename.rsplit(".", 1)[1].lower() in Config.ALLOWED_EXTENSIONS


def load_ml_model():
    global MODEL, CLASS_NAMES
    if MODEL is None:
        if os.path.exists(Config.MODEL_PATH):
            logging.info("Loading trained model from: %s", Config.MODEL_PATH)
            MODEL = tf.keras.models.load_model(Config.MODEL_PATH)
            logging.info("Trained model loaded successfully.")
        else:
            logging.warning("Model file not found at %s.", Config.MODEL_PATH)

    if not CLASS_NAMES and os.path.exists(Config.CLASS_NAMES_PATH):
        with open(Config.CLASS_NAMES_PATH, "r", encoding="utf-8") as f:
            CLASS_NAMES = json.load(f)
        logging.info("Loaded %d class names.", len(CLASS_NAMES))


load_ml_model()


def _prepare_tta_views(img_rgb):
    """
    Prepares 3 views for Test-Time Augmentation:
    1. Aspect-preserving center crop (224x224)
    2. Horizontally flipped center crop (224x224)
    3. Full-frame letterboxed resize (preserves edge lesions)
    Returns (batch_preprocessed, primary_224_rgb).
    """
    h, w = img_rgb.shape[:2]
    scale = 224.0 / min(h, w)
    new_h, new_w = int(round(h * scale)), int(round(w * scale))
    img_scaled = cv2.resize(img_rgb, (new_w, new_h), interpolation=cv2.INTER_LINEAR)
    sy = max(0, (new_h - 224) // 2)
    sx = max(0, (new_w - 224) // 2)
    center_crop = img_scaled[sy : sy + 224, sx : sx + 224]
    if center_crop.shape[0] != 224 or center_crop.shape[1] != 224:
        center_crop = cv2.resize(center_crop, (224, 224), interpolation=cv2.INTER_LINEAR)

    flipped = cv2.flip(center_crop, 1)

    # Letterbox full image to 224x224
    fit_scale = 224.0 / max(h, w)
    fh, fw = max(1, int(round(h * fit_scale))), max(1, int(round(w * fit_scale)))
    fitted = cv2.resize(img_rgb, (fw, fh), interpolation=cv2.INTER_LINEAR)
    pad_top = (224 - fh) // 2
    pad_bottom = 224 - fh - pad_top
    pad_left = (224 - fw) // 2
    pad_right = 224 - fw - pad_left
    letterbox = cv2.copyMakeBorder(fitted, pad_top, pad_bottom, pad_left, pad_right, cv2.BORDER_REFLECT_101)

    batch = np.stack([center_crop, flipped, letterbox], axis=0).astype(np.float32)
    return preprocess_input(batch), center_crop


def _calibrate_probabilities(raw_probs, temperature):
    """Applies honest temperature scaling (T >= 1.0) without artificial inflation."""
    t = max(1.0, float(temperature))
    logits = np.log(np.maximum(raw_probs, 1e-7)) / t
    exp_logits = np.exp(logits - np.max(logits))
    return exp_logits / np.sum(exp_logits)


def _decode_uploaded_image(file_storage):
    file_bytes = file_storage.read()
    file_storage.seek(0)
    nparr = np.frombuffer(file_bytes, np.uint8)
    return cv2.imdecode(nparr, cv2.IMREAD_COLOR)


@app.route("/health", methods=["GET"])
def health_check():
    load_ml_model()
    eval_summary = {}
    if os.path.exists(Config.EVALUATION_RESULTS_PATH):
        try:
            with open(Config.EVALUATION_RESULTS_PATH, "r", encoding="utf-8") as f:
                ev = json.load(f)
            eval_summary = {
                "testing_accuracy": ev.get("testing_accuracy"),
                "f1_score_macro": ev.get("f1_score_macro"),
            }
        except Exception:
            pass

    db_ok, _ = check_db_health()
    return jsonify({
        "status": "healthy",
        "service": "KrishiRaksha Crop Disease Detection API",
        "model_loaded": MODEL is not None,
        "db_connected": db_ok,
        "classes_count": len(CLASS_NAMES),
        "confidence_threshold": Config.CONFIDENCE_THRESHOLD,
        "tta_enabled": Config.ENABLE_TTA,
        "tensorflow_version": tf.__version__,
        "evaluation": eval_summary,
    }), 200


@app.route("/classes", methods=["GET"])
def get_classes():
    load_ml_model()
    lang = request.args.get("lang", "en").lower()

    classes_list = []
    for cls in CLASS_NAMES:
        adv = get_advisory_for_class(cls, lang=lang)
        classes_list.append({
            "raw_class": cls,
            "crop": adv["crop"],
            "disease": adv["disease"],
            "is_healthy": adv["is_healthy"],
        })

    return jsonify({
        "status": "success",
        "total_classes": len(classes_list),
        "language": lang,
        "classes": classes_list,
    }), 200


@app.route("/samples", methods=["GET"])
def list_samples():
    """Lists bundled sample leaf images for quick testing on Web/Mobile."""
    if not os.path.isdir(Config.SAMPLES_DIR):
        return jsonify({"status": "success", "samples": []}), 200
    items = []
    for fname in sorted(os.listdir(Config.SAMPLES_DIR)):
        if allowed_file(fname):
            label = os.path.splitext(fname)[0].replace("sample_", "").replace("_", " ").title()
            items.append({"filename": fname, "label": label, "url": f"/samples/{fname}"})
    return jsonify({"status": "success", "samples": items}), 200


@app.route("/samples/<path:filename>", methods=["GET"])
def serve_sample(filename):
    safe_name = os.path.basename(filename)
    return send_from_directory(Config.SAMPLES_DIR, safe_name)


@app.route("/validate-image", methods=["POST"])
def validate_image():
    lang = request.form.get("language", "en").lower()
    if lang not in ("en", "kn"):
        lang = "en"

    if "image" not in request.files:
        return jsonify({"valid": False, "reason_code": "NO_FILE", "error": "No image file provided."}), 400

    file = request.files["image"]
    if file.filename == "":
        return jsonify({"valid": False, "reason_code": "EMPTY_FILENAME", "error": "Empty filename."}), 400

    if not allowed_file(file.filename):
        return jsonify({
            "valid": False,
            "reason_code": "INVALID_FORMAT",
            "error": f"Invalid file format. Supported: {', '.join(sorted(Config.ALLOWED_EXTENSIONS))}",
        }), 400

    img_bgr = _decode_uploaded_image(file)
    report = inspect_image_quality(img_bgr, Config, lang=lang)
    status_code = 200 if report["valid"] else 422
    return jsonify(report), status_code


def _build_gemini_fallback_response(gem_res, gem_provider, img_bgr, quality_report, lang):
    if gem_res.get("is_plant_leaf") is False:
        return jsonify({
            "status": "rejected",
            "reason_code": "NOT_A_LEAF",
            "message": gem_res.get("reason") or (
                "ಈ ಚಿತ್ರದಲ್ಲಿ ಬೆಳೆ ಎಲೆ ಕಂಡುಬಂದಿಲ್ಲ." if lang == "kn" else "No crop leaf detected in this image."
            ),
            "quality": quality_report,
        }), 422
    gem_conf = float(min(85.0, max(35.0, float(gem_res.get("confidence_percentage", 60)))))
    is_h = bool(gem_res.get("is_healthy", False))
    severity = estimate_leaf_severity(img_bgr, is_healthy=is_h, lang=lang)
    fallback_adv = {
        "crop": str(gem_res.get("crop", "Unknown Crop")),
        "disease": str(gem_res.get("disease", "Preliminary Analysis")),
        "is_healthy": is_h,
        "overview": str(gem_res.get("overview", "")),
        "symptoms": str(gem_res.get("symptoms", "")),
        "causes": str(gem_res.get("causes", "")),
        "spread": str(gem_res.get("spread", "")),
        "prevention": str(gem_res.get("prevention", "")),
        "treatment": str(gem_res.get("treatment", "")),
        "precautions": str(gem_res.get("precautions", "")),
    }
    notice = (
        "ಈ ಬೆಳೆ/ರೋಗವು 38 ಮುಖ್ಯ ವರ್ಗಗಳಲ್ಲಿ ಇಲ್ಲದ ಕಾರಣ Gemini AI ದೃಷ್ಟಿ ವಿಶ್ಲೇಷಣೆಯ ಪ್ರಾಥಮಿಕ ಫಲಿತಾಂಶ ನೀಡಲಾಗಿದೆ. ನಿಖರತೆಗಾಗಿ ಕೃಷಿ ಅಧಿಕಾರಿಯನ್ನು ಸಂಪರ್ಕಿಸಿ."
        if lang == "kn"
        else "This leaf was outside the core 38 PlantVillage classes (or differed from the model's guess), so Gemini AI Vision provided a preliminary analysis. Verify with a local agricultural expert."
    )
    return jsonify({
        "status": "success",
        "prediction_source": "gemini_vision_fallback",
        "ai_provider": gem_provider,
        "is_low_confidence": True,
        "confidence_tier": "moderate" if gem_conf >= 65 else "low",
        "confidence_threshold": Config.CONFIDENCE_THRESHOLD,
        "confidence": round(gem_conf / 100.0, 4),
        "confidence_percentage": round(gem_conf, 2),
        "raw_class": f"gemini_fallback___{fallback_adv['crop']}",
        "crop": fallback_adv["crop"],
        "disease": fallback_adv["disease"],
        "is_healthy": is_h,
        "language": lang,
        "advisory": fallback_adv,
        "warning": notice,
        "top_predictions": [{
            "class_name": "gemini_fallback",
            "crop": fallback_adv["crop"],
            "disease": fallback_adv["disease"],
            "confidence_percentage": round(gem_conf, 2),
        }],
        "quality": quality_report,
        "severity": severity,
        "gradcam_image": None,
    }), 200


@app.route("/predict", methods=["POST"])
def predict():
    load_ml_model()
    if MODEL is None or not CLASS_NAMES:
        return jsonify({
            "status": "error",
            "message": "Machine learning model is currently not loaded.",
        }), 503

    lang = request.form.get("language", "en").lower()
    if lang not in ("en", "kn"):
        lang = "en"

    if "image" not in request.files:
        return jsonify({"status": "error", "reason_code": "NO_FILE", "message": "No image file provided."}), 400

    file = request.files["image"]
    if file.filename == "":
        return jsonify({"status": "error", "reason_code": "EMPTY_FILENAME", "message": "Empty filename."}), 400

    if not allowed_file(file.filename):
        return jsonify({
            "status": "error",
            "reason_code": "INVALID_FORMAT",
            "message": f"Unsupported format. Allowed: {', '.join(sorted(Config.ALLOWED_EXTENSIONS))}",
        }), 400

    temp_path = None
    try:
        base_name = secure_filename(os.path.basename(file.filename)) or "upload.jpg"
        temp_path = os.path.join(Config.UPLOAD_FOLDER, f"{uuid.uuid4().hex}_{base_name}")
        file.save(temp_path)

        img_bgr = cv2.imread(temp_path)
        quality_report = inspect_image_quality(img_bgr, Config, lang=lang)
        if not quality_report["valid"]:
            return jsonify({
                "status": "rejected",
                "reason_code": quality_report["reason_code"],
                "message": quality_report["error"],
                "quality": quality_report,
            }), 422

        img_rgb = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2RGB)
        batch_preprocessed, primary_224_rgb = _prepare_tta_views(img_rgb)

        if Config.ENABLE_TTA:
            tta_preds = MODEL.predict(batch_preprocessed, verbose=0)
            raw_probs = np.mean(tta_preds, axis=0)
        else:
            raw_probs = MODEL.predict(batch_preprocessed[:1], verbose=0)[0]

        # Out-of-Distribution (OOD) / Fake-Leaf Entropy Gate on raw softmax
        safe_probs = np.maximum(raw_probs, 1e-9)
        norm_entropy = float(-np.sum(safe_probs * np.log(safe_probs)) / np.log(len(CLASS_NAMES)))
        raw_top_conf = float(np.max(raw_probs))

        is_ood = norm_entropy > Config.OOD_MAX_ENTROPY or raw_top_conf < Config.OOD_MIN_RAW_CONFIDENCE
        verify_with_ai = request.form.get("verify_with_ai", "false").lower() == "true"

        if is_ood:
            if gemini_service.is_configured():
                try:
                    with open(temp_path, "rb") as _gf:
                        gem_bytes = _gf.read()
                    mime = file.mimetype or "image/jpeg"
                    gem_res, gem_provider = gemini_service.analyze_unknown_leaf_image(gem_bytes, mime_type=mime, lang=lang)
                    if isinstance(gem_res, dict):
                        return _build_gemini_fallback_response(gem_res, gem_provider, img_bgr, quality_report, lang)
                except Exception as gem_exc:
                    logging.warning("Gemini Vision fallback failed: %s", gem_exc)

            ood_msg = (
                "ಚಿತ್ರವು ಸ್ಪಷ್ಟವಾದ ಬೆಳೆ ಎಲೆಯಂತೆ ಕಾಣುತ್ತಿಲ್ಲ ಅಥವಾ ಅಪರಿಚಿತವಾಗಿದೆ. ದಯವಿಟ್ಟು ಎಲೆಯ ಹತ್ತಿರದ, ಸ್ಪಷ್ಟವಾದ ಫೋಟೋವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ."
                if lang == "kn"
                else "The image does not match a recognizable crop leaf clearly (high uncertainty). Please upload a close-up photo of a single plant leaf."
            )
            return jsonify({
                "status": "rejected",
                "reason_code": "UNCERTAIN_OOD",
                "message": ood_msg,
                "quality": quality_report,
                "ood_metrics": {
                    "normalized_entropy": round(norm_entropy, 3),
                    "raw_top_confidence": round(raw_top_conf, 3),
                },
            }), 422

        calibrated_preds = _calibrate_probabilities(raw_probs, Config.CALIBRATION_TEMPERATURE)

        top_indices = np.argsort(calibrated_preds)[::-1][:3]
        top_idx = int(top_indices[0])
        top_confidence = float(calibrated_preds[top_idx])
        top_raw_class = CLASS_NAMES[top_idx]

        # Hybrid species check: when MobileNetV2 raw confidence < 0.85 (or user requests AI verification),
        # ask Gemini Vision to verify the leaf isn't an unseen crop (e.g. Mango, Banana, Paddy, Chilli)
        if (raw_top_conf < 0.85 or verify_with_ai) and gemini_service.is_configured():
            try:
                with open(temp_path, "rb") as _gf:
                    gem_bytes = _gf.read()
                mime = file.mimetype or "image/jpeg"
                gem_res, gem_provider = gemini_service.analyze_unknown_leaf_image(gem_bytes, mime_type=mime, lang=lang)
                if isinstance(gem_res, dict):
                    if gem_res.get("is_plant_leaf") is False:
                        return _build_gemini_fallback_response(gem_res, gem_provider, img_bgr, quality_report, lang)
                    mv2_species = top_raw_class.split("___")[0].replace("_", " ").replace(",", " ").lower().split()[0]
                    gem_crop = str(gem_res.get("crop", "")).lower()
                    if gem_crop and mv2_species not in gem_crop and gem_crop.split()[0] not in top_raw_class.lower():
                        return _build_gemini_fallback_response(gem_res, gem_provider, img_bgr, quality_report, lang)
            except Exception as gem_exc:
                logging.warning("Gemini hybrid species check skipped: %s", gem_exc)

        top_alternatives = []
        for idx in top_indices:
            idx = int(idx)
            cls_name = CLASS_NAMES[idx]
            adv_item = get_advisory_for_class(cls_name, lang=lang)
            top_alternatives.append({
                "class_name": cls_name,
                "crop": adv_item["crop"],
                "disease": adv_item["disease"],
                "confidence_percentage": round(float(calibrated_preds[idx]) * 100, 2),
            })

        advisory = get_advisory_for_class(top_raw_class, lang=lang)
        is_low_confidence = top_confidence < Config.CONFIDENCE_THRESHOLD

        if top_confidence >= Config.HIGH_CONFIDENCE_THRESHOLD:
            confidence_tier = "high"
        elif top_confidence >= Config.CONFIDENCE_THRESHOLD:
            confidence_tier = "moderate"
        else:
            confidence_tier = "low"

        if lang == "kn":
            low_conf_msg = "ರೋಗವನ್ನು ಪೂರ್ಣ ಖಚಿತತೆಯಿಂದ ಗುರುತಿಸಲು ಸಾಧ್ಯವಾಗಿಲ್ಲ. ಪ್ರಾಥಮಿಕ ಸಲಹೆಗಳನ್ನು ಕೆಳಗೆ ನೀಡಲಾಗಿದೆ; ಉತ್ತಮ ನಿಖರತೆಗಾಗಿ ಸ್ಪಷ್ಟವಾದ ಎಲೆಯ ಫೋಟೋವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ."
        else:
            low_conf_msg = "Moderate/low confidence prediction. Preliminary diagnosis and advisory are shown below—consider retaking a closer, well-lit leaf photo."

        severity = estimate_leaf_severity(img_bgr, is_healthy=advisory["is_healthy"], lang=lang)
        gradcam_uri = generate_gradcam_overlay(MODEL, primary_224_rgb, batch_preprocessed[:1], top_idx)

        result_payload = {
            "status": "success",
            "is_low_confidence": is_low_confidence,
            "confidence_tier": confidence_tier,
            "confidence_threshold": Config.CONFIDENCE_THRESHOLD,
            "confidence": round(top_confidence, 4),
            "confidence_percentage": round(top_confidence * 100, 2),
            "raw_class": top_raw_class,
            "crop": advisory["crop"],
            "disease": advisory["disease"],
            "is_healthy": advisory["is_healthy"],
            "language": lang,
            "advisory": advisory,
            "warning": low_conf_msg if is_low_confidence else None,
            "top_predictions": top_alternatives,
            "quality": quality_report,
            "severity": severity,
            "gradcam_image": gradcam_uri,
        }

        try:
            with open(temp_path, "rb") as _rf:
                raw_bytes = _rf.read()
            scan_id = persist_scan_to_db(
                result_payload,
                raw_bytes,
                filename=base_name,
                plot_id=request.form.get("plot_id"),
                crop_cycle_id=request.form.get("crop_cycle_id"),
            )
            if scan_id is not None:
                result_payload["scan_id"] = scan_id
        except Exception:
            pass

        return jsonify(result_payload), 200

    except Exception as exc:
        logging.error("Inference error: %s", exc, exc_info=True)
        return jsonify({"status": "error", "message": f"Server inference error: {exc}"}), 500
    finally:
        if temp_path and os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except Exception:
                pass


@app.route("/weather-risk", methods=["GET"])
def weather_risk():
    lang = request.args.get("lang", "en").lower()
    district = request.args.get("district", "bengaluru")
    lat = request.args.get("lat", type=float)
    lon = request.args.get("lon", type=float)
    is_healthy = request.args.get("is_healthy", "false").lower() == "true"

    data = get_weather_outbreak_risk(
        district=district,
        lat=lat,
        lon=lon,
        is_healthy=is_healthy,
        lang=lang,
    )
    try:
        user = get_current_user()
        with db_conn() as conn:
            conn.execute(
                text(
                    "INSERT INTO weather_records (user_id, district, temperature_c, humidity_pct, wind_kmh, rain_prob_24h, risk_score, risk_level, source, spray_window_advice) "
                    "VALUES (:uid, :d, :t, :h, :w, :rp, :rs, :rl, :src, :adv)"
                ),
                {
                    "uid": user["id"] if user else None,
                    "d": district,
                    "t": data["temperature_c"],
                    "h": data["humidity_pct"],
                    "w": data["wind_kmh"],
                    "rp": data["rain_prob_24h"],
                    "rs": data["risk_score"],
                    "rl": data["risk_level"],
                    "src": data["source"],
                    "adv": data["spray_window_advice"],
                },
            )
    except Exception:
        pass
    data["available_districts"] = [
        {"key": k, "name": v["name_kn"] if lang == "kn" else v["name_en"]}
        for k, v in DISTRICTS.items()
    ]
    return jsonify({"status": "success", **data}), 200


@app.route("/dosage-calculate", methods=["POST"])
def dosage_calculate():
    payload = request.get_json(silent=True) or {}
    lang = str(payload.get("language", "en")).lower()
    res = calculate_spray_dosage(
        is_healthy=bool(payload.get("is_healthy", False)),
        severity_level=str(payload.get("severity_level", "moderate")),
        area_value=float(payload.get("area_value", 1.0)),
        area_unit=str(payload.get("area_unit", "acre")),
        tank_liters=float(payload.get("tank_liters", 15.0)),
        lang=lang,
    )
    return jsonify({"status": "success", **res}), 200


if __name__ == "__main__":
    logging.info("Starting Flask Crop Disease Advisory Server on http://%s:%s ...", Config.HOST, Config.PORT)
    app.run(host=Config.HOST, port=Config.PORT, debug=False)
