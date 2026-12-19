# KrishiRaksha (ಕೃಷಿರಕ್ಷಾ) — Complete Project Reference & Master ChatGPT Prompt

> **How to use this file:** Copy the entire contents of this file and paste it into ChatGPT, then write your custom requirements at the bottom (under *"My Requested Modifications"*). ChatGPT will have the complete architecture, every file's role, API contracts, models, UI screens, and constraints.

---

## Master Prompt Template (Paste into ChatGPT)

```text
You are a senior full-stack AI/ML + Flutter + Python Flask architect.
Below is the complete, exact technical specification of my project "KrishiRaksha (ಕೃಷಿರಕ್ಷಾ) - AI Crop Disease Detection & Advisory System".

I want you to modify/extend this project according to my requirements listed at the end while strictly preserving:
1. Bilingual support in English ('en') and Kannada ('kn', Unicode) across UI, advisories, and TTS.
2. Existing Flask REST API contracts (or cleanly extend them without breaking existing fields).
3. Cross-platform Flutter compatibility (Web + Android), including conditional web storage and responsive desktop/mobile layout.
4. All image quality & fake/non-leaf/blur/OOD safety gates so invalid images never produce fake disease diagnoses.
5. Clean, modular code with no hardcoded local user paths.

Please output exact, complete file-by-file code changes (specifying exact file paths) and any new dependencies or test updates needed.
```

---

## 1. High-Level System Architecture

```text
[Farmer Leaf Photo / Sample Leaf]
        │
        ▼
[Flutter App (mobile_app/)]  ── Web (Chrome/Edge) + Android
  ├─ Pre-flight Quality Check (POST /validate-image)
  ├─ Diagnosis Request        (POST /predict)
  ├─ Weather Outbreak Risk    (GET  /weather-risk)
  ├─ Spray Dosage Calculator  (POST /dosage-calculate)
  ├─ Crop Guide (38 classes)  (GET  /classes?lang=en|kn)
  └─ Sample Leaf Library      (GET  /samples)
        │ HTTP + Multipart / JSON (CORS enabled)
        ▼
[Python Flask REST API (backend/app.py)]  ── Port 5000
  ├─ Quality & Fake-Leaf Gate (backend/utils/image_quality.py)
  ├─ 3-View TTA + MobileNetV2 (backend/models/crop_disease_mobilenetv2.keras)
  ├─ OOD Entropy Gate         (normalized Shannon entropy + raw top confidence)
  ├─ Calibrated Confidence    (T = 1.05, tiers: high / moderate / low)
  ├─ Severity Estimator (%)   (backend/utils/severity.py)
  ├─ Grad-CAM Heatmap         (backend/utils/explainability.py)
  ├─ Agritech Modules         (backend/utils/agritech.py + Open-Meteo API)
  └─ Bilingual Advisory DB    (backend/advisory/advisory_data.py - 38 classes)
```

- **ML Model:** MobileNetV2 (ImageNet transfer learning, `(224, 224, 3)` input, 38 PlantVillage crop/disease classes across 14 species).
- **Reported Evaluation (`backend/models/evaluation_results.json`):** `92.86%` test accuracy (`0.9323` macro precision, `0.9286` macro recall, `0.9271` macro F1 across `798` test samples).
- **Runtime Ports:**
  - Backend Flask API: `http://127.0.0.1:5000` (binds `0.0.0.0:5000`)
  - Frontend Flutter Web: `http://127.0.0.1:8080` (or `http://localhost:8080`)

---

## 2. Complete File-by-File Reference

### A. Root & Documentation
| File Path | Purpose & Details |
|---|---|
| `README.md` | Master project overview, architecture diagram, PlantVillage stats, and setup guide. |
| `test_samples/sample_apple_healthy.jpg` | Sample healthy apple leaf image for testing & web Quick Demo. |
| `test_samples/sample_strawberry_scorch.jpg` | Sample diseased strawberry leaf scorch image for testing & web Quick Demo. |
| `documentation/DATASET_ANALYSIS_REPORT.md` | Dataset audit report (54,305 valid images, 38 classes, 14 crop species, 0 corrupted). |
| `documentation/dataset_report.json` | Per-class image count metadata. |
| `documentation/evaluation_results.json` | Full evaluation metrics JSON. |
| `documentation/classification_report.txt` | Per-class precision, recall, F1 text report. |
| `documentation/dataset_distribution.png` | Bar chart of 38-class distribution. |
| `documentation/training_curves.png` | Training/validation accuracy & loss curves. |
| `documentation/confusion_matrix.png` | 38-class confusion matrix plot. |

---

### B. Backend (`backend/`)

#### `backend/config.py`
Centralized `Config` class (all relative paths, no hardcoded user directories):
- `MODEL_PATH`: `backend/models/crop_disease_mobilenetv2.keras`
- `CLASS_NAMES_PATH`: `backend/models/class_names.json`
- `UPLOAD_FOLDER`: `backend/temp_uploads`
- `SAMPLES_DIR`: `test_samples/`
- `EVALUATION_RESULTS_PATH`: `backend/models/evaluation_results.json`
- `MAX_CONTENT_LENGTH`: `16 MB`, `ALLOWED_EXTENSIONS`: `{"png", "jpg", "jpeg", "webp"}`
- Inference settings: `CONFIDENCE_THRESHOLD = 0.65`, `HIGH_CONFIDENCE_THRESHOLD = 0.80`, `CALIBRATION_TEMPERATURE = 1.05`, `ENABLE_TTA = True`
- Image quality & OOD gates: `MIN_IMAGE_DIMENSION = 128`, `BLUR_REJECT_THRESHOLD = 55.0`, `BLUR_WARN_THRESHOLD = 110.0`, `BRIGHTNESS_MIN = 35.0`, `BRIGHTNESS_MAX = 228.0`, `DETAIL_STD_MIN = 12.0`, `MIN_FOLIAGE_RATIO = 0.08`, `OOD_MAX_ENTROPY = 0.68`, `OOD_MIN_RAW_CONFIDENCE = 0.30`
- Server: `HOST = "0.0.0.0"`, `PORT = 5000`

#### `backend/app.py`
Main Flask REST API server with CORS enabled for all origins:
- `GET /health`: Returns `status`, `service`, `model_loaded`, `classes_count`, `confidence_threshold`, `tta_enabled`, `tensorflow_version`, and `evaluation` summary.
- `GET /classes?lang=en|kn`: Returns all 38 classes with localized `crop`, `disease`, `is_healthy`, `raw_class`.
- `GET /samples` & `GET /samples/<filename>`: Lists and serves bundled sample leaf photos from `test_samples/`.
- `POST /validate-image`: Accepts multipart `image` + `language` (`en`/`kn`). Runs `inspect_image_quality()`. Returns HTTP `200` if valid or `422` with `reason_code`, `quality_score`, `metrics`, `checks`, `warnings`, `error`.
- `POST /predict`:
  1. Saves upload temporarily (deleted in `finally`), decodes via OpenCV, runs `inspect_image_quality()`. Rejects (`422`) if blurry/dark/glare/low-res/non-leaf.
  2. `_prepare_tta_views()`: Generates 3 views (center crop, horizontal flip, letterboxed full leaf) and runs batched `MODEL.predict`.
  3. OOD Entropy Gate: Rejects (`422`, `reason_code: "UNCERTAIN_OOD"`) if normalized Shannon entropy `> 0.68` or `raw_top_conf < 0.30`.
  4. `_calibrate_probabilities()`: Honest temperature scaling (`T = 1.05`).
  5. Returns `confidence`, `confidence_percentage`, `confidence_tier` (`high`/`moderate`/`low`), `is_low_confidence`, `raw_class`, `crop`, `disease`, `is_healthy`, `advisory`, `top_predictions` (top 3), `quality`, `severity`, and `gradcam_image` (base64 JPEG data URI).
- `GET /weather-risk?district=...&lat=...&lon=...&is_healthy=...&lang=...`: Returns 24h Open-Meteo weather + fungal/bacterial spread risk score & rain-free spray window.
- `POST /dosage-calculate`: Accepts JSON `{is_healthy, severity_level, area_value, area_unit, tank_liters, language}` and returns water volume, tank count, per-tank ml, and ₹ cost range.

#### `backend/utils/image_quality.py`
- `compute_foliage_mask(img_bgr)`: HSV segmentation for green, chlorotic yellow, and necrotic brown leaf tissue + morphological open/close.
- `inspect_image_quality(img_bgr, config, lang)`: Checks resolution (`>=128px`), brightness (`35..228`), glare ratio (`<=0.40`), grayscale std (`>=12`), Laplacian blur (`>=55`), and overall + center-frame foliage ratio (`NOT_A_LEAF`). Returns `quality_score` (`0–100`), `checks` map, `metrics` map, `warnings`, and localized bilingual messages.

#### `backend/utils/severity.py`
- `estimate_leaf_severity(img_bgr, is_healthy, lang)`: Computes `% infected leaf area` within the foliage mask and classifies into `healthy`, `mild` (`<10%`), `moderate` (`10–30%`), or `severe` (`>30%`) with localized labels.

#### `backend/utils/explainability.py`
- `generate_gradcam_overlay(model, img_resized_rgb, img_preprocessed, class_index)`: Extracts gradients from the last 4D conv layer of the nested MobileNetV2 base model using `tf.GradientTape`, blends `COLORMAP_JET` over the leaf image, and returns `data:image/jpeg;base64,...`.

#### `backend/utils/agritech.py`
- `DISTRICTS`: Coordinates for 12 agricultural regions (Bengaluru, Mysuru, Mandya, Hassan, Shivamogga, Hubballi-Dharwad, Belagavi, Kalaburagi, Tumakuru, Mangaluru, Raichur, Pune).
- `get_weather_outbreak_risk(...)`: Queries Open-Meteo free forecast API (5s timeout, graceful `offline_estimate` fallback) and computes disease spread risk (`0–100`) and spray timing advice.
- `calculate_spray_dosage(...)`: Converts `acre` / `gunta` / `hectare`, computes total water (L), sprayer tank count, per-tank ml, total formulation ml, ₹ cost estimate, and safety note.

#### `backend/advisory/`
- `advisory_data.py`: Merges `ORCHARD_CROPS`, `VINE_FIELD_CROPS`, `SOLANACEOUS_CROPS` into `ADVISORY_DB` (38 classes) and exposes `get_advisory_for_class(raw_class, lang)`. Each entry has `_en` and `_kn` fields for `crop`, `disease`, `overview`, `symptoms`, `causes`, `spread`, `prevention`, `treatment`, `precautions`, plus `is_healthy`.
- `crops_orchard.py`, `crops_solanaceous.py`, `crops_vine_field.py`: Bilingual agronomic knowledge bases.

#### `backend/models/` & `backend/requirements.txt` & `backend/test_backend.py`
- `crop_disease_mobilenetv2.keras`: Saved Keras MobileNetV2 model.
- `class_names.json`: Ordered list of 38 class keys.
- `model_config.json`, `evaluation_results.json`, `training_history.json`, `test_split.json`: Training & evaluation artifacts.
- `requirements.txt`: `flask>=3.0.0`, `flask-cors>=4.0.0`, `tensorflow>=2.15.0`, `keras>=3.0.0`, `numpy>=1.24.0`, `opencv-python>=4.8.0`, `scikit-learn>=1.3.0`, `matplotlib>=3.8.0`, `pillow>=10.0.0`.
- `test_backend.py`: Automated integration test suite testing `/health`, `/classes`, `/samples`, real leaf validation, blur/dark/overexposed/fake non-leaf rejections (`422`), `/predict` EN & KN (including severity & Grad-CAM), `/weather-risk`, and `/dosage-calculate`.

---

### C. ML Training Pipeline (`ml_training/`)
| File Path | Purpose & Details |
|---|---|
| `ml_training/analyze_dataset.py` | Scans PlantVillage folder (via `PLANTVILLAGE_DIR` env var), verifies PIL integrity, generates `dataset_report.json` & `dataset_distribution.png`. |
| `ml_training/preprocess.py` | Stratified 70/15/15 train/val/test split + `tf.data` pipeline with `224x224` resize, augmentation, and MobileNetV2 `preprocess_input`. |
| `ml_training/train.py` | Builds MobileNetV2 + `GlobalAveragePooling2D` + `BatchNormalization` + `Dense(256)` + `Dropout(0.4)` + `Dense(38, softmax)` and runs 2-phase transfer learning + fine-tuning. |
| `ml_training/fast_retrain.py` | Feature-cached fast CPU retraining pipeline (140 samples/class). |
| `ml_training/evaluate.py` | Evaluates held-out test split, outputs confusion matrix & `evaluation_results.json`. |
| `ml_training/predict.py` | Standalone CLI (`python ml_training/predict.py --image <path>`) outputting JSON prediction. |

---

### D. Flutter Frontend (`mobile_app/`)

#### Configuration & Entry
- `mobile_app/pubspec.yaml`: Dependencies: `flutter`, `flutter_localizations`, `cupertino_icons`, `http`, `image_picker`, `permission_handler`, `sqflite`, `path_provider`, `path`, `speech_to_text`, `flutter_tts`.
- `mobile_app/lib/main.dart`: `CropDiseaseApp` (`MaterialApp` with `ValueListenableBuilder<Locale>` on `LocaleManager`, Material 3 green theme `#2E7D32`, `AppLocalizationsDelegate`, starts at `SplashScreen`).
- `mobile_app/lib/localization/app_localizations.dart`: Full English & Kannada UI string dictionary (`AppLocalizations` + `AppLocalizationsDelegate`).

#### Data Models (`mobile_app/lib/models/`)
- `prediction_result.dart`: `PredictionResult` (`status`, `isLowConfidence`, `confidenceTier`, `confidence`, `confidencePercentage`, `rawClass`, `crop`, `disease`, `isHealthy`, `language`, `advisory`, `warning`, `topPredictions`, `quality`, `severity`, `gradcamImage`), `QualityReport`, `SeverityInfo`, `AlternativePrediction`.
- `advisory_model.dart`: `AdvisoryModel` mapping backend advisory JSON + `toSpeechText(language)` formatter for TTS.
- `history_item.dart`: `HistoryItem` (`id`, `imagePath`, `crop`, `disease`, `confidence`, `dateTime`, `language`, `isHealthy`, `advisoryJson`, `severityPercentage`, `plotName`).

#### Services (`mobile_app/lib/services/`)
- `web_storage.dart` + `web_storage_web.dart` + `web_storage_stub.dart`: Conditional export wrapping `window.localStorage` on web and in-memory fallback on non-web targets.
- `locale_manager.dart`: Persists `krishiraksha_lang` and `krishiraksha_onboarded` flags; exposes `localeNotifier`, `setLocale()`, `toggleLocale()`.
- `api_service.dart`: Singleton HTTP client (`baseUrl` persisted under `krishiraksha_api_url`, auto-detects `Uri.base.host:5000` on web, `10.0.2.2:5000` on Android, `127.0.0.1:5000` otherwise). Methods: `checkHealth()`, `validateImage()`, `predictDisease()`, `fetchSamples()`, `fetchSampleBytes()`, `fetchWeatherRisk()`, `calculateDosage()`, `fetchClasses()`.
- `database_helper.dart`: Persistent history storage — `localStorage` (`krishiraksha_history_v1`, max 50 items) on web; SQLite v2 (`crop_disease_history.db`) on mobile.
- `tts_service.dart`: Bilingual `flutter_tts` engine with voice discovery, sentence chunking, and **1.0x** speech rate (`setSpeechRate(1.0)`) for both Kannada and English.
- `speech_text_sanitizer.dart`: Cleans markdown/punctuation and expands agricultural units (`g/L`, `ml/L`, `%`, `WP`) for natural TTS readout.
- `stt_service.dart`: Speech-to-Text wrapper using `speech_to_text`.

#### Reusable Widgets (`mobile_app/lib/widgets/`)
- `responsive_container.dart`: Centers content with `ConstrainedBox(maxWidth: 1040)` for web/desktop while keeping mobile full-width.
- `audio_player_widget.dart`: Play/stop TTS button synchronized via `TtsService.instance.currentPlayingId`.
- `status_badge.dart`: Healthy (green) / Diseased (red/orange) status chip.
- `custom_card.dart`: Reusable styled card container.

#### Screens (`mobile_app/lib/screens/`)
| Screen File | Functionality |
|---|---|
| `splash_screen.dart` | Deep green animated splash; routes returning users to `HomeDashboardScreen` (1.2s) and first-time users to `LanguageSelectionScreen` (2s). |
| `language_selection_screen.dart` | High-contrast Kannada / English radio cards; persists choice and navigates to `HomeDashboardScreen`. |
| `home_dashboard_screen.dart` | Main portal: live backend status badge, top-bar language toggle, Camera Scan, Gallery Upload, Smart Agritech Tools hub, History, About, and 14-crop grid. |
| `image_upload_screen.dart` | Camera/Gallery picker, Quick Demo sample leaf strip (`/samples`), automatic pre-flight `/validate-image` Quality Score (`0–100`) with 4 check chips (`Sharpness`, `Lighting`, `Leaf Detected`, `Resolution`), and `/predict` submission. |
| `prediction_result_screen.dart` | Leaf photo with **Original vs AI Heatmap (Grad-CAM)** toggle, Status & Confidence Tier badge, **Infected Leaf Area (Severity %)** gauge, Diagnosis & TTS Audio card, 1-tap **Spray Dosage & Cost** / **Weather Spray Risk** buttons, and Top-3 alternative predictions. |
| `farmer_advisory_screen.dart` | 4-tab bilingual advisory (`Overview`, `Symptoms`, `Causes & Spread`, `Treatment & Prevention`) + TTS audio bar. |
| `agritech_tools_screen.dart` | 4-tab hub: (1) **Weather Risk** (12 districts + Open-Meteo), (2) **Spray Dosage & ₹ Cost Calculator**, (3) **Recovery Tracker** (groups scans by crop & tracks severity delta), (4) **Searchable 38-Class Crop Guide**. |
| `history_screen.dart` | Displays saved scans with delete/clear actions and tap-to-review advisory. |
| `about_screen.dart` | Project overview, ML specs, TTS voice diagnostics + Android Kannada TTS setup guide, and editable Backend Server URL. |

#### Tests (`mobile_app/test/`)
- `tts_sanitizer_test.dart`: 5 unit tests for English/Kannada TTS sanitization and unit expansions.
- `widget_test.dart`: App smoke test.
- `test_tts_verification.dart`: TTS verification script.

---

## 3. My Requested Modifications (Fill This Before Sending to ChatGPT)

```text
[Write the changes you want here — for example:]
- New features / modules to add:
- UI / design / color / layout changes:
- ML / accuracy / validation changes:
- Database / authentication / deployment changes:
```
