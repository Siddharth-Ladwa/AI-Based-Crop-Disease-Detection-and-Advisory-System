# -*- coding: utf-8 -*-
"""
Modular Gemini Free-Tier AI Service for KrishiRaksha 2.0.
Uses standard-library urllib (zero extra pip dependencies).
Reads GEMINI_API_KEY strictly from environment variables / local .env.
Never hardcodes or logs secrets.
"""

import base64
import json
import logging
import os
import urllib.error
import urllib.request

GEMINI_API_BASE = "https://generativelanguage.googleapis.com/v1beta/models"
DEFAULT_MODELS = ["gemini-3.5-flash-lite", "gemini-3.5-flash", "gemini-3.1-flash-lite", "gemini-flash-lite-latest"]


def get_api_key() -> str:
    return os.environ.get("GEMINI_API_KEY", "").strip()


def is_configured() -> bool:
    return bool(get_api_key())


def _get_model_candidates():
    custom = os.environ.get("GEMINI_MODEL", "").strip()
    if custom:
        return [custom] + [m for m in DEFAULT_MODELS if m != custom]
    return list(DEFAULT_MODELS)


def _call_gemini(parts, system_instruction=None, max_tokens=700, json_mode=False):
    api_key = get_api_key()
    if not api_key:
        return None, "not_configured"

    payload = {
        "contents": [{"role": "user", "parts": parts}],
        "generationConfig": {
            "temperature": 0.35,
            "maxOutputTokens": max_tokens,
        },
    }
    if json_mode:
        payload["generationConfig"]["responseMimeType"] = "application/json"
    if system_instruction:
        payload["systemInstruction"] = {"parts": [{"text": system_instruction}]}

    body = json.dumps(payload).encode("utf-8")
    last_err = "unknown_error"

    for model_name in _get_model_candidates():
        url = f"{GEMINI_API_BASE}/{model_name}:generateContent"
        req = urllib.request.Request(
            url,
            data=body,
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": api_key,
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            candidates = data.get("candidates") or []
            if not candidates:
                last_err = "empty_response"
                continue
            text_parts = candidates[0].get("content", {}).get("parts") or []
            out_text = "".join(p.get("text", "") for p in text_parts).strip()
            if out_text:
                return out_text, f"gemini:{model_name}"
            last_err = "empty_text"
        except urllib.error.HTTPError as exc:
            last_err = f"http_{exc.code}"
            logging.warning("Gemini model %s returned HTTP %s", model_name, exc.code)
            if exc.code in (401, 403):
                return None, f"auth_error_{exc.code}"
            continue
        except Exception as exc:
            last_err = type(exc).__name__
            logging.warning("Gemini model %s failed: %s", model_name, last_err)
            continue

    return None, last_err


def generate_chat_reply(message: str, lang: str = "en", crop_context: str = "", role: str = "farmer"):
    """Role-aware bilingual agricultural assistant backed by Gemini free tier."""
    target_lang = "Kannada (ಕನ್ನಡ, clear simple Unicode)" if lang == "kn" else "English"
    role_guide = {
        "expert": "Respond concisely with agronomic depth suitable for an agricultural expert reviewing field cases.",
        "admin": "Respond concisely with platform/data quality awareness suitable for an agricultural system administrator.",
    }.get(role, "Respond warmly and clearly in simple, practical steps suitable for a farmer.")

    system = (
        f"You are KrishiRaksha (ಕೃಷಿರಕ್ಷಾ), a responsible AI agricultural assistant. "
        f"Reply strictly in {target_lang}. {role_guide} "
        "Never invent unverified chemical pesticide dosages or pretend to give a lab-confirmed diagnosis. "
        "Always remind farmers to verify chemical labels and consult their local agricultural officer (KVK) for severe outbreaks."
    )
    prompt = f"Context: {crop_context}\n\nQuestion: {message}".strip() if crop_context else message
    return _call_gemini([{"text": prompt}], system_instruction=system, max_tokens=650)


def analyze_unknown_leaf_image(img_bytes: bytes, mime_type: str = "image/jpeg", lang: str = "en"):
    """
    Gemini Vision fallback for REAL crop leaves outside the core 38 PlantVillage classes
    (e.g., Mango, Banana, Paddy/Rice, Coconut, Arecanut, Sugarcane, Onion, Chilli).
    Returns structured advisory dict compatible with /predict, or (None, reason).
    """
    b64 = base64.b64encode(img_bytes).decode("ascii")
    target_lang = "Kannada (ಕನ್ನಡ Unicode)" if lang == "kn" else "English"
    system = (
        "You are an expert plant pathologist assisting KrishiRaksha. "
        "First confirm whether the photo truly shows a plant leaf or crop foliage. "
        "If it is NOT a plant leaf, return {\"is_plant_leaf\": false, \"reason\": \"...\"}. "
        "If it IS a plant leaf, identify the most likely crop and disease (or healthy state) "
        f"and return ONLY valid JSON with all human-readable text in {target_lang} using this exact schema:\n"
        "{"
        "\"is_plant_leaf\": true, "
        "\"crop\": \"...\", "
        "\"disease\": \"...\", "
        "\"is_healthy\": false, "
        "\"confidence_percentage\": 65, "
        "\"overview\": \"...\", "
        "\"symptoms\": \"...\", "
        "\"causes\": \"...\", "
        "\"spread\": \"...\", "
        "\"prevention\": \"...\", "
        "\"treatment\": \"...\", "
        "\"precautions\": \"...\""
        "}\n"
        "Never claim 100% certainty; keep confidence realistic (40-85). Never invent unsafe chemical dosages."
    )
    parts = [
        {"text": "Analyze this crop leaf image and return the required JSON."},
        {"inline_data": {"mime_type": mime_type or "image/jpeg", "data": b64}},
    ]
    raw, provider = _call_gemini(parts, system_instruction=system, max_tokens=900, json_mode=True)
    if not raw:
        return None, provider

    try:
        parsed = json.loads(raw)
        if not isinstance(parsed, dict):
            return None, "invalid_json"
        return parsed, provider
    except Exception:
        return None, "json_parse_error"


def generate_action_plan(crop: str, disease: str, severity_pct: float, weather_summary: str, lang: str = "en"):
    """Generates a short, weather-aware step-by-step action plan."""
    target_lang = "Kannada (ಕನ್ನಡ Unicode)" if lang == "kn" else "English"
    system = (
        f"You are KrishiRaksha. Reply strictly in {target_lang} with 4-5 brief, numbered, practical steps "
        "combining crop health, severity, and weather timing. Never invent chemical dosages."
    )
    prompt = (
        f"Crop: {crop}\nCondition: {disease}\nEstimated severity: {severity_pct}%\n"
        f"Weather summary: {weather_summary}\nProvide immediate safe action steps."
    )
    return _call_gemini([{"text": prompt}], system_instruction=system, max_tokens=450)


def generate_community_hint(title: str, body: str, crop_tag: str = "", lang: str = "en"):
    """Drafts a clearly labeled AI helper suggestion for a community post."""
    target_lang = "Kannada (ಕನ್ನಡ Unicode)" if lang == "kn" else "English"
    system = (
        f"You are KrishiRaksha AI helper replying in {target_lang}. "
        "Provide a concise, helpful preliminary tip. Never pretend to be a human agricultural officer "
        "and never prescribe unverified chemical doses."
    )
    prompt = f"Crop: {crop_tag}\nTitle: {title}\nQuestion: {body}"
    return _call_gemini([{"text": prompt}], system_instruction=system, max_tokens=380)
