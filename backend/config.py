import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(BASE_DIR)


class Config:
    """Centralized configuration for KrishiRaksha Flask REST API."""

    MODEL_PATH = os.path.join(BASE_DIR, "models", "crop_disease_mobilenetv2.keras")
    CLASS_NAMES_PATH = os.path.join(BASE_DIR, "models", "class_names.json")
    UPLOAD_FOLDER = os.path.join(BASE_DIR, "temp_uploads")
    SAMPLES_DIR = os.path.join(PROJECT_ROOT, "test_samples")
    EVALUATION_RESULTS_PATH = os.path.join(BASE_DIR, "models", "evaluation_results.json")

    MAX_CONTENT_LENGTH = 16 * 1024 * 1024  # 16 MB
    ALLOWED_EXTENSIONS = {"png", "jpg", "jpeg", "webp"}

    # Confidence & Calibration (honest temperature >= 1.0, never artificial sharpening)
    CONFIDENCE_THRESHOLD = 0.65
    HIGH_CONFIDENCE_THRESHOLD = 0.80
    CALIBRATION_TEMPERATURE = 1.05
    ENABLE_TTA = True

    # Image Quality & Fake/OOD Gate Thresholds
    MIN_IMAGE_DIMENSION = 128
    BLUR_REJECT_THRESHOLD = 55.0
    BLUR_WARN_THRESHOLD = 110.0
    BRIGHTNESS_MIN = 35.0
    BRIGHTNESS_MAX = 228.0
    DETAIL_STD_MIN = 12.0
    MIN_FOLIAGE_RATIO = 0.08
    OOD_MAX_ENTROPY = 0.68
    OOD_MIN_RAW_CONFIDENCE = 0.30

    PORT = 5000
    HOST = "0.0.0.0"

