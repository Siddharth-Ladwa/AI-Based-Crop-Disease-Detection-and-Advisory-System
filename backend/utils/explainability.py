# -*- coding: utf-8 -*-
"""
Grad-CAM Visual Explainability for MobileNetV2 crop disease predictions.
Generates a base64-encoded heatmap overlay highlighting leaf regions driving the prediction.
"""

import base64
import logging
import cv2
import numpy as np
import tensorflow as tf


def _find_last_conv_and_submodel(model):
    """
    Finds the nested MobileNetV2 base model (if present) or top-level last 4D conv layer.
    """
    for layer in model.layers:
        if isinstance(layer, tf.keras.Model):
            for sub in reversed(layer.layers):
                if len(sub.output.shape) == 4:
                    return layer, sub.name
    for layer in reversed(model.layers):
        if len(layer.output.shape) == 4:
            return None, layer.name
    return None, None


def generate_gradcam_overlay(model, img_resized_rgb, img_preprocessed, class_index):
    """
    Computes a Grad-CAM heatmap overlay on `img_resized_rgb` (224x224 uint8 RGB)
    and returns a JPEG base64 data URI, or None if unavailable.
    """
    try:
        nested_base, conv_name = _find_last_conv_and_submodel(model)
        if conv_name is None:
            return None

        img_tensor = tf.cast(img_preprocessed, tf.float32)

        if nested_base is not None:
            # Build feature extractor on nested base_model and head classifier from remaining layers
            conv_layer = nested_base.get_layer(conv_name)
            base_extractor = tf.keras.Model(
                inputs=nested_base.inputs,
                outputs=[conv_layer.output, nested_base.output],
            )
            head_layers = [l for l in model.layers if l is not nested_base and not isinstance(l, tf.keras.layers.InputLayer)]

            with tf.GradientTape() as tape:
                conv_outputs, base_out = base_extractor(img_tensor, training=False)
                tape.watch(conv_outputs)
                x = base_out
                for hl in head_layers:
                    x = hl(x, training=False)
                class_channel = x[:, class_index]
        else:
            grad_model = tf.keras.Model(
                inputs=model.inputs,
                outputs=[model.get_layer(conv_name).output, model.output],
            )
            with tf.GradientTape() as tape:
                conv_outputs, preds = grad_model(img_tensor, training=False)
                tape.watch(conv_outputs)
                class_channel = preds[:, class_index]

        grads = tape.gradient(class_channel, conv_outputs)
        if grads is None:
            return None

        pooled_grads = tf.reduce_mean(grads, axis=(0, 1, 2))
        conv_map = conv_outputs[0]
        heatmap = tf.reduce_sum(conv_map * pooled_grads, axis=-1)
        heatmap = tf.maximum(heatmap, 0)
        max_val = tf.reduce_max(heatmap)
        if float(max_val) <= 1e-8:
            return None
        heatmap = (heatmap / max_val).numpy()

        heatmap_resized = cv2.resize(heatmap, (224, 224))
        heatmap_uint8 = np.uint8(255 * heatmap_resized)
        heatmap_bgr = cv2.applyColorMap(heatmap_uint8, cv2.COLORMAP_JET)

        img_bgr = cv2.cvtColor(img_resized_rgb, cv2.COLOR_RGB2BGR)
        overlay = cv2.addWeighted(img_bgr, 0.58, heatmap_bgr, 0.42, 0)

        ok, buf = cv2.imencode(".jpg", overlay, [int(cv2.IMWRITE_JPEG_QUALITY), 88])
        if not ok:
            return None
        b64 = base64.b64encode(buf.tobytes()).decode("ascii")
        return f"data:image/jpeg;base64,{b64}"
    except Exception as exc:
        logging.warning("Grad-CAM generation skipped: %s", exc)
        return None
