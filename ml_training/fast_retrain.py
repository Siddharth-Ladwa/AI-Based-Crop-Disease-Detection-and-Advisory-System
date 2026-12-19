# -*- coding: utf-8 -*-
"""
High-Accuracy MobileNetV2 Retraining Pipeline for PlantVillage Dataset.
Uses feature extraction caching for fast, robust training on CPU.
"""

import os
import sys
import time
import json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report, confusion_matrix, accuracy_score, precision_recall_fscore_support
import cv2
import tensorflow as tf
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input

# Paths
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_DIR = os.environ.get("PLANTVILLAGE_DIR", r"D:\Downloads\PlantVillage-Dataset-master\PlantVillage-Dataset-master\raw\color")
MODEL_DIR = os.path.join(BASE_DIR, "backend", "models")
DOCS_DIR = os.path.join(BASE_DIR, "documentation")
EXISTING_MODEL_PATH = os.path.join(MODEL_DIR, "crop_disease_mobilenetv2.keras")

SAMPLES_PER_CLASS = 140  # 140 x 38 = 5,320 high-quality images
BATCH_SIZE = 64
RANDOM_SEED = 42

def main():
    print("==========================================================")
    print("STARTING CROP DISEASE HIGH-ACCURACY RETRAINING PIPELINE")
    print("==========================================================")
    
    # 1. Verify Dataset and Class Names
    class_names = sorted([d for d in os.listdir(DATASET_DIR) if os.path.isdir(os.path.join(DATASET_DIR, d))])
    num_classes = len(class_names)
    print(f"Found {num_classes} crop disease classes in dataset.")
    
    # Save class_names.json to ensure 100% synchronization
    class_names_path = os.path.join(MODEL_DIR, "class_names.json")
    with open(class_names_path, "w", encoding="utf-8") as f:
        json.dump(class_names, f, indent=4)
    print(f"Class names synchronized at: {class_names_path}")
    
    # 2. Collect balanced samples
    class_to_idx = {name: idx for idx, name in enumerate(class_names)}
    all_filepaths = []
    all_labels = []
    rng = np.random.RandomState(RANDOM_SEED)
    
    for c_name in class_names:
        c_dir = os.path.join(DATASET_DIR, c_name)
        files = [
            os.path.join(c_dir, f) for f in os.listdir(c_dir)
            if f.lower().endswith(('.jpg', '.jpeg', '.png'))
        ]
        if len(files) > SAMPLES_PER_CLASS:
            files = list(rng.choice(files, size=SAMPLES_PER_CLASS, replace=False))
        all_filepaths.extend(files)
        all_labels.extend([class_to_idx[c_name]] * len(files))
        
    all_filepaths = np.array(all_filepaths)
    all_labels = np.array(all_labels)
    total_samples = len(all_filepaths)
    print(f"Collected total of {total_samples} images across {num_classes} classes.")
    
    # 3. Stratified 70% Train, 15% Val, 15% Test
    X_train, X_temp, y_train, y_temp = train_test_split(
        all_filepaths, all_labels,
        test_size=0.30,
        random_state=RANDOM_SEED,
        stratify=all_labels
    )
    X_val, X_test, y_val, y_test = train_test_split(
        X_temp, y_temp,
        test_size=0.50,
        random_state=RANDOM_SEED,
        stratify=y_temp
    )
    print(f"Splits: Train={len(X_train)} (70%), Val={len(X_val)} (15%), Test={len(X_test)} (15%)")
    
    # Save test_split.json
    test_split_info = {
        "dataset": "PlantVillage",
        "total_test_samples": len(X_test),
        "class_names": class_names,
        "paths": X_test.tolist(),
        "labels": y_test.tolist()
    }
    with open(os.path.join(MODEL_DIR, "test_split.json"), "w", encoding="utf-8") as f:
        json.dump(test_split_info, f, indent=4)
        
    # 4. Load Pretrained MobileNetV2 Base Model
    print(f"\nLoading MobileNetV2 base architecture from: {EXISTING_MODEL_PATH}")
    existing_model = tf.keras.models.load_model(EXISTING_MODEL_PATH)
    base_model = existing_model.get_layer("mobilenetv2_1.00_224")
    base_model.trainable = False
    
    # Build Feature Extractor with GlobalAveragePooling2D
    feature_extractor = tf.keras.Sequential([
        tf.keras.Input(shape=(224, 224, 3)),
        base_model,
        tf.keras.layers.GlobalAveragePooling2D(name="global_avg_pool")
    ], name="feature_extractor")
    
    def extract_features(paths):
        features = []
        n = len(paths)
        t_start = time.time()
        print(f"Extracting features for {n} images in batches of {BATCH_SIZE}...")
        for i in range(0, n, BATCH_SIZE):
            chunk = paths[i:i + BATCH_SIZE]
            imgs = []
            for p in chunk:
                bgr = cv2.imread(p)
                if bgr is None:
                    # Fallback zero image if corrupted
                    bgr = np.zeros((224, 224, 3), dtype=np.uint8)
                rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
                resized = cv2.resize(rgb, (224, 224), interpolation=cv2.INTER_LINEAR)
                imgs.append(resized)
            arr = preprocess_input(np.array(imgs, dtype=np.float32))
            feats = feature_extractor.predict(arr, batch_size=len(arr), verbose=0)
            features.append(feats)
            
            if (i // BATCH_SIZE) % 15 == 0 or (i + BATCH_SIZE) >= n:
                done = min(i + BATCH_SIZE, n)
                elapsed = time.time() - t_start
                rate = done / max(elapsed, 0.001)
                print(f"  Processed {done}/{n} images ({rate:.1f} imgs/s, {elapsed:.1f}s elapsed)...")
                
        return np.vstack(features)
        
    print("\n--- EXTRACTING FEATURES (TRAIN SET) ---")
    train_features = extract_features(X_train)
    print(f"Train features shape: {train_features.shape}")
    
    print("\n--- EXTRACTING FEATURES (VAL SET) ---")
    val_features = extract_features(X_val)
    print(f"Val features shape: {val_features.shape}")
    
    print("\n--- EXTRACTING FEATURES (TEST SET) ---")
    test_features = extract_features(X_test)
    print(f"Test features shape: {test_features.shape}")
    
    # Convert labels to one-hot
    y_train_cat = tf.keras.utils.to_categorical(y_train, num_classes)
    y_val_cat = tf.keras.utils.to_categorical(y_val, num_classes)
    y_test_cat = tf.keras.utils.to_categorical(y_test, num_classes)
    
    # 5. Build Deep Classification Head
    print("\n--- BUILDING HIGH-CAPACITY CLASSIFICATION HEAD ---")
    head_inputs = tf.keras.Input(shape=(1280,), name="head_input")
    x = tf.keras.layers.BatchNormalization(name="head_bn1")(head_inputs)
    x = tf.keras.layers.Dense(512, activation="relu", name="head_dense1",
                              kernel_regularizer=tf.keras.regularizers.l2(1e-4))(x)
    x = tf.keras.layers.Dropout(0.4, name="head_dropout1")(x)
    x = tf.keras.layers.BatchNormalization(name="head_bn2")(x)
    x = tf.keras.layers.Dense(256, activation="relu", name="head_dense2",
                              kernel_regularizer=tf.keras.regularizers.l2(1e-4))(x)
    x = tf.keras.layers.Dropout(0.3, name="head_dropout2")(x)
    head_outputs = tf.keras.layers.Dense(num_classes, activation="softmax", name="head_classifier")(x)
    
    head_model = tf.keras.Model(inputs=head_inputs, outputs=head_outputs, name="classifier_head")
    
    head_model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=0.001),
        loss="categorical_crossentropy",
        metrics=["accuracy"]
    )
    head_model.summary()
    
    callbacks = [
        tf.keras.callbacks.EarlyStopping(
            monitor="val_accuracy",
            patience=10,
            restore_best_weights=True,
            verbose=1
        ),
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss",
            factor=0.5,
            patience=3,
            min_lr=1e-5,
            verbose=1
        )
    ]
    
    print("\n--- TRAINING CLASSIFICATION HEAD ON EMBEDDINGS (40 EPOCHS) ---")
    t_train_start = time.time()
    history = head_model.fit(
        train_features,
        y_train_cat,
        validation_data=(val_features, y_val_cat),
        epochs=40,
        batch_size=32,
        callbacks=callbacks,
        verbose=1
    )
    print(f"Training completed in {time.time() - t_train_start:.1f}s.")
    
    # 6. Evaluate on Held-Out Test Set
    print("\n--- EVALUATION ON HELD-OUT TEST SPLIT ---")
    test_preds = head_model.predict(test_features, batch_size=32, verbose=0)
    y_pred = np.argmax(test_preds, axis=1)
    
    test_acc = accuracy_score(y_test, y_pred)
    prec_macro, rec_macro, f1_macro, _ = precision_recall_fscore_support(y_test, y_pred, average="macro", zero_division=0)
    prec_weighted, rec_weighted, f1_weighted, _ = precision_recall_fscore_support(y_test, y_pred, average="weighted", zero_division=0)
    
    train_acc = history.history["accuracy"][-1]
    val_acc = history.history["val_accuracy"][-1]
    
    print("==========================================================")
    print(f"NEW MODEL RESULTS:")
    print(f"  Training Accuracy:   {train_acc * 100:.2f}%")
    print(f"  Validation Accuracy: {val_acc * 100:.2f}%")
    print(f"  Testing Accuracy:    {test_acc * 100:.2f}%")
    print(f"  Precision (Macro):   {prec_macro:.4f}")
    print(f"  Recall (Macro):      {rec_macro:.4f}")
    print(f"  F1-Score (Macro):    {f1_macro:.4f}")
    print("==========================================================")
    
    # Save Classification Report
    report_text = classification_report(y_test, y_pred, target_names=class_names, zero_division=0)
    report_dict = classification_report(y_test, y_pred, target_names=class_names, output_dict=True, zero_division=0)
    with open(os.path.join(DOCS_DIR, "classification_report.txt"), "w", encoding="utf-8") as f:
        f.write(report_text)
        
    cm = confusion_matrix(y_test, y_pred)
    
    # Save Curves
    plt.figure(figsize=(12, 4))
    plt.subplot(1, 2, 1)
    plt.plot(history.history['accuracy'], label='Train Acc', color='#2E7D32', lw=2)
    plt.plot(history.history['val_accuracy'], label='Val Acc', color='#1E88E5', lw=2)
    plt.title('Training & Validation Accuracy')
    plt.xlabel('Epoch')
    plt.ylabel('Accuracy')
    plt.legend()
    plt.grid(True, alpha=0.3)
    
    plt.subplot(1, 2, 2)
    plt.plot(history.history['loss'], label='Train Loss', color='#C62828', lw=2)
    plt.plot(history.history['val_loss'], label='Val Loss', color='#FB8C00', lw=2)
    plt.title('Training & Validation Loss')
    plt.xlabel('Epoch')
    plt.ylabel('Loss')
    plt.legend()
    plt.grid(True, alpha=0.3)
    plt.tight_layout()
    plt.savefig(os.path.join(DOCS_DIR, "training_curves.png"), dpi=200)
    plt.close()
    
    # 7. Build Unified Full End-to-End Model
    print("\n--- ASSEMBLING FINAL DEPLOYABLE MODEL ---")
    full_input = tf.keras.Input(shape=(224, 224, 3), name="leaf_image_input")
    x = base_model(full_input, training=False)
    pooled = tf.keras.layers.GlobalAveragePooling2D(name="global_avg_pool")(x)
    final_output = head_model(pooled)
    
    final_model = tf.keras.Model(inputs=full_input, outputs=final_output, name="CropDisease_MobileNetV2_HighAcc")
    final_model.compile(
        optimizer="adam",
        loss="categorical_crossentropy",
        metrics=["accuracy"]
    )
    
    final_save_path = os.path.join(MODEL_DIR, "crop_disease_mobilenetv2.keras")
    final_model.save(final_save_path)
    print(f"High-accuracy model successfully saved to: {final_save_path}")
    
    # Save training history & evaluation json
    with open(os.path.join(MODEL_DIR, "training_history.json"), "w", encoding="utf-8") as f:
        json.dump({k: [float(v) for v in vals] for k, vals in history.history.items()}, f, indent=4)
        
    eval_json = {
        "training_accuracy": round(float(train_acc), 4),
        "validation_accuracy": round(float(val_acc), 4),
        "testing_accuracy": round(float(test_acc), 4),
        "precision_macro": round(float(prec_macro), 4),
        "recall_macro": round(float(rec_macro), 4),
        "f1_score_macro": round(float(f1_macro), 4),
        "num_test_samples": len(X_test),
        "samples_per_class": SAMPLES_PER_CLASS,
        "per_class_metrics": report_dict
    }
    with open(os.path.join(DOCS_DIR, "evaluation_results.json"), "w", encoding="utf-8") as f:
        json.dump(eval_json, f, indent=4)
    with open(os.path.join(MODEL_DIR, "evaluation_results.json"), "w", encoding="utf-8") as f:
        json.dump(eval_json, f, indent=4)
        
    print("\n--- 8. TEST VERIFICATION ON PREVIOUSLY MISCLASSIFIED SAMPLES ---")
    test_folders = [
        "Apple___Apple_scab",
        "Apple___Black_rot",
        "Apple___Cedar_apple_rust",
        "Apple___healthy",
        "Corn_(maize)___Northern_Leaf_Blight",
        "Grape___Black_rot",
        "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)",
        "Strawberry___Leaf_scorch",
        "Tomato___Early_blight",
        "Tomato___Late_blight"
    ]
    
    for folder in test_folders:
        f_dir = os.path.join(DATASET_DIR, folder)
        if not os.path.exists(f_dir):
            continue
        imgs = [os.path.join(f_dir, f) for f in os.listdir(f_dir) if f.lower().endswith(('.jpg', '.png'))]
        if not imgs:
            continue
        sample_path = imgs[0]
        bgr = cv2.imread(sample_path)
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        res = cv2.resize(rgb, (224, 224), interpolation=cv2.INTER_LINEAR)
        arr = preprocess_input(np.expand_dims(res.astype(np.float32), axis=0))
        pred = final_model.predict(arr, verbose=0)[0]
        top_idx = int(np.argmax(pred))
        conf = float(pred[top_idx])
        pred_cls = class_names[top_idx]
        is_ok = (pred_cls == folder)
        print(f"  Actual: {folder[:30]:<30} | Pred: {pred_cls[:30]:<30} | Conf: {conf*100:.1f}% | Match: {is_ok}")
        
    print("\n==========================================================")
    print("RETRAINING PIPELINE COMPLETED SUCCESSFULLY!")
    print("==========================================================")

if __name__ == "__main__":
    main()
