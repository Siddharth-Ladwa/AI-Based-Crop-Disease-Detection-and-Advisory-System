# -*- coding: utf-8 -*-
"""
Unique Agritech Modules:
1. Weather-aware disease outbreak risk & rain-free spray window advisor (Open-Meteo).
2. Smart spray dosage, tank count, and estimated cost calculator.
"""

import json
import urllib.request

DISTRICTS = {
    "bengaluru": {"name_en": "Bengaluru", "name_kn": "ಬೆಂಗಳೂರು", "lat": 12.9716, "lon": 77.5946},
    "mysuru": {"name_en": "Mysuru", "name_kn": "ಮೈಸೂರು", "lat": 12.2958, "lon": 76.6394},
    "mandya": {"name_en": "Mandya", "name_kn": "ಮಂಡ್ಯ", "lat": 12.5218, "lon": 76.8951},
    "hassan": {"name_en": "Hassan", "name_kn": "ಹಾಸನ", "lat": 13.0033, "lon": 76.1004},
    "shivamogga": {"name_en": "Shivamogga", "name_kn": "ಶಿವಮೊಗ್ಗ", "lat": 13.9299, "lon": 75.5681},
    "hubballi": {"name_en": "Hubballi-Dharwad", "name_kn": "ಹುಬ್ಬಳ್ಳಿ-ಧಾರವಾಡ", "lat": 15.3647, "lon": 75.1240},
    "belagavi": {"name_en": "Belagavi", "name_kn": "ಬೆಳಗಾವಿ", "lat": 15.8497, "lon": 74.4977},
    "kalaburagi": {"name_en": "Kalaburagi", "name_kn": "ಕಲಬುರಗಿ", "lat": 17.3297, "lon": 76.8343},
    "tumakuru": {"name_en": "Tumakuru", "name_kn": "ತುಮಕೂರು", "lat": 13.3379, "lon": 77.1173},
    "mangaluru": {"name_en": "Mangaluru", "name_kn": "ಮಂಗಳೂರು", "lat": 12.9141, "lon": 74.8560},
    "raichur": {"name_en": "Raichur", "name_kn": "ರಾಯಚೂರು", "lat": 16.2120, "lon": 77.3439},
    "pune": {"name_en": "Pune", "name_kn": "ಪುಣೆ", "lat": 18.5204, "lon": 73.8567},
}


def get_weather_outbreak_risk(district="bengaluru", lat=None, lon=None, is_healthy=False, lang="en"):
    """
    Fetches 24h weather forecast from Open-Meteo (no API key needed) and computes
    fungal/bacterial spread risk + best rain-free spray window.
    Falls back cleanly if offline.
    """
    is_kn = lang == "kn"
    key = (district or "bengaluru").strip().lower()
    info = DISTRICTS.get(key, DISTRICTS["bengaluru"])

    target_lat = float(lat) if lat is not None else info["lat"]
    target_lon = float(lon) if lon is not None else info["lon"]
    place_name = info["name_kn"] if is_kn else info["name_en"]

    url = (
        f"https://api.open-meteo.com/v1/forecast?latitude={target_lat}&longitude={target_lon}"
        "&current=temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m"
        "&hourly=precipitation_probability,relative_humidity_2m,temperature_2m"
        "&forecast_days=1&timezone=auto"
    )

    source = "live_open_meteo"
    temp = 26.0
    humidity = 68.0
    rain_now = 0.0
    wind = 8.0
    max_rain_prob_24h = 20

    try:
        req = urllib.request.Request(url, headers={"User-Agent": "KrishiRaksha/2.0"})
        with urllib.request.urlopen(req, timeout=5) as resp:
            payload = json.loads(resp.read().decode("utf-8"))
        cur = payload.get("current", {})
        temp = float(cur.get("temperature_2m", temp))
        humidity = float(cur.get("relative_humidity_2m", humidity))
        rain_now = float(cur.get("precipitation", rain_now))
        wind = float(cur.get("wind_speed_10m", wind))
        probs = payload.get("hourly", {}).get("precipitation_probability", []) or []
        if probs:
            max_rain_prob_24h = int(max(probs[:24]))
    except Exception:
        source = "offline_estimate"

    # Agronomic disease-spread score (warm + humid + rain favors fungal/bacterial spores)
    risk_score = 0
    if humidity >= 80:
        risk_score += 45
    elif humidity >= 65:
        risk_score += 28
    else:
        risk_score += 12

    if 18 <= temp <= 30:
        risk_score += 25
    else:
        risk_score += 12

    if rain_now > 0 or max_rain_prob_24h >= 60:
        risk_score += 30
    elif max_rain_prob_24h >= 30:
        risk_score += 15

    if risk_score >= 70:
        risk_level = "high"
        risk_label = "High Disease Spread Risk" if not is_kn else "ರೋಗ ಹರಡುವ ಹೆಚ್ಚಿನ ಅಪಾಯ"
    elif risk_score >= 45:
        risk_level = "moderate"
        risk_label = "Moderate Disease Spread Risk" if not is_kn else "ಮಧ್ಯಮ ರೋಗ ಹರಡುವ ಅಪಾಯ"
    else:
        risk_level = "low"
        risk_label = "Low Disease Spread Risk" if not is_kn else "ಕಡಿಮೆ ರೋಗ ಹರಡುವ ಅಪಾಯ"

    if rain_now > 0 or max_rain_prob_24h >= 60:
        spray_advice = (
            "Rain expected within 24h. Delay foliar spraying until a dry 4–6 hour window opens, or add a spreader-sticker."
            if not is_kn
            else "ಮುಂದಿನ 24 ಗಂಟೆಗಳಲ್ಲಿ ಮಳೆಯ ಸಾಧ್ಯತೆ ಇದೆ. ಕನಿಷ್ಠ 4–6 ಗಂಟೆ ಮಳೆ ಇಲ್ಲದ ಸಮಯ ನೋಡಿ ಸಿಂಪಡಣೆ ಮಾಡಿ."
        )
    elif wind > 18:
        spray_advice = (
            "High wind speed detected. Spray early morning (6–9 AM) when wind settles to avoid drift."
            if not is_kn
            else "ಗಾಳಿಯ ವೇಗ ಹೆಚ್ಚಾಗಿದೆ. ಬೆಳಿಗ್ಗೆ 6–9 ಗಂಟೆಯ ಒಳಗೆ ಗಾಳಿ ಕಡಿಮೆ ಇರುವಾಗ ಸಿಂಪಡಿಸಿ."
        )
    else:
        spray_advice = (
            "Favorable dry conditions. Best spray window: Early morning (6:30–9:30 AM) or late afternoon (4:00–6:00 PM)."
            if not is_kn
            else "ಒಣ ಹವಾಮಾನ ಅನುಕೂಲಕರವಾಗಿದೆ. ಉತ್ತಮ ಸಿಂಪಡಣೆ ಸಮಯ: ಬೆಳಿಗ್ಗೆ 6:30–9:30 ಅಥವಾ ಸಂಜೆ 4:00–6:00."
        )

    return {
        "district": place_name,
        "source": source,
        "temperature_c": round(temp, 1),
        "humidity_pct": round(humidity, 0),
        "wind_kmh": round(wind, 1),
        "rain_prob_24h": max_rain_prob_24h,
        "risk_score": min(100, risk_score),
        "risk_level": risk_level,
        "risk_label": risk_label,
        "spray_window_advice": spray_advice,
    }


def calculate_spray_dosage(
    is_healthy=False,
    severity_level="moderate",
    area_value=1.0,
    area_unit="acre",
    tank_liters=15.0,
    lang="en",
):
    """
    Calculates water volume, sprayer tanks, organic/protective formulation dose,
    and estimated cost in INR for a given farm area.
    """
    is_kn = lang == "kn"
    area_val = max(0.05, float(area_value))
    tank_cap = max(5.0, float(tank_liters))

    unit = (area_unit or "acre").lower()
    if unit == "gunta":
        acres = area_val / 40.0
    elif unit == "hectare":
        acres = area_val * 2.471
    else:
        acres = area_val

    if is_healthy:
        water_per_acre = 120.0  # Preventive foliar tonic / neem mist
        dose_per_liter_ml = 2.0  # Neem oil 1500 ppm preventive
        product_en = "Preventive Neem Oil (1500 ppm) / Bio-tonic"
        product_kn = "ತಡೆಗಟ್ಟುವ ಬೇವಿನ ಎಣ್ಣೆ (1500 ppm) / ಜೈವಿಕ ಪೋಷಕ"
        cost_per_liter_inr = 0.65
    elif severity_level == "severe":
        water_per_acre = 220.0
        dose_per_liter_ml = 2.5
        product_en = "Targeted Fungicide / Bactericide + Bio-sticker (per local KVK dose)"
        product_kn = "ಶಿಫಾರಸು ಮಾಡಿದ ಶಿಲೀಂಧ್ರನಾಶಕ + ಸ್ಟಿಕ್ಕರ್ (ಕೃಷಿ ಕೇಂದ್ರದ ಮಾರ್ಗದರ್ಶನದಂತೆ)"
        cost_per_liter_inr = 1.45
    else:
        water_per_acre = 180.0
        dose_per_liter_ml = 2.0
        product_en = "Neem / Copper-based or Bio-control Spray"
        product_kn = "ಬೇವಿನ ಎಣ್ಣೆ / ತಾಮ್ರ ಆಧಾರಿತ ಅಥವಾ ಜೈವಿಕ ಸಿಂಪಡಣೆ"
        cost_per_liter_inr = 1.05

    total_water_l = round(acres * water_per_acre, 1)
    tanks_needed = max(1, int(round(total_water_l / tank_cap)))
    total_formulation_ml = round(total_water_l * dose_per_liter_ml, 0)
    per_tank_ml = round(tank_cap * dose_per_liter_ml, 0)
    est_cost_min = int(round(total_formulation_ml * cost_per_liter_inr * 0.85))
    est_cost_max = int(round(total_formulation_ml * cost_per_liter_inr * 1.25))

    return {
        "acres_equivalent": round(acres, 2),
        "tank_liters": tank_cap,
        "total_water_liters": total_water_l,
        "tanks_needed": tanks_needed,
        "per_tank_dose_ml": per_tank_ml,
        "total_formulation_ml": total_formulation_ml,
        "product_guidance": product_kn if is_kn else product_en,
        "estimated_cost_inr": f"₹{est_cost_min} – ₹{est_cost_max}",
        "safety_note": (
            "Wear gloves & mask; avoid spraying during midday heat or strong wind."
            if not is_kn
            else "ಕೈಗವಸು ಮತ್ತು ಮಾಸ್ಕ್ ಧರಿಸಿ; ಮಧ್ಯಾಹ್ನದ ಬಿಸಿಲು ಅಥವಾ ಬಿರುಗಾಳಿಯಲ್ಲಿ ಸಿಂಪಡಿಸಬೇಡಿ."
        ),
    }
