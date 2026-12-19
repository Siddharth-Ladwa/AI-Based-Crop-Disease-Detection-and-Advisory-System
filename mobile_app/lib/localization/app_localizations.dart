import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    final loc = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (loc != null) return loc;
    final fallbackLocale = Localizations.maybeLocaleOf(context) ?? const Locale('kn', 'IN');
    return AppLocalizations(fallbackLocale);
  }

  static const _localizedValues = <String, Map<String, String>>{
    'en': {
      'app_name': 'KrishiRaksha',
      'app_tagline': 'AI Crop Disease Detection & Farmer Advisory',
      'welcome_farmer': 'Welcome, Farmer Friend!',
      'select_language': 'Select Your Language',
      'english': 'English',
      'kannada': 'ಕನ್ನಡ (Kannada)',
      'choose_lang_prompt': 'Please choose your preferred language for advice and detection:',
      'continue_btn': 'Continue',
      
      // Home
      'home_title': 'Farmer Dashboard',
      'quick_actions': 'Quick Actions',
      'take_photo': 'Take Leaf Photo',
      'upload_gallery': 'Upload from Gallery',
      'detect_disease': 'Diagnose Disease',
      'view_history': 'Prediction History',
      'about_app': 'About KrishiRaksha',
      'switch_lang': 'Language',
      'supported_crops': 'Supported Crops (14 Species, 38 Classes)',
      'banner_tip': 'Capture a well-lit close-up photo of the affected plant leaf for the most accurate AI diagnosis.',
      'backend_checking': 'Checking AI Engine...',
      'backend_online': 'AI Engine Ready (MobileNetV2 Online)',
      'backend_offline': 'Backend Offline (Click refresh icon)',

      // Upload / Camera
      'upload_screen_title': 'Plant Leaf Scanner',
      'camera_desc': 'Click a direct photo of the leaf using your phone camera',
      'gallery_desc': 'Select an existing plant photo from your device storage',
      'retake_image': 'Retake Photo',
      'choose_another': 'Choose Another',
      'analyze_leaf': 'Diagnose Leaf Now',
      'validating_image': 'Validating leaf quality...',
      'diagnosing': 'AI is analyzing your crop leaf...',
      'no_image_selected': 'No image selected yet. Please snap or pick a leaf image.',

      // Prediction Results
      'result_title': 'Diagnosis Results',
      'crop_label': 'Crop Species',
      'disease_label': 'Detected Condition',
      'confidence_score': 'Confidence Score',
      'status_healthy': 'Healthy Plant',
      'status_diseased': 'Disease Detected',
      'listen_advisory': 'Listen to Full Advisory',
      'listen_section': 'Listen to this section',
      'stop_audio': 'Stop Voice',
      'low_conf_title': 'Low Confidence Warning',
      'low_conf_msg': 'Unable to identify the disease confidently. Please capture or upload a clearer leaf image. Predictions are limited to the plant classes represented in the training dataset.',
      'save_history_success': 'Result saved to local history.',
      'tips_title': 'Tips for better results:',
      'tips_desc': '• Ensure strong natural lighting.\n• Focus sharply on the diseased portion of the leaf.\n• Avoid distant photos or blurry camera angles.',
      'alt_predictions_title': 'Top AI Diagnostic Probabilities',

      // Advisory Sections
      'advisory_title': 'Agricultural Advisory',
      'tab_overview': 'Overview',
      'tab_symptoms': 'Symptoms',
      'tab_causes': 'Causes & Spread',
      'tab_treatment': 'Treatment & Prevention',
      'overview_heading': 'Condition Overview',
      'symptoms_heading': 'Visible Leaf Symptoms',
      'causes_heading': 'Causes & Favorable Factors',
      'spread_heading': 'How Disease Spreads',
      'prevention_heading': 'Prevention & Cultural Practices',
      'treatment_heading': 'Recommended Agricultural Treatment',
      'precautions_heading': 'General Farming Precautions',

      // History
      'history_title': 'Previous Diagnoses',
      'no_history': 'No previous predictions saved.',
      'clear_all': 'Clear All History',
      'delete_entry': 'Delete',
      'confirm_clear': 'Are you sure you want to delete all saved records?',
      'cancel': 'Cancel',
      'confirm': 'Delete',

      // About
      'about_title': 'About the System',
      'about_proj_title': 'Project Objective',
      'about_proj_desc': 'An AI-powered Mobile Application empowering farmers to diagnose plant leaf diseases in real-time and access science-backed agricultural treatments in English and Kannada.',
      'about_tech_title': 'Technology Stack',
      'about_ml_title': 'Machine Learning Approach',
      'about_ml_desc': 'Trained on 54,305 PlantVillage images using MobileNetV2 Transfer Learning with ImageNet weights, evaluated with stratified splitting and fine-tuned for high accuracy on mobile devices.',
      'about_dataset_title': 'Dataset Information',
      'about_dataset_desc': '14 agricultural crop species, 26 foliar diseases, and 12 healthy controls from the PlantVillage dataset.',
      'about_limits_title': 'System Limitations',
      'about_limits_desc': 'Diagnosis is limited to the 38 supported plant classes. Non-plant images or poorly lit photos will trigger the low confidence warning.',
      'server_config_title': 'Flask Backend Server URL',
      'server_config_desc': 'Default for Web/Desktop is http://127.0.0.1:5000. For physical Android devices, enter your laptop Wi-Fi IP.',
      'save_btn': 'Save',

      // Common
      'error': 'Error',
      'network_error': 'Failed to connect to backend server. Please verify your connection.',
      'ok': 'OK',
    },
    'kn': {
      'app_name': 'ಕೃಷಿರಕ್ಷಾ',
      'app_tagline': 'ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ಆಧಾರಿತ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ಮತ್ತು ಕೃಷಿ ಸಲಹಾ ವ್ಯವಸ್ಥೆ',
      'welcome_farmer': 'ರೈತ ಮಿತ್ರರಿಗೆ ಆತ್ಮೀಯ ಸ್ವಾಗತ!',
      'select_language': 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'english': 'English (ಇಂಗ್ಲಿಷ್)',
      'kannada': 'ಕನ್ನಡ',
      'choose_lang_prompt': 'ದಯವಿಟ್ಟು ಮಾಹಿತಿ ಮತ್ತು ರೋಗ ಪತ್ತೆಗಾಗಿ ನಿಮ್ಮ ಆದ್ಯತೆಯ ಭಾಷೆಯನ್ನು ಆರಿಸಿ:',
      'continue_btn': 'ಮುಂದುವರಿಯಿರಿ',

      // Home
      'home_title': 'ರೈತ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
      'quick_actions': 'ತ್ವರಿತ ಸೇವೆಗಳು',
      'take_photo': 'ಎಲೆಯ ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'upload_gallery': 'ಗ್ಯಾಲರಿಯಿಂದ ಆಯ್ಕೆಮಾಡಿ',
      'detect_disease': 'ರೋಗ ತಪಾಸಣೆ',
      'view_history': 'ಹಿಂದಿನ ತಪಾಸಣಾ ಇತಿಹಾಸ',
      'about_app': 'ಕೃಷಿರಕ್ಷಾ ಮಾಹಿತಿ',
      'switch_lang': 'ಭಾಷೆ ಬದಲಿಸಿ',
      'supported_crops': 'ಬೆಂಬಲಿತ ಬೆಳೆಗಳು (೧೪ ಜಾತಿಗಳು, ೩೮ ವರ್ಗಗಳು)',
      'banner_tip': 'ನಿಖರವಾದ ರೋಗ ಪತ್ತೆಗಾಗಿ ಸೂರ್ಯನ ಬೆಳಕಿನಲ್ಲಿ ಎಲೆಯ ಹತ್ತಿರದ ಸ್ಪಷ್ಟ ಫೋಟೋವನ್ನು ತೆಗೆಯಿರಿ.',
      'backend_checking': 'ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ಎಂಜಿನ್ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ...',
      'backend_online': 'ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ಎಂಜಿನ್ ಸಿದ್ಧವಾಗಿದೆ',
      'backend_offline': 'ಸರ್ವರ್ ಸಂಪರ್ಕದಲ್ಲಿಲ್ಲ (ಮರುಲೋಡ್ ಮಾಡಿ)',

      // Upload / Camera
      'upload_screen_title': 'ಎಲೆ ಸ್ಕ್ಯಾನರ್',
      'camera_desc': 'ಕ್ಯಾಮರಾ ಮೂಲಕ ಎಲೆಯ ನೇರ ಚಿತ್ರವನ್ನು ಸೆರೆಹಿಡಿಯಿರಿ',
      'gallery_desc': 'ಫೋನ್‌ನಲ್ಲಿರುವ ಹಿಂದಿನ ಎಲೆಯ ಫೋಟೋವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'retake_image': 'ಮತ್ತೊಮ್ಮೆ ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'choose_another': 'ಬೇರೆ ಫೋಟೋ ಆರಿಸಿ',
      'analyze_leaf': 'ರೋಗ ಪರೀಕ್ಷೆ ಮಾಡಿ',
      'validating_image': 'ಚಿತ್ರದ ಗುಣಮಟ್ಟ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ...',
      'diagnosing': 'ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆಯು ಎಲೆಯನ್ನು ಪರೀಕ್ಷಿಸುತ್ತಿದೆ...',
      'no_image_selected': 'ಯಾವುದೇ ಫೋಟೋ ಆಯ್ಕೆಯಾಗಿಲ್ಲ. ದಯವಿಟ್ಟು ಎಲೆಯ ಫೋಟೋ ತೆಗೆಯಿರಿ.',

      // Prediction Results
      'result_title': 'ರೋಗ ತಪಾಸಣಾ ಫಲಿತಾಂಶ',
      'crop_label': 'ಬೆಳೆಯ ಹೆಸರು',
      'disease_label': 'ಕಂಡುಬಂದ ರೋಗ',
      'confidence_score': 'ಖಚಿತತೆಯ ಪ್ರಮಾಣ',
      'status_healthy': 'ಆರೋಗ್ಯಕರ ಬೆಳೆ',
      'status_diseased': 'ರೋಗಪೀಡಿತ ಬೆಳೆ',
      'listen_advisory': 'ಸಂಪೂರ್ಣ ಸಲಹೆ ಆಲಿಸಿ',
      'listen_section': 'ಈ ವಿಭಾಗ ಆಲಿಸಿ',
      'stop_audio': 'ಧ್ವನಿ ನಿಲ್ಲಿಸಿ',
      'low_conf_title': 'ಕಡಿಮೆ ಖಚಿತತೆಯ ಎಚ್ಚರಿಕೆ',
      'low_conf_msg': 'ರೋಗವನ್ನು ಖಚಿತವಾಗಿ ಗುರುತಿಸಲು ಸಾಧ್ಯವಾಗುತ್ತಿಲ್ಲ. ದಯವಿಟ್ಟು ಸ್ಪಷ್ಟವಾದ ಎಲೆಯ ಛಾಯಾಚಿತ್ರವನ್ನು ತೆಗೆಯಿರಿ ಅಥವಾ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ. ಮುನ್ಸೂಚನೆಗಳು ತರಬೇತಿ ಪಡೆದ ಸಸ್ಯ ವರ್ಗಗಳಿಗೆ ಮಾತ್ರ ಸೀಮಿತವಾಗಿವೆ.',
      'save_history_success': 'ಫಲಿತಾಂಶವನ್ನು ಇತಿಹಾಸದಲ್ಲಿ ಉಳಿಸಲಾಗಿದೆ.',
      'tips_title': 'ಉತ್ತಮ ಫಲಿತಾಂಶಕ್ಕಾಗಿ ಸಲಹೆಗಳು:',
      'tips_desc': '• ಉತ್ತಮ ನೈಸರ್ಗಿಕ ಬೆಳಕಿನಲ್ಲಿ ಎಲೆಯ ಫೋಟೋ ತೆಗೆಯಿರಿ.\n• ರೋಗವಿರುವ ಎಲೆಯ ಭಾಗವನ್ನು ಸ್ಪಷ್ಟವಾಗಿ ತೋರಿಸಿ.\n• ಅಸ್ಪಷ್ಟ ಅಥವಾ ಮಬ್ಬಾದ ಫೋಟೋಗಳನ್ನು ತಪ್ಪಿಸಿ.',
      'alt_predictions_title': 'ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆಯ ಇತರ ಸಂಭವನೀಯತೆಗಳು',

      // Advisory Sections
      'advisory_title': 'ಕೃಷಿ ಸಲಹೆಗಳು ಮತ್ತು ಪರಿಹಾರ',
      'tab_overview': 'ವಿವರಣೆ',
      'tab_symptoms': 'ಲಕ್ಷಣಗಳು',
      'tab_causes': 'ಕಾರಣಗಳು',
      'tab_treatment': 'ಚಿಕಿತ್ಸೆ ಮತ್ತು ತಡೆಗಟ್ಟುವಿಕೆ',
      'overview_heading': 'ರೋಗದ ಹಿನ್ನೆಲೆ ಮತ್ತು ವಿವರಣೆ',
      'symptoms_heading': 'ಗೋಚರಿಸುವ ಎಲೆಯ ಲಕ್ಷಣಗಳು',
      'causes_heading': 'ರೋಗಕ್ಕೆ ಮುಖ್ಯ ಕಾರಣಗಳು ಮತ್ತು ಹವಾಮಾನ',
      'spread_heading': 'ರೋಗ ಹೇಗೆ ಹರಡುತ್ತದೆ?',
      'prevention_heading': 'ತಡೆಗಟ್ಟುವ ಮುನ್ನೆಚ್ಚರಿಕೆ ಕ್ರಮಗಳು',
      'treatment_heading': 'ಶಿಫಾರಸು ಮಾಡಿದ ಕೃಷಿ ಚಿಕಿತ್ಸೆ',
      'precautions_heading': 'ಸಾಮಾನ್ಯ ತೋಟಗಾರಿಕಾ ಜಾಗರೂಕತೆಗಳು',

      // History
      'history_title': 'ಹಿಂದಿನ ತಪಾಸಣೆಗಳು',
      'no_history': 'ಯಾವುದೇ ಹಿಂದಿನ ದಾಖಲೆಗಳು ಲಭ್ಯವಿಲ್ಲ.',
      'clear_all': 'ಎಲ್ಲವನ್ನೂ ಅಳಿಸಿ',
      'delete_entry': 'ತೆಗೆದುಹಾಕಿ',
      'confirm_clear': 'ಎಲ್ಲಾ ಉಳಿಸಿದ ದಾಖಲೆಗಳನ್ನು ಅಳಿಸಲು ನೀವು ಖಚಿತವಾಗಿದ್ದೀರಾ?',
      'cancel': 'ರದ್ದುಮಾಡಿ',
      'confirm': 'ಅಳಿಸಿ',

      // About
      'about_title': 'ಅಪ್ಲಿಕೇಶನ್ ಮಾಹಿತಿ',
      'about_proj_title': 'ಯೋಜನೆಯ ಉದ್ದೇಶ',
      'about_proj_desc': 'ರೈತರು ಮೊಬೈಲ್ ಮೂಲಕ ಸುಲಭವಾಗಿ ಬೆಳೆ ರೋಗಗಳನ್ನು ಗುರುತಿಸಿ, ಕನ್ನಡ ಮತ್ತು ಇಂಗ್ಲಿಷ್ ಭಾಷೆಗಳಲ್ಲಿ ವಿಜ್ಞಾನ ಸಮ್ಮತ ಕೃಷಿ ಪರಿಹಾರಗಳನ್ನು ಪಡೆಯಲು ರೂಪಿಸಲಾದ ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ತಂತ್ರಜ್ಞಾನ.',
      'about_tech_title': 'ಬಳಸಿದ ತಂತ್ರಜ್ಞಾನಗಳು',
      'about_ml_title': 'ಯಂತ್ರ ಕಲಿಕೆ ತಂತ್ರಜ್ಞಾನ',
      'about_ml_desc': 'ಮೊಬೈಲ್ ನೆಟ್ (MobileNetV2) ಮಾದರಿಯನ್ನು ೫೪,೩೦೫ ನೈಜ ಎಲೆಗಳ ಚಿತ್ರಗಳ ಮೇಲೆ ತರಬೇತುಗೊಳಿಸಲಾಗಿದೆ.',
      'about_dataset_title': 'ಡೇಟಾಸೆಟ್ ಮಾಹಿತಿ',
      'about_dataset_desc': '೧೪ ಪ್ರಮುಖ ಕೃಷಿ ಬೆಳೆಗಳು, ೨೬ ಎಲೆ ರೋಗಗಳು ಮತ್ತು ೧೨ ಆರೋಗ್ಯಕರ ಮಾದರಿಗಳನ್ನು ಒಳಗೊಂಡಿದೆ.',
      'about_limits_title': 'ವ್ಯವಸ್ಥೆಯ ಮಿತಿಗಳು',
      'about_limits_desc': 'ಕೇವಲ ಬೆಂಬಲಿತ ೩೮ ಸಸ್ಯ ವರ್ಗಗಳಿಗೆ ಮಾತ್ರ ರೋಗ ಪತ್ತೆ ಸೀಮಿತವಾಗಿದೆ. ಮಬ್ಬಾದ ಚಿತ್ರಗಳಿಗೆ ಕಡಿಮೆ ಖಚಿತತೆಯ ಎಚ್ಚರಿಕೆ ತೋರಿಸಲಾಗುತ್ತದೆ.',
      'server_config_title': 'ಸರ್ವರ್ ಸಂಪರ್ಕ ವಿಳಾಸ',
      'server_config_desc': 'ಸ್ಥಳೀಯ ಗಣಕಯಂತ್ರ ಅಥವಾ ವೈ-ಫೈ ಐಪಿ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ.',
      'save_btn': 'ಉಳಿಸಿ',

      // Common
      'error': 'ದೋಷ',
      'network_error': 'ಸರ್ವರ್ ಸಂಪರ್ಕ ಸಾಧಿಸಲು ಸಾಧ್ಯವಾಗಿಲ್ಲ. ದಯವಿಟ್ಟು ಪರಿಶೀಲಿಸಿ.',
      'ok': 'ಸರಿ',
    }
  };

  String translate(String key) {
    final code = locale.languageCode.toLowerCase();
    final Map<String, String>? map = code.startsWith('kn')
        ? _localizedValues['kn']
        : _localizedValues['en'];
    return map?[key] ?? _localizedValues['kn']?[key] ?? _localizedValues['en']?[key] ?? key;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'kn'].contains(locale.languageCode.toLowerCase());

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => true;
}
