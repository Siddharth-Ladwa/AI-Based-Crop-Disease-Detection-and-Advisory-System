import os
import sys
import json
import argparse
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import tensorflow as tf
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.layers import GlobalAveragePooling2D, Dense, Dropout, BatchNormalization
from tensorflow.keras.models import Model
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint, ReduceLROnPlateau

from preprocess import load_dataset_splits, create_tf_dataset, IMG_SIZE, BATCH_SIZE

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_DEFAULT = os.environ.get("PLANTVILLAGE_DIR", r"D:\Downloads\PlantVillage-Dataset-master\PlantVillage-Dataset-master\raw\color")
MODEL_DIR = os.path.join(PROJECT_ROOT, "backend", "models")
DOCS_DIR = os.path.join(PROJECT_ROOT, "documentation")

os.makedirs(MODEL_DIR, exist_ok=True)
os.makedirs(DOCS_DIR, exist_ok=True)

def build_model(num_classes):
    """
    Builds transfer learning model based on MobileNetV2 with ImageNet weights.
    """
    base_model = MobileNetV2(
        input_shape=(IMG_SIZE[0], IMG_SIZE[1], 3),
        include_top=False,
        weights='imagenet'
    )
    base_model.trainable = False  # Freeze base layers for Phase 1
    
    inputs = tf.keras.Input(shape=(IMG_SIZE[0], IMG_SIZE[1], 3))
    x = base_model(inputs, training=False)
    x = GlobalAveragePooling2D(name="global_avg_pool")(x)
    x = BatchNormalization(name="batch_norm")(x)
    x = Dense(256, activation='relu', name="dense_features")(x)
    x = Dropout(0.4, name="dropout_regularization")(x)
    outputs = Dense(num_classes, activation='softmax', name="classifier_output")(x)
    
    model = Model(inputs=inputs, outputs=outputs, name="CropDisease_MobileNetV2")
    return model, base_model

def plot_training_history(history_dict, output_path):
    epochs = range(1, len(history_dict['accuracy']) + 1)
    
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(14, 5))
    
    # Accuracy plot
    ax1.plot(epochs, history_dict['accuracy'], 'b-o', label='Training Accuracy')
    ax1.plot(epochs, history_dict['val_accuracy'], 'g-s', label='Validation Accuracy')
    ax1.set_title('Training and Validation Accuracy', fontsize=12, fontweight='bold')
    ax1.set_xlabel('Epoch')
    ax1.set_ylabel('Accuracy')
    ax1.legend()
    ax1.grid(True, linestyle='--', alpha=0.6)
    
    # Loss plot
    ax2.plot(epochs, history_dict['loss'], 'r-o', label='Training Loss')
    ax2.plot(epochs, history_dict['val_loss'], 'm-s', label='Validation Loss')
    ax2.set_title('Training and Validation Loss', fontsize=12, fontweight='bold')
    ax2.set_xlabel('Epoch')
    ax2.set_ylabel('Loss')
    ax2.legend()
    ax2.grid(True, linestyle='--', alpha=0.6)
    
    plt.tight_layout()
    plt.savefig(output_path, dpi=300)
    plt.close()
    print(f"Saved training curves to {output_path}")

def train_crop_disease_model(dataset_dir=DATASET_DEFAULT, sample_per_class=100, initial_epochs=5, finetune_epochs=3):
    print("==================================================")
    print("STARTING CROP DISEASE MODEL TRAINING PIPELINE")
    print("==================================================")
    print(f"Dataset path: {dataset_dir}")
    print(f"Samples per class: {sample_per_class if sample_per_class else 'ALL'}")
    
    # 1. Load splits (70% Train, 15% Val, 15% Test)
    (X_train, y_train), (X_val, y_val), (X_test, y_test), class_names = load_dataset_splits(
        dataset_dir, sample_per_class=sample_per_class, random_seed=42
    )
    
    num_classes = len(class_names)
    
    # Save class names mapping
    class_names_path = os.path.join(MODEL_DIR, "class_names.json")
    with open(class_names_path, "w", encoding="utf-8") as f:
        json.dump(class_names, f, indent=4)
    print(f"Saved class names list to {class_names_path}")
    
    # Save test split paths and labels for evaluation script
    test_split_info = {
        "paths": X_test.tolist(),
        "labels": y_test.tolist(),
        "class_names": class_names
    }
    test_split_path = os.path.join(MODEL_DIR, "test_split.json")
    with open(test_split_path, "w", encoding="utf-8") as f:
        json.dump(test_split_info, f, indent=4)
        
    # 2. Build TF Datasets
    train_ds = create_tf_dataset(X_train, y_train, num_classes, is_training=True)
    val_ds = create_tf_dataset(X_val, y_val, num_classes, is_training=False)
    
    # 3. Model construction
    model, base_model = build_model(num_classes)
    model.summary()
    
    best_model_path = os.path.join(MODEL_DIR, "crop_disease_mobilenetv2.keras")
    
    # Callbacks
    callbacks = [
        ModelCheckpoint(best_model_path, monitor='val_accuracy', save_best_only=True, verbose=1),
        EarlyStopping(monitor='val_loss', patience=3, restore_best_weights=True, verbose=1),
        ReduceLROnPlateau(monitor='val_loss', factor=0.5, patience=2, min_lr=1e-6, verbose=1)
    ]
    
    # Phase 1: Feature Extraction (Classification Head Training)
    print("\n--- PHASE 1: Training Classification Head ---")
    model.compile(
        optimizer=Adam(learning_rate=1e-3),
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )
    
    h1 = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=initial_epochs,
        callbacks=callbacks
    )
    
    # Phase 2: Fine-Tuning Top Layers
    print("\n--- PHASE 2: Fine-Tuning MobileNetV2 Top Layers ---")
    base_model.trainable = True
    # Freeze the first 100 layers and unfreeze layers from 100 onwards
    for layer in base_model.layers[:100]:
        layer.trainable = False
        
    model.compile(
        optimizer=Adam(learning_rate=1e-5),  # Lower LR for fine-tuning
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )
    
    h2 = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=finetune_epochs,
        callbacks=callbacks
    )
    
    # Combine histories
    combined_history = {}
    for key in h1.history.keys():
        combined_history[key] = [float(v) for v in (h1.history[key] + h2.history[key])]
        
    history_path = os.path.join(MODEL_DIR, "training_history.json")
    with open(history_path, "w", encoding="utf-8") as f:
        json.dump(combined_history, f, indent=4)
        
    curves_path = os.path.join(DOCS_DIR, "training_curves.png")
    plot_training_history(combined_history, curves_path)
    
    # Save Model configuration
    model_config = {
        "architecture": "MobileNetV2 Transfer Learning",
        "input_shape": [IMG_SIZE[0], IMG_SIZE[1], 3],
        "num_classes": num_classes,
        "sample_per_class": sample_per_class,
        "train_samples": len(X_train),
        "val_samples": len(X_val),
        "test_samples": len(X_test),
        "optimizer": "Adam",
        "phase1_lr": 1e-3,
        "phase2_lr": 1e-5,
        "loss": "categorical_crossentropy",
        "regularization": "Dropout(0.4) + BatchNormalization",
        "checkpoint_path": best_model_path
    }
    config_path = os.path.join(MODEL_DIR, "model_config.json")
    with open(config_path, "w", encoding="utf-8") as f:
        json.dump(model_config, f, indent=4)
        
    print("\nTraining complete! Best model saved to:", best_model_path)
    return model, combined_history

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset", type=str, default=DATASET_DEFAULT)
    parser.add_argument("--samples", type=int, default=100, help="Samples per class (e.g. 100 for fast CPU training, 0 for all)")
    parser.add_argument("--p1_epochs", type=int, default=5)
    parser.add_argument("--p2_epochs", type=int, default=3)
    args = parser.parse_args()
    
    s = None if args.samples <= 0 else args.samples
    train_crop_disease_model(
        dataset_dir=args.dataset,
        sample_per_class=s,
        initial_epochs=args.p1_epochs,
        finetune_epochs=args.p2_epochs
    )
