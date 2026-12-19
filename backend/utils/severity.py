# -*- coding: utf-8 -*-
"""
Disease severity & infected leaf-area percentage estimator using HSV lesion segmentation.
"""

import cv2
import numpy as np
from .image_quality import compute_foliage_mask


def estimate_leaf_severity(img_bgr, is_healthy=False, lang="en"):
    """
    Estimates percentage of leaf area showing chlorosis/necrosis/lesions.
    Returns severity_percentage, severity_level ('Healthy', 'Mild', 'Moderate', 'Severe'),
    and localized label.
    """
    if img_bgr is None or img_bgr.size == 0:
        return {
            "infected_percentage": 0.0,
            "severity_level": "unknown",
            "severity_label": "Unknown" if lang != "kn" else "ತಿಳಿದಿಲ್ಲ",
        }

    foliage_mask, _ = compute_foliage_mask(img_bgr)
    foliage_pixels = int(np.sum(foliage_mask > 0))
    if foliage_pixels == 0:
        return {
            "infected_percentage": 0.0,
            "severity_level": "unknown",
            "severity_label": "Unknown" if lang != "kn" else "ತಿಳಿದಿಲ್ಲ",
        }

    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)

    # Diseased lesion mask within leaf: chlorotic yellow, rust orange, necrotic brown, dark spots, powdery white
    yellow_lesion = cv2.inRange(hsv, np.array([15, 45, 45]), np.array([28, 255, 255]))
    brown_lesion = cv2.inRange(hsv, np.array([4, 40, 20]), np.array([20, 240, 200]))
    dark_spot = cv2.inRange(hsv, np.array([0, 0, 15]), np.array([180, 120, 65]))

    lesion_raw = cv2.bitwise_or(yellow_lesion, brown_lesion)
    lesion_raw = cv2.bitwise_or(lesion_raw, dark_spot)
    lesion_on_leaf = cv2.bitwise_and(lesion_raw, foliage_mask)

    raw_pct = (float(np.sum(lesion_on_leaf > 0)) / float(foliage_pixels)) * 100.0
    infected_pct = round(min(100.0, max(0.0, raw_pct)), 1)

    if is_healthy and infected_pct < 8.0:
        level = "healthy"
        label = "Healthy (Minimal/No Lesions)" if lang != "kn" else "ಆರೋಗ್ಯಕರ (ರೋಗದ ಕಲೆಗಳಿಲ್ಲ)"
    elif infected_pct < 10.0:
        level = "mild"
        label = "Mild Stage (<10% leaf area)" if lang != "kn" else "ಪ್ರಾಥಮಿಕ ಹಂತ (<10% ಎಲೆ ಭಾಗ)"
    elif infected_pct <= 30.0:
        level = "moderate"
        label = "Moderate Stage (10–30% leaf area)" if lang != "kn" else "ಮಧ್ಯಮ ಹಂತ (10–30% ಎಲೆ ಭಾಗ)"
    else:
        level = "severe"
        label = "Severe Stage (>30% leaf area)" if lang != "kn" else "ತೀವ್ರ ಹಂತ (>30% ಎಲೆ ಭಾಗ)"

    return {
        "infected_percentage": infected_pct,
        "severity_level": level,
        "severity_label": label,
    }
