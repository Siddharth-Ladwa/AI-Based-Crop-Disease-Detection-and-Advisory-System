# -*- coding: utf-8 -*-
"""
Comprehensive Agricultural Advisory Knowledge Base for Crop Disease Detection System.
Provides detailed, evidence-based agricultural recommendations in simple English and simple, natural Kannada.
Contains full, complete multi-point practical advice for all 38 crop disease classes.
"""

import os
import sys

# Ensure current package can be imported
cur_dir = os.path.dirname(os.path.abspath(__file__))
if cur_dir not in sys.path:
    sys.path.insert(0, cur_dir)

from crops_orchard import ORCHARD_CROPS
from crops_vine_field import VINE_FIELD_CROPS
from crops_solanaceous import SOLANACEOUS_CROPS

# Combine all 38 classes into master dictionary
ADVISORY_DB = {}
ADVISORY_DB.update(ORCHARD_CROPS)
ADVISORY_DB.update(VINE_FIELD_CROPS)
ADVISORY_DB.update(SOLANACEOUS_CROPS)

def get_advisory_for_class(raw_class, lang="en"):
    """
    Returns structured advisory for given class in requested language ('en' or 'kn').
    """
    data = ADVISORY_DB.get(raw_class)
    is_kn = lang.lower() == "kn"
    
    if not data:
        # Fallback if class not in explicit DB
        is_h = "healthy" in raw_class.lower()
        parts = raw_class.split("___") if "___" in raw_class else [raw_class, ""]
        crop = parts[0].replace("_", " ")
        disease = parts[1].replace("_", " ") if len(parts) > 1 else "Unknown"
        return {
            "crop": crop if not is_kn else "ಬೆಳೆ",
            "disease": (disease if not is_h else "Healthy Crop") if not is_kn else ("ಆರೋಗ್ಯಕರ ಬೆಳೆ" if is_h else "ರೋಗ"),
            "is_healthy": is_h,
            "overview": "Detailed agronomic information recorded for crop." if not is_kn else "ಬೆಳೆಯ ವಿವರವಾದ ಕೃಷಿ ಮಾಹಿತಿ ದಾಖಲಾಗಿದೆ.",
            "symptoms": "1. Monitor leaf color and turgor.\n2. Watch for early spots or discoloration." if not is_kn else "೧. ಎಲೆಯ ಬಣ್ಣ ಮತ್ತು ಬೆಳವಣಿಗೆಯನ್ನು ಗಮನಿಸಿ.\n೨. ಯಾವುದೇ ಕಲೆಗಳು ಅಥವಾ ಬಣ್ಣ ಬದಲಾವಣೆ ಇಲ್ಲದಿರುವುದನ್ನು ಖಚಿತಪಡಿಸಿಕೊಳ್ಳಿ.",
            "causes": "1. Environmental factors and seasonal humidity.\n2. Soil moisture fluctuations." if not is_kn else "೧. ಹವಾಮಾನ ಮತ್ತು ಕಾಲೋಚಿತ ತೇವಾಂಶ.\n೨. ಮಣ್ಣಿನ ತೇವಾಂಶದ ಏರಿಳಿತಗಳು.",
            "spread": "1. Natural airborne spore currents.\n2. Splashing rainfall and agricultural implements." if not is_kn else "೧. ಗಾಳಿಯ ನೈಸರ್ಗಿಕ ಪ್ರಸರಣ.\n೨. ಮಳೆಯ ಹನಿಗಳು ಮತ್ತು ಕೃಷಿ ಉಪಕರಣಗಳು.",
            "prevention": "1. Practice regular field sanitation.\n2. Maintain proper plant spacing.\n3. Implement balanced drip irrigation." if not is_kn else "೧. ತೋಟವನ್ನು ಸದಾ ಸ್ವಚ್ಛವಾಗಿಡಿ.\n೨. ಗಿಡಗಳ ನಡುವೆ ಸರಿಯಾದ ಅಂತರವಿರಲಿ.\n೩. ಹನಿ ನೀರಾವರಿ ಮೂಲಕ ಹಿತವಾದ ನೀರು ಕೊಡಿ.",
            "treatment": "1. Apply organic bio-fungicides or neem formulations.\n2. Consult local agricultural extension officers for university-approved treatments." if not is_kn else "೧. ಬೇವಿನ ಎಣ್ಣೆ ಅಥವಾ ಜೈವಿಕ ಶಿಲೀಂಧ್ರನಾಶಕ ಸಿಂಪಡಿಸಿ.\n೨. ಅಗತ್ಯವಿದ್ದಲ್ಲಿ ಸ್ಥಳೀಯ ಕೃಷಿ ಅಧಿಕಾರಿಯನ್ನು ಸಂಪರ್ಕಿಸಿ ಸೂಕ್ತ ಚಿಕಿತ್ಸೆ ನೀಡಿ.",
            "precautions": "1. Always wear protective gear during spray applications.\n2. Disinfect pruning tools between passes." if not is_kn else "೧. ಔಷಧಿ ಸಿಂಪಡಿಸುವಾಗ ಕಡ್ಡಾಯವಾಗಿ ಮುಖಗವಸು ಮತ್ತು ಕೈಗವಸು ಧರಿಸಿ.\n೨. ಕತ್ತರಿಸುವ ಉಪಕರಣಗಳನ್ನು ಸದಾ ಸ್ವಚ್ಛವಾಗಿಡಿ."
        }
        
    suffix = "_kn" if is_kn else "_en"
    return {
        "crop": data[f"crop{suffix}"],
        "disease": data[f"disease{suffix}"],
        "is_healthy": data["is_healthy"],
        "overview": data[f"overview{suffix}"],
        "symptoms": data[f"symptoms{suffix}"],
        "causes": data[f"causes{suffix}"],
        "spread": data[f"spread{suffix}"],
        "prevention": data[f"prevention{suffix}"],
        "treatment": data[f"treatment{suffix}"],
        "precautions": data[f"precautions{suffix}"]
    }
