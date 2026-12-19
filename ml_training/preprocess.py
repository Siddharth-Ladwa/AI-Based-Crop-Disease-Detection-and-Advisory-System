import os
import json
import numpy as np
from sklearn.model_selection import train_test_split
import tensorflow as tf
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input

IMG_SIZE = (224, 224)
BATCH_SIZE = 32

def load_dataset_splits(dataset_dir, sample_per_class=None, random_seed=42):
    """
    Scans dataset_dir, collects image paths and class labels,
    and performs a strict stratified 70% Train, 15% Val, 15% Test split.
    """
    class_names = sorted([d for d in os.listdir(dataset_dir) if os.path.isdir(os.path.join(dataset_dir, d))])
    class_to_idx = {name: idx for idx, name in enumerate(class_names)}
    
    all_filepaths = []
    all_labels = []
    
    rng = np.random.RandomState(random_seed)
    
    for class_name in class_names:
        class_dir = os.path.join(dataset_dir, class_name)
        valid_files = [
            os.path.join(class_dir, f) for f in os.listdir(class_dir)
            if f.lower().endswith(('.jpg', '.jpeg', '.png'))
        ]
        
        if sample_per_class is not None and len(valid_files) > sample_per_class:
            valid_files = list(rng.choice(valid_files, size=sample_per_class, replace=False))
            
        all_filepaths.extend(valid_files)
        all_labels.extend([class_to_idx[class_name]] * len(valid_files))
        
    all_filepaths = np.array(all_filepaths)
    all_labels = np.array(all_labels)
    
    # 70% Train, 30% Temp (Val + Test)
    X_train, X_temp, y_train, y_temp = train_test_split(
        all_filepaths, all_labels,
        test_size=0.30,
        random_state=random_seed,
        stratify=all_labels
    )
    
    # Split temp into 50% Val and 50% Test (each is 15% of total)
    X_val, X_test, y_val, y_test = train_test_split(
        X_temp, y_temp,
        test_size=0.50,
        random_state=random_seed,
        stratify=y_temp
    )
    
    print(f"Dataset split summary:")
    print(f"  Training samples:   {len(X_train)} (70%)")
    print(f"  Validation samples: {len(X_val)} (15%)")
    print(f"  Testing samples:    {len(X_test)} (15%)")
    print(f"  Total classes:      {len(class_names)}")
    
    return (X_train, y_train), (X_val, y_val), (X_test, y_test), class_names

def parse_and_preprocess_image(path, label, num_classes):
    img_bytes = tf.io.read_file(path)
    img = tf.image.decode_jpeg(img_bytes, channels=3)
    img = tf.image.resize(img, IMG_SIZE)
    img = preprocess_input(img)  # Scales between -1 and 1 for MobileNetV2
    one_hot_label = tf.one_hot(label, depth=num_classes)
    return img, one_hot_label

def get_data_augmentation():
    return tf.keras.Sequential([
        tf.keras.layers.RandomFlip("horizontal_and_vertical"),
        tf.keras.layers.RandomRotation(0.15),
        tf.keras.layers.RandomZoom(0.1),
        tf.keras.layers.RandomContrast(0.1),
    ], name="data_augmentation")

def create_tf_dataset(paths, labels, num_classes, is_training=False, batch_size=BATCH_SIZE):
    dataset = tf.data.Dataset.from_tensor_slices((paths, labels))
    
    if is_training:
        dataset = dataset.shuffle(buffer_size=min(len(paths), 2000), seed=42)
        
    dataset = dataset.map(
        lambda p, l: parse_and_preprocess_image(p, l, num_classes),
        num_parallel_calls=tf.data.AUTOTUNE
    )
    
    if is_training:
        aug = get_data_augmentation()
        dataset = dataset.map(lambda x, y: (aug(x, training=True), y), num_parallel_calls=tf.data.AUTOTUNE)
        
    dataset = dataset.batch(batch_size).prefetch(tf.data.AUTOTUNE)
    return dataset
