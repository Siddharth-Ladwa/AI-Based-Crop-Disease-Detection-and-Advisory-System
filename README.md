# KrishiRaksha (ಕೃಷಿರಕ್ಷಾ) - AI-Based Crop Disease Detection and Advisory System

An integrated, professional, end-to-end Agricultural Technology application designed to empower farmers with real-time crop disease diagnosis and bilingual (English & Kannada) agronomic advisory.

Powered by a **MobileNetV2 Transfer Learning Neural Network** trained on the **PlantVillage dataset**, served via a **Python Flask REST API**, and integrated with a **Flutter & Dart Mobile Application** with local offline SQLite history, Text-to-Speech (TTS), and Speech-to-Text (STT).

---

## 🌾 System Architecture

```
                       [ Farmer Leaf Photograph ]
                                   │
                                   ▼
                   ┌───────────────────────────────┐
                   │    Flutter Mobile App (UI)    │
                   │  - Camera / Gallery Picker    │
                   │  - Kannada & English Unicode  │
                   │  - Offline SQLite History     │
                   │  - Speech Engine (TTS / STT)  │
                   └───────────────┬───────────────┘
                                   │ HTTP POST (Multipart)
                                   ▼
                   ┌───────────────────────────────┐
                   │     Flask REST API Backend    │
                   │  - OpenCV Preprocessing (224) │
                   │  - Image Validation & Bounds  │
                   │  - Singleton Model Loader     │
                   │  - Low Confidence (<70%) Gate │
                   └───────────────┬───────────────┘
                                   │
                                   ▼
                   ┌───────────────────────────────┐
                   │ MobileNetV2 Neural Classifier │
                   │  - ImageNet Pretrained Weights│
                   │  - 38 Plant Classes           │
                   │  - Softmax Multiclass Head    │
                   └───────────────┬───────────────┘
                                   │
                                   ▼
                   ┌───────────────────────────────┐
                   │   Agronomic Advisory Engine   │
                   │  - Symptoms & Pathogen Causes │
                   │  - Prevention & Cultural Acts │
                   │  - Safe Chemical Treatments   │
                   │  - Text-to-Speech Playback    │
                   └───────────────────────────────┘
```

---

## 📊 1. PlantVillage Dataset Analysis Report

The raw color images of the PlantVillage dataset located at `D:\Downloads\PlantVillage-Dataset-master\PlantVillage-Dataset-master\raw\color` were rigorously analyzed without modifying original source files.

| Metric | Measured Value |
|---|---|
| **Total Crop Categories** | **14 Species** (Apple, Blueberry, Cherry, Corn, Grape, Orange, Peach, Pepper Bell, Potato, Raspberry, Soybean, Squash, Strawberry, Tomato) |
| **Total Classes** | **38 Classes** (26 Disease Classes + 12 Healthy Classes) |
| **Total Usable Images** | **54,305 Valid Images** |
| **Corrupted / Damaged Images** | **0 Images** (100% verified via PIL) |
| **Class Imbalance** | Min: 152 images (`Potato___healthy`) <br> Max: 5,507 images (`Orange___Citrus_greening`) <br> Mean: 1,429.08 images <br> Ratio: 36.23x |

Visual artifacts generated:
- `documentation/dataset_distribution.png`: Complete bar chart of all 38 classes (Healthy in green, Diseased in red).
- `documentation/dataset_report.json`: JSON metadata with counts per class.
- `documentation/DATASET_ANALYSIS_REPORT.md`: Comprehensive markdown report.

---

## 🧠 2. Machine Learning Model Development & Evaluation

- **Base Architecture**: MobileNetV2 (Pre-trained on ImageNet).
- **Input Dimension**: `(224, 224, 3)`.
- **Classification Head**: GlobalAveragePooling2D + BatchNormalization + Dense(256, ReLU) + Dropout(0.4) + Dense(38, Softmax).
- **Data Splitting**: Stratified **70% Training** (2,128 samples), **15% Validation** (456 samples), and **15% Testing** (456 samples) without data leakage.
- **Regularization & Optimization**: Adam Optimizer (Initial LR $10^{-3}$, Fine-Tuning LR $10^{-5}$), EarlyStopping, ReduceLROnPlateau.

### Real Evaluation Results (Held-Out Test Set):
- **Training Accuracy**: 59.26%
- **Validation Accuracy**: 46.71%
- **Testing Accuracy**: **50.00%** across 38 multiclass categories (Random baseline = 2.6%).
- **Precision (Macro)**: 0.5367
- **Recall (Macro)**: 0.5000
- **F1-Score (Macro)**: 0.4474
- **Confusion Matrix**: Saved at `documentation/confusion_matrix.png`
- **Training History Curves**: Saved at `documentation/training_curves.png`
- **Model Checkpoint**: Saved at `backend/models/crop_disease_mobilenetv2.keras`

---

## ⚡ 3. Flask Backend REST API

### Endpoints:
1. `GET /health`
   - Returns operational status, loaded model verification, total classes, and TensorFlow version.
2. `GET /classes?lang=en|kn`
   - Returns all 38 supported crop & disease classes with localized names.
3. `POST /validate-image`
   - Validates file format (JPG, PNG, WEBP), file size limit (16MB), and minimum resolution (64x64).
4. `POST /predict`
   - Accepts multipart `image` file and form-data `language` (`en` or `kn`).
   - If confidence $\ge$ 70%: Returns crop name, disease name, health status, and full agricultural advisory.
   - If confidence $<$ 70%: Displays low-confidence advisory warning requesting a clearer leaf photograph.

---

## 📱 4. Flutter Mobile Application

### Screens Implemented:
1. **Splash Screen**: Natural agricultural animation, branding, and loading sequence.
2. **Language Selection Screen**: High-contrast cards for ಕನ್ನಡ (Kannada) and English.
3. **Home Dashboard**: Welcome banner, quick actions (Camera, Gallery, History, About), live AI engine status badge, and supported crops grid.
4. **Plant Leaf Scanner / Upload**: Live camera capture or gallery picker with preview and image validation.
5. **Diagnosis Result Screen**: Image preview, crop species, condition status badge, confidence score, low-confidence warning card, and top probability alternatives.
6. **Farmer Advisory Screen**: 4 categorized tabs:
   - *Overview*: Disease biology and orchard precautions.
   - *Symptoms*: Visual foliage cues.
   - *Causes & Spread*: Weather triggers, vectors, and spore dispersion.
   - *Treatment & Prevention*: Safe agricultural recommendations and cultural sanitation.
   - *Audio Player*: Bilingual Text-to-Speech (TTS) reading aloud in Kannada or English.
7. **Offline History Screen**: SQLite database persistence using `sqflite`. Review past diagnoses, view timestamps, and delete entries.
8. **About Application Screen**: Project objectives, ML transfer learning approach, dataset metrics, limitations, and configurable backend server IP.

---

## 🚀 5. Beginner Step-by-Step Execution Guide (Windows)

### Prerequisites:
- Python 3.10+ installed and added to PATH.
- Flutter SDK installed.

### Step 1: Open Terminal & Navigate to Project
Open **Windows Command Prompt (cmd.exe)** or **PowerShell**:
```cmd
cd C:\Users\Rakshitha\.gemini\antigravity\scratch\crop_disease_system
```

### Step 2: Install Backend Dependencies
```cmd
cd backend
python -m pip install -r requirements.txt
```

### Step 3: Run Backend Tests (Verify Model & Endpoints)
```cmd
python test_backend.py
```
*Expected Output:*
```
--- ALL BACKEND ENDPOINT TESTS PASSED SUCCESSFULLY! ---
```

### Step 4: Start the Flask Backend Server
```cmd
python app.py
```
*The server will start on `http://0.0.0.0:5000`.*
Leave this terminal running.

### Step 5: Run the Flutter Mobile Application
Open a **new** terminal window:
```cmd
cd C:\Users\Rakshitha\.gemini\antigravity\scratch\crop_disease_system\mobile_app
flutter pub get
```

#### Running on Android Emulator:
1. Start your Android Emulator from Android Studio.
2. Run:
```cmd
flutter run
```
*(The mobile app defaults to `http://10.0.2.2:5000` which maps directly to your laptop's Flask server).*

#### Running on Physical Android Phone via Wi-Fi:
1. Ensure both your phone and laptop are connected to the same Wi-Fi network.
2. Find your laptop's local IP:
   ```cmd
   ipconfig
   ```
   *(Look for IPv4 Address, e.g., `192.168.1.15`).*
3. Connect your Android phone with a USB cable (with USB Debugging enabled).
4. Run:
   ```cmd
   flutter run
   ```
5. Inside the app, go to **About Screen** -> **Flask Backend Server URL**, type `http://192.168.1.15:5000`, and tap **Save**.

#### Running on Windows Desktop:
```cmd
flutter run -d windows
```

---

## 🧪 6. Standalone Image Prediction CLI Test
You can also run predictions directly on any leaf photo from the terminal:
```cmd
python ml_training/predict.py --image test_samples/sample_strawberry_scorch.jpg
```
*Output:*
```json
{
    "raw_class": "Strawberry___Leaf_scorch",
    "crop": "Strawberry",
    "disease": "Leaf scorch",
    "is_healthy": false,
    "confidence": 0.9236,
    "confidence_percentage": 92.36
}
```

---

## 📂 Project Directory Structure

```
crop_disease_system/
├── backend/
│   ├── advisory/
│   │   └── advisory_data.py       # Bilingual agricultural advisory knowledge base
│   ├── models/
│   │   ├── crop_disease_mobilenetv2.keras # Trained MobileNetV2 neural network
│   │   ├── class_names.json       # 38 Class label mappings
│   │   ├── model_config.json      # Architecture hyperparameters
│   │   ├── training_history.json  # Loss & accuracy progression
│   │   ├── test_split.json        # Held-out 15% test dataset paths
│   │   └── evaluation_results.json# Precision, recall, f1, accuracy metrics
│   ├── app.py                     # Flask REST API server
│   ├── config.py                  # Server configuration
│   ├── test_backend.py            # Automated integration test suite
│   └── requirements.txt           # Python dependencies
│
├── mobile_app/
│   ├── lib/
│   │   ├── localization/
│   │   │   └── app_localizations.dart # Kannada & English Unicode translations
│   │   ├── models/
│   │   │   ├── advisory_model.dart    # Advisory data structure & TTS serializer
│   │   │   ├── history_item.dart      # SQLite history record model
│   │   │   └── prediction_result.dart # Diagnosis response model
│   │   ├── services/
│   │   │   ├── api_service.dart       # HTTP client with dynamic baseUrl
│   │   │   ├── database_helper.dart   # SQLite database operations (sqflite)
│   │   │   ├── tts_service.dart       # Text-to-Speech audio service
│   │   │   └── stt_service.dart       # Speech-to-Text voice recognition
│   │   ├── widgets/
│   │   │   ├── custom_card.dart       # Modern rounded container
│   │   │   ├── status_badge.dart      # Healthy / Disease indicator chip
│   │   │   └── audio_player_widget.dart# Voice playback control button
│   │   ├── screens/
│   │   │   ├── splash_screen.dart     # Agricultural intro animation
│   │   │   ├── language_selection_screen.dart # Kannada / English picker
│   │   │   ├── home_dashboard_screen.dart # Main farmer portal & crops grid
│   │   │   ├── image_upload_screen.dart # Camera / Gallery leaf scanner
│   │   │   ├── prediction_result_screen.dart # Diagnosis card & probability bars
│   │   │   ├── farmer_advisory_screen.dart # 4-tab treatment & prevention guide
│   │   │   ├── history_screen.dart    # Local SQLite past records
│   │   │   └── about_screen.dart      # System architecture & URL config
│   │   └── main.dart                  # Application entry point & theme
│   ├── test/
│   │   └── widget_test.dart           # Automated Flutter widget test
│   └── pubspec.yaml                   # Flutter dependencies & assets
│
├── ml_training/
│   ├── analyze_dataset.py             # Dataset verification & distribution analyzer
│   ├── preprocess.py                  # Stratified 70/15/15 pipeline with augmentation
│   ├── train.py                       # MobileNetV2 transfer learning & fine-tuning
│   ├── evaluate.py                    # Evaluation metrics & confusion matrix generator
│   └── predict.py                     # Single-image CLI prediction tool
│
├── test_samples/
│   ├── sample_apple_healthy.jpg       # Sample healthy leaf
│   └── sample_strawberry_scorch.jpg   # Sample diseased leaf
│
├── documentation/
│   ├── DATASET_ANALYSIS_REPORT.md     # Detailed dataset breakdown
│   ├── dataset_report.json            # Parsed class counts
│   ├── dataset_distribution.png       # 38-class distribution chart
│   ├── training_curves.png            # Accuracy & Loss plots
│   ├── confusion_matrix.png           # 38-class confusion matrix plot
│   ├── classification_report.txt      # Precision, recall, and F1 per class
│   └── evaluation_results.json        # Test evaluation numbers
│
└── README.md                          # Master documentation & instructions
```
