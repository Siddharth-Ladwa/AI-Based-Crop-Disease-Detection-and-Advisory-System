import os
import json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from sklearn.metrics import classification_report, confusion_matrix, precision_recall_fscore_support, accuracy_score
import tensorflow as tf

from preprocess import create_tf_dataset, IMG_SIZE, BATCH_SIZE

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_DIR = os.path.join(PROJECT_ROOT, "backend", "models")
DOCS_DIR = os.path.join(PROJECT_ROOT, "documentation")

def evaluate_model():
    print("==================================================")
    print("RUNNING MODEL EVALUATION ON HELD-OUT TEST DATASET")
    print("==================================================")
    
    # 1. Load saved model and test metadata
    model_path = os.path.join(MODEL_DIR, "crop_disease_mobilenetv2.keras")
    test_split_path = os.path.join(MODEL_DIR, "test_split.json")
    history_path = os.path.join(MODEL_DIR, "training_history.json")
    
    if not os.path.exists(model_path):
        raise FileNotFoundError(f"Model not found at {model_path}. Please train first.")
    if not os.path.exists(test_split_path):
        raise FileNotFoundError(f"Test split metadata not found at {test_split_path}.")
        
    print(f"Loading model from: {model_path}")
    model = tf.keras.models.load_model(model_path)
    
    with open(test_split_path, "r", encoding="utf-8") as f:
        test_data = json.load(f)
        
    test_paths = np.array(test_data["paths"])
    test_labels = np.array(test_data["labels"])
    class_names = test_data["class_names"]
    num_classes = len(class_names)
    
    # 2. Build test dataset (without augmentation or shuffling)
    test_ds = create_tf_dataset(test_paths, test_labels, num_classes, is_training=False, batch_size=BATCH_SIZE)
    
    print(f"Running predictions on {len(test_paths)} test images...")
    predictions = model.predict(test_ds, verbose=1)
    y_pred = np.argmax(predictions, axis=1)
    y_true = test_labels
    
    # 3. Calculate metrics
    test_acc = accuracy_score(y_true, y_pred)
    precision_macro, recall_macro, f1_macro, _ = precision_recall_fscore_support(y_true, y_pred, average='macro', zero_division=0)
    precision_weighted, recall_weighted, f1_weighted, _ = precision_recall_fscore_support(y_true, y_pred, average='weighted', zero_division=0)
    
    # Get training & val accuracy from history
    train_acc = None
    val_acc = None
    if os.path.exists(history_path):
        with open(history_path, "r", encoding="utf-8") as f:
            h = json.load(f)
            train_acc = h["accuracy"][-1]
            val_acc = h["val_accuracy"][-1]
            
    print("\n--- EVALUATION SUMMARY ---")
    if train_acc is not None:
        print(f"Training Accuracy:   {train_acc * 100:.2f}%")
        print(f"Validation Accuracy: {val_acc * 100:.2f}%")
    print(f"Test Accuracy:       {test_acc * 100:.2f}%")
    print(f"Precision (Macro):   {precision_macro:.4f}")
    print(f"Recall (Macro):      {recall_macro:.4f}")
    print(f"F1-Score (Macro):    {f1_macro:.4f}")
    print(f"F1-Score (Weighted): {f1_weighted:.4f}")
    
    # 4. Generate Classification Report
    report_dict = classification_report(y_true, y_pred, target_names=class_names, output_dict=True, zero_division=0)
    report_text = classification_report(y_true, y_pred, target_names=class_names, zero_division=0)
    
    # Save text report
    report_file_path = os.path.join(DOCS_DIR, "classification_report.txt")
    with open(report_file_path, "w", encoding="utf-8") as f:
        f.write(report_text)
    print(f"Saved classification report to {report_file_path}")
    
    # 5. Confusion Matrix Visualization
    cm = confusion_matrix(y_true, y_pred)
    cm_path = os.path.join(DOCS_DIR, "confusion_matrix.png")
    
    plt.figure(figsize=(18, 16))
    plt.imshow(cm, interpolation='nearest', cmap=plt.cm.Greens)
    plt.title('Test Dataset Confusion Matrix (38 Plant Classes)', fontsize=16, fontweight='bold', pad=20)
    plt.colorbar(fraction=0.046, pad=0.04)
    tick_marks = np.arange(len(class_names))
    plt.xticks(tick_marks, class_names, rotation=90, fontsize=9)
    plt.yticks(tick_marks, class_names, fontsize=9)
    plt.tight_layout()
    plt.ylabel('True Class', fontsize=12, fontweight='bold')
    plt.xlabel('Predicted Class', fontsize=12, fontweight='bold')
    plt.savefig(cm_path, dpi=300)
    plt.close()
    print(f"Saved confusion matrix chart to {cm_path}")
    
    # 6. Save comprehensive evaluation JSON
    eval_results = {
        "training_accuracy": round(train_acc, 4) if train_acc is not None else None,
        "validation_accuracy": round(val_acc, 4) if val_acc is not None else None,
        "testing_accuracy": round(test_acc, 4),
        "precision_macro": round(precision_macro, 4),
        "recall_macro": round(recall_macro, 4),
        "f1_score_macro": round(f1_macro, 4),
        "precision_weighted": round(precision_weighted, 4),
        "recall_weighted": round(recall_weighted, 4),
        "f1_score_weighted": round(f1_weighted, 4),
        "num_test_samples": len(test_paths),
        "confusion_matrix": cm.tolist(),
        "per_class_metrics": report_dict
    }
    
    eval_json_path = os.path.join(MODEL_DIR, "evaluation_results.json")
    with open(eval_json_path, "w", encoding="utf-8") as f:
        json.dump(eval_results, f, indent=4)
        
    eval_docs_path = os.path.join(DOCS_DIR, "evaluation_results.json")
    with open(eval_docs_path, "w", encoding="utf-8") as f:
        json.dump(eval_results, f, indent=4)
        
    print(f"Saved evaluation metrics to {eval_json_path}")
    return eval_results

if __name__ == "__main__":
    evaluate_model()
