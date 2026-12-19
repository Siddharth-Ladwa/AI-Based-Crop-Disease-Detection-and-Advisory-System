import '../services/speech_text_sanitizer.dart';

class AdvisoryModel {
  final String crop;
  final String disease;
  final bool isHealthy;
  final String overview;
  final String symptoms;
  final String causes;
  final String spread;
  final String prevention;
  final String treatment;
  final String precautions;

  AdvisoryModel({
    required this.crop,
    required this.disease,
    required this.isHealthy,
    required this.overview,
    required this.symptoms,
    required this.causes,
    required this.spread,
    required this.prevention,
    required this.treatment,
    required this.precautions,
  });

  factory AdvisoryModel.fromJson(Map<String, dynamic> json) {
    return AdvisoryModel(
      crop: json['crop'] ?? '',
      disease: json['disease'] ?? '',
      isHealthy: json['is_healthy'] ?? false,
      overview: json['overview'] ?? '',
      symptoms: json['symptoms'] ?? '',
      causes: json['causes'] ?? '',
      spread: json['spread'] ?? '',
      prevention: json['prevention'] ?? '',
      treatment: json['treatment'] ?? '',
      precautions: json['precautions'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'crop': crop,
      'disease': disease,
      'is_healthy': isHealthy,
      'overview': overview,
      'symptoms': symptoms,
      'causes': causes,
      'spread': spread,
      'prevention': prevention,
      'treatment': treatment,
      'precautions': precautions,
    };
  }

  static String _cleanForSpeech(String text, String language) {
    return SpeechTextSanitizer.sanitize(text, language);
  }

  String toSpeechText([String language = 'en']) {
    final isKn = language.toLowerCase().startsWith('kn');

    if (isKn) {
      if (isHealthy) {
        return "ನಮಸ್ಕಾರ ರೈತ ಮಿತ್ರರೇ. ಬೆಳೆಯ ಹೆಸರು $crop. ಸ್ಥಿತಿ $disease. "
            "ವಿವರಣೆ, ${_cleanForSpeech(overview, 'kn')}. "
            "ಬೆಳೆಯ ಆರೋಗ್ಯ ಲಕ್ಷಣಗಳು, ${_cleanForSpeech(symptoms, 'kn')}. "
            "ಉತ್ತಮ ಬೆಳವಣಿಗೆಯ ಕಾರಣಗಳು, ${_cleanForSpeech(causes, 'kn')}. "
            "ಬೆಳೆ ಸಂರಕ್ಷಣಾ ಪದ್ಧತಿಗಳು, ${_cleanForSpeech(prevention, 'kn')}. "
            "ಶಿಫಾರಸು ಮಾಡಿದ ಪೋಷಕಾಂಶಗಳ ನಿರ್ವಹಣೆ, ${_cleanForSpeech(treatment, 'kn')}. "
            "ಸಾಮಾನ್ಯ ಕೃಷಿ ಜಾಗರೂಕತೆಗಳು, ${_cleanForSpeech(precautions, 'kn')}.";
      }
      return "ನಮಸ್ಕಾರ ರೈತ ಮಿತ್ರರೇ. ಬೆಳೆಯ ಹೆಸರು $crop. ಕಂಡುಬಂದ ರೋಗ $disease. "
          "ರೋಗದ ಹಿನ್ನೆಲೆ ಮತ್ತು ವಿವರಣೆ, ${_cleanForSpeech(overview, 'kn')}. "
          "ಎಲೆಯ ಪ್ರಮುಖ ಲಕ್ಷಣಗಳು, ${_cleanForSpeech(symptoms, 'kn')}. "
          "ರೋಗಕ್ಕೆ ಮುಖ್ಯ ಕಾರಣಗಳು, ${_cleanForSpeech(causes, 'kn')}. "
          "ರೋಗ ಹರಡುವ ವಿಧಾನ, ${_cleanForSpeech(spread, 'kn')}. "
          "ಶಿಫಾರಸು ಮಾಡಿದ ಕೃಷಿ ಚಿಕಿತ್ಸೆ, ${_cleanForSpeech(treatment, 'kn')}. "
          "ತಡೆಗಟ್ಟುವ ಮುನ್ನೆಚ್ಚರಿಕೆ ಕ್ರಮಗಳು, ${_cleanForSpeech(prevention, 'kn')}. "
          "ಸಾಮಾನ್ಯ ಕೃಷಿ ಜಾಗರೂಕತೆಗಳು, ${_cleanForSpeech(precautions, 'kn')}.";
    } else {
      if (isHealthy) {
        return "Hello farmer friend. Crop, $crop. Condition, $disease. "
            "Overview, ${_cleanForSpeech(overview, 'en')}. "
            "Healthy characteristics, ${_cleanForSpeech(symptoms, 'en')}. "
            "Optimal growth factors, ${_cleanForSpeech(causes, 'en')}. "
            "Preventative care, ${_cleanForSpeech(prevention, 'en')}. "
            "Nutrient management, ${_cleanForSpeech(treatment, 'en')}. "
            "General precautions, ${_cleanForSpeech(precautions, 'en')}.";
      }
      return "Hello farmer friend. Crop, $crop. Detected disease, $disease. "
          "Overview, ${_cleanForSpeech(overview, 'en')}. "
          "Visible leaf symptoms, ${_cleanForSpeech(symptoms, 'en')}. "
          "Causes and triggers, ${_cleanForSpeech(causes, 'en')}. "
          "How disease spreads, ${_cleanForSpeech(spread, 'en')}. "
          "Recommended agricultural treatment, ${_cleanForSpeech(treatment, 'en')}. "
          "Prevention and management, ${_cleanForSpeech(prevention, 'en')}. "
          "Farming precautions, ${_cleanForSpeech(precautions, 'en')}.";
    }
  }

  String toSectionSpeechText(String sectionKey, [String language = 'en']) {
    final isKn = language.toLowerCase().startsWith('kn');
    switch (sectionKey) {
      case 'overview':
        return isKn
            ? "ರೋಗದ ವಿವರಣೆ, ${_cleanForSpeech(overview, 'kn')}"
            : "Disease Overview, ${_cleanForSpeech(overview, 'en')}";
      case 'symptoms':
        return isKn
            ? "ಎಲೆಯ ಲಕ್ಷಣಗಳು, ${_cleanForSpeech(symptoms, 'kn')}"
            : "Visible Symptoms, ${_cleanForSpeech(symptoms, 'en')}";
      case 'causes':
        return isKn
            ? "ರೋಗದ ಕಾರಣಗಳು, ${_cleanForSpeech(causes, 'kn')}"
            : "Causes, ${_cleanForSpeech(causes, 'en')}";
      case 'spread':
        return isKn
            ? "ಹರಡುವ ವಿಧಾನ, ${_cleanForSpeech(spread, 'kn')}"
            : "How disease spreads, ${_cleanForSpeech(spread, 'en')}";
      case 'treatment':
        return isKn
            ? "ಶಿಫಾರಸು ಮಾಡಿದ ಕೃಷಿ ಚಿಕಿತ್ಸೆ, ${_cleanForSpeech(treatment, 'kn')}"
            : "Recommended Treatment, ${_cleanForSpeech(treatment, 'en')}";
      case 'prevention':
        return isKn
            ? "ತಡೆಗಟ್ಟುವ ಕ್ರಮಗಳು, ${_cleanForSpeech(prevention, 'kn')}"
            : "Prevention, ${_cleanForSpeech(prevention, 'en')}";
      case 'precautions':
        return isKn
            ? "ಸಾಮಾನ್ಯ ಕೃಷಿ ಜಾಗರೂಕತೆಗಳು, ${_cleanForSpeech(precautions, 'kn')}"
            : "General Precautions, ${_cleanForSpeech(precautions, 'en')}";
      default:
        return toSpeechText(language);
    }
  }
}
