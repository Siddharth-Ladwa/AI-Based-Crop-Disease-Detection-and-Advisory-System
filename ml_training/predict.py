import os
import sys
import json
import argparse
import numpy as np
import cv2
import tensorflow as tf
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_PATH = os.path.join(PROJECT_ROOT, "backend", "models", "crop_disease_mobilenetv2.keras")
CLASS_NAMES_PATH = os.path.join(PROJECT_ROOT, "backend", "models", "class_names.json")

def predict_single_image(image_path, model=None, class_names=None):
    if not os.path.exists(image_path):
        raise FileNotFoundError(f"Image not found at {image_path}")
        
    if model is None:
        if not os.path.exists(MODEL_PATH):
            raise FileNotFoundError(f"Model not found at {MODEL_PATH}")
        model = tf.keras.models.load_model(MODEL_PATH)
        
    if class_names is None:
        with open(CLASS_NAMES_PATH, "r", encoding="utf-8") as f:
            class_names = json.load(f)
            
    # Load and process image using OpenCV
    img_bgr = cv2.imread(image_path)
    if img_bgr is None:
        raise ValueError(f"OpenCV could not decode image at {image_path}")
        
    img_rgb = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2RGB)
    img_resized = cv2.resize(img_rgb, (224, 224))
    
    # Preprocess
    img_array = np.expand_dims(img_resized.astype(np.float32), axis=0)
    img_preprocessed = preprocess_input(img_array)
    
    # Predict
    preds = model.predict(img_preprocessed, verbose=0)[0]
    top_idx = int(np.argmax(preds))
    confidence = float(preds[top_idx])
    raw_class = class_names[top_idx]
    
    # Parse crop and disease
    if "___" in raw_class:
        parts = raw_class.split("___")
        crop = parts[0].replace("_", " ").strip()
        disease = parts[1].replace("_", " ").strip()
    else:
        crop = raw_class.replace("_", " ").strip()
        disease = "Unknown"
        
    is_healthy = "healthy" in disease.lower()
    
    result = {
        "raw_class": raw_class,
        "crop": crop,
        "disease": disease,
        "is_healthy": is_healthy,
        "confidence": confidence,
        "confidence_percentage": round(confidence * 100, 2)
    }
    return result

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--image", type=str, required=True, help="Path to leaf image")
    args = parser.parse_args()
    
    res = predict_single_image(args.image)
    print(json.dumps(res, indent=4))
