# -*- coding: utf-8 -*-
"""
Real-world image quality and non-leaf / fake-image gating utilities.
Detects blurry, dark, overexposed, low-detail, low-resolution, and non-plant images.
"""

import cv2
import numpy as np


_MESSAGES = {
    "CORRUPTED_IMAGE": {
        "en": "Corrupted or unreadable image file. Please upload a valid JPG, PNG, or WEBP photo.",
        "kn": "ಚಿತ್ರವು ಹಾನಿಗೊಳಗಾಗಿದೆ ಅಥವಾ ಓದಲಾಗುತ್ತಿಲ್ಲ. ದಯವಿಟ್ಟು ಸರಿಯಾದ JPG, PNG ಅಥವಾ WEBP ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.",
    },
    "LOW_RESOLUTION": {
        "en": "Image resolution is too small ({w}x{h}). Please capture a clearer photo (at least {min_dim}x{min_dim} px).",
        "kn": "ಚಿತ್ರದ ಸ್ಪಷ್ಟತೆ ತುಂಬಾ ಕಡಿಮೆಯಿದೆ ({w}x{h}). ದಯವಿಟ್ಟು ಕನಿಷ್ಠ {min_dim}x{min_dim} ಪಿಕ್ಸೆಲ್‌ಗಳ ಸ್ಪಷ್ಟ ಚಿತ್ರವನ್ನು ತೆಗೆಯಿರಿ.",
    },
    "LOW_DETAIL_IMAGE": {
        "en": "Image appears blank or uniform with no leaf details. Please photograph a real crop leaf.",
        "kn": "ಚಿತ್ರವು ಖಾಲಿಯಾಗಿದೆ ಅಥವಾ ಎಲೆಯ ವಿವರಗಳು ಕಾಣುತ್ತಿಲ್ಲ. ದಯವಿಟ್ಟು ನಿಜವಾದ ಬೆಳೆ ಎಲೆಯ ಫೋಟೋ ತೆಗೆಯಿರಿ.",
    },
    "IMAGE_TOO_BLURRY": {
        "en": "Image is too blurry to inspect leaf spots (sharpness {score:.0f}). Hold the camera steady and tap to focus.",
        "kn": "ಚಿತ್ರವು ತುಂಬಾ ಮಸುಕಾಗಿದೆ (ಸ್ಪಷ್ಟತೆ {score:.0f}). ಫೋನ್ ಅನ್ನು ಸ್ಥಿರವಾಗಿ ಹಿಡಿದು ಎಲೆಯ ಮೇಲೆ ಫೋಕಸ್ ಮಾಡಿ.",
    },
    "TOO_DARK": {
        "en": "Image is too dark (brightness {bright:.0f}/255). Move to natural daylight and retake the photo.",
        "kn": "ಚಿತ್ರವು ತುಂಬಾ ಕತ್ತಲೆಯಾಗಿದೆ (ಬೆಳಕು {bright:.0f}/255). ಹಗಲಿನ ಬೆಳಕಿನಲ್ಲಿ ಮತ್ತೆ ಫೋಟೋ ತೆಗೆಯಿರಿ.",
    },
    "OVEREXPOSED_GLARE": {
        "en": "Image is overexposed or has heavy sunlight glare. Shade the leaf slightly and retake.",
        "kn": "ಚಿತ್ರದಲ್ಲಿ ಅತಿಯಾದ ಬೆಳಕು ಅಥವಾ ಹೊಳಪು ಇದೆ. ಸ್ವಲ್ಪ ನೆರಳಿನಲ್ಲಿ ಎಲೆಯ ಫೋಟೋ ತೆಗೆಯಿರಿ.",
    },
    "NOT_A_LEAF": {
        "en": "No crop leaf detected in this image. Please upload a close-up photo of a plant leaf (not people, objects, or blank walls).",
        "kn": "ಈ ಚಿತ್ರದಲ್ಲಿ ಬೆಳೆ ಎಲೆ ಕಂಡುಬಂದಿಲ್ಲ. ದಯವಿಟ್ಟು ಸಸ್ಯದ ಎಲೆಯ ಹತ್ತಿರದ ಫೋಟೋವನ್ನು ಮಾತ್ರ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.",
    },
    "SLIGHT_BLUR_WARN": {
        "en": "Image is slightly soft; diagnosis may be less accurate than a sharp close-up.",
        "kn": "ಚಿತ್ರವು ಸ್ವಲ್ಪ ಮಸುಕಾಗಿದೆ; ಹೆಚ್ಚು ಸ್ಪಷ್ಟವಾದ ಫೋಟೋದಿಂದ ಉತ್ತಮ ನಿಖರತೆ ಸಿಗುತ್ತದೆ.",
    },
    "LOW_FOLIAGE_WARN": {
        "en": "Leaf occupies a small portion of the frame. Closer framing improves accuracy.",
        "kn": "ಚಿತ್ರದಲ್ಲಿ ಎಲೆ ಚಿಕ್ಕದಾಗಿ ಕಾಣುತ್ತಿದೆ. ಹತ್ತಿರದಿಂದ ಫೋಟೋ ತೆಗೆದರೆ ನಿಖರತೆ ಹೆಚ್ಚಾಗುತ್ತದೆ.",
    },
}


def _msg(code, lang="en", **kwargs):
    entry = _MESSAGES.get(code, {})
    template = entry.get("kn" if lang == "kn" else "en", code)
    return template.format(**kwargs) if kwargs else template


def compute_foliage_mask(img_bgr):
    """
    Computes a binary mask of plant foliage pixels (green, yellow-green chlorotic,
    and brownish/rust necrotic leaf tissue) in HSV color space.
    """
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)

    # Healthy & light green foliage (H: 25..95)
    green_mask = cv2.inRange(hsv, np.array([25, 25, 25]), np.array([95, 255, 255]))
    # Chlorotic yellow / early blight / rust tones (H: 15..28, moderate saturation)
    yellow_mask = cv2.inRange(hsv, np.array([15, 45, 45]), np.array([28, 255, 255]))
    # Necrotic brown / scorch spots (H: 5..20, medium-high saturation, dark-mid value)
    brown_mask = cv2.inRange(hsv, np.array([5, 45, 25]), np.array([20, 230, 200]))

    combined = cv2.bitwise_or(green_mask, yellow_mask)
    combined = cv2.bitwise_or(combined, brown_mask)

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    cleaned = cv2.morphologyEx(combined, cv2.MORPH_OPEN, kernel)
    cleaned = cv2.morphologyEx(cleaned, cv2.MORPH_CLOSE, kernel)
    return cleaned, green_mask


def inspect_image_quality(img_bgr, config, lang="en"):
    """
    Validates image quality, exposure, blur, and plant-leaf presence.
    Returns a structured dict with `valid`, `reason_code`, `quality_score`, `metrics`,
    `checks`, `warnings`, and localized `error`.
    """
    if img_bgr is None or img_bgr.size == 0:
        return {
            "valid": False,
            "reason_code": "CORRUPTED_IMAGE",
            "quality_score": 0,
            "error": _msg("CORRUPTED_IMAGE", lang),
            "warnings": [],
            "metrics": {},
            "checks": {},
        }

    h, w, c = img_bgr.shape
    if h < config.MIN_IMAGE_DIMENSION or w < config.MIN_IMAGE_DIMENSION:
        return {
            "valid": False,
            "reason_code": "LOW_RESOLUTION",
            "quality_score": 10,
            "error": _msg("LOW_RESOLUTION", lang, w=w, h=h, min_dim=config.MIN_IMAGE_DIMENSION),
            "warnings": [],
            "metrics": {"width": w, "height": h, "channels": c},
            "checks": {"resolution": False},
        }

    # Normalize analysis size to 320px shortest side for consistent blur/texture metrics
    scale = 320.0 / min(h, w)
    resized = cv2.resize(img_bgr, (int(round(w * scale)), int(round(h * scale))), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(resized, cv2.COLOR_BGR2GRAY)
    hsv = cv2.cvtColor(resized, cv2.COLOR_BGR2HSV)

    detail_std = float(np.std(gray))
    sharpness = float(cv2.Laplacian(gray, cv2.CV_64F).var())
    brightness = float(np.mean(hsv[:, :, 2]))
    glare_ratio = float(np.mean(hsv[:, :, 2] >= 248))

    foliage_mask, green_mask = compute_foliage_mask(resized)
    foliage_ratio = float(np.mean(foliage_mask > 0))
    green_ratio = float(np.mean(green_mask > 0))

    # Center-crop foliage check so small background plants behind a person/object don't fool the gate
    rh, rw = foliage_mask.shape
    cy1, cy2 = int(rh * 0.2), int(rh * 0.8)
    cx1, cx2 = int(rw * 0.2), int(rw * 0.8)
    center_foliage_ratio = float(np.mean(foliage_mask[cy1:cy2, cx1:cx2] > 0))

    metrics = {
        "width": w,
        "height": h,
        "channels": c,
        "sharpness": round(sharpness, 2),
        "brightness": round(brightness, 2),
        "glare_ratio": round(glare_ratio, 3),
        "detail_std": round(detail_std, 2),
        "foliage_ratio": round(foliage_ratio, 3),
        "green_ratio": round(green_ratio, 3),
        "center_foliage_ratio": round(center_foliage_ratio, 3),
    }

    checks = {
        "resolution": True,
        "detail": detail_std >= config.DETAIL_STD_MIN,
        "sharpness": sharpness >= config.BLUR_REJECT_THRESHOLD,
        "lighting": (config.BRIGHTNESS_MIN <= brightness <= config.BRIGHTNESS_MAX) and glare_ratio <= 0.40,
        "leaf_detected": (foliage_ratio >= config.MIN_FOLIAGE_RATIO) and (center_foliage_ratio >= 0.05) and (green_ratio >= 0.03),
    }

    # Compute 0-100 quality score
    sharp_pts = min(35.0, (sharpness / 250.0) * 35.0)
    light_dist = abs(brightness - 128.0) / 128.0
    light_pts = max(0.0, 25.0 * (1.0 - light_dist)) * (1.0 - min(1.0, glare_ratio))
    leaf_pts = min(40.0, (foliage_ratio / 0.45) * 40.0)
    quality_score = int(round(max(0.0, min(100.0, sharp_pts + light_pts + leaf_pts))))

    # Hard rejection gates (ordered by clarity of feedback)
    if brightness < config.BRIGHTNESS_MIN:
        return {
            "valid": False,
            "reason_code": "TOO_DARK",
            "quality_score": quality_score,
            "error": _msg("TOO_DARK", lang, bright=brightness),
            "warnings": [],
            "metrics": metrics,
            "checks": checks,
        }

    if brightness > config.BRIGHTNESS_MAX or glare_ratio > 0.40:
        return {
            "valid": False,
            "reason_code": "OVEREXPOSED_GLARE",
            "quality_score": quality_score,
            "error": _msg("OVEREXPOSED_GLARE", lang),
            "warnings": [],
            "metrics": metrics,
            "checks": checks,
        }

    if not checks["detail"]:
        return {
            "valid": False,
            "reason_code": "LOW_DETAIL_IMAGE",
            "quality_score": quality_score,
            "error": _msg("LOW_DETAIL_IMAGE", lang),
            "warnings": [],
            "metrics": metrics,
            "checks": checks,
        }

    if not checks["sharpness"]:
        return {
            "valid": False,
            "reason_code": "IMAGE_TOO_BLURRY",
            "quality_score": quality_score,
            "error": _msg("IMAGE_TOO_BLURRY", lang, score=sharpness),
            "warnings": [],
            "metrics": metrics,
            "checks": checks,
        }

    if not checks["leaf_detected"]:
        return {
            "valid": False,
            "reason_code": "NOT_A_LEAF",
            "quality_score": quality_score,
            "error": _msg("NOT_A_LEAF", lang),
            "warnings": [],
            "metrics": metrics,
            "checks": checks,
        }

    warnings = []
    if sharpness < config.BLUR_WARN_THRESHOLD:
        warnings.append(_msg("SLIGHT_BLUR_WARN", lang))
    if foliage_ratio < 0.20:
        warnings.append(_msg("LOW_FOLIAGE_WARN", lang))

    return {
        "valid": True,
        "reason_code": "OK",
        "quality_score": quality_score,
        "error": None,
        "warnings": warnings,
        "metrics": metrics,
        "checks": checks,
        "message": "Image passed quality and leaf-presence checks."
        if lang != "kn"
        else "ಚಿತ್ರವು ಗುಣಮಟ್ಟ ಮತ್ತು ಎಲೆ ಪರಿಶೀಲನೆಯಲ್ಲಿ ಉತ್ತೀರ್ಣವಾಗಿದೆ.",
    }
