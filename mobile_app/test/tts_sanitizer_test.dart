import 'package:flutter_test/flutter_test.dart';
import 'package:crop_disease_app/services/speech_text_sanitizer.dart';

void main() {
  group('Text-to-Speech Sanitizer & Speech Engine Verification Tests', () {
    test('Verifies English test sentence sanitization', () {
      const enSentence =
          "Hello! Welcome to our Crop Disease Detection System. Upload a leaf image to identify the disease and get useful agricultural advice.";
      final sanitized = SpeechTextSanitizer.sanitize(enSentence, 'en');

      expect(sanitized, isNotEmpty);
      expect(sanitized, contains("Hello"));
      expect(sanitized, contains("Welcome to our Crop Disease Detection System"));
      expect(sanitized, contains("Upload a leaf image to identify the disease and get useful agricultural advice"));
      // Ensure no raw markdown or symbols remain
      expect(sanitized.contains('*'), isFalse);
      expect(sanitized.contains('#'), isFalse);
    });

    test('Verifies Kannada test sentence sanitization', () {
      const knSentence =
          "ನಮಸ್ಕಾರ! ನಮ್ಮ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ವ್ಯವಸ್ಥೆಗೆ ಸ್ವಾಗತ. ರೋಗವನ್ನು ಪತ್ತೆಹಚ್ಚಲು ಎಲೆಯ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.";
      final sanitized = SpeechTextSanitizer.sanitize(knSentence, 'kn');

      expect(sanitized, isNotEmpty);
      expect(sanitized, contains("ನಮಸ್ಕಾರ"));
      expect(sanitized, contains("ನಮ್ಮ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ವ್ಯವಸ್ಥೆಗೆ ಸ್ವಾಗತ"));
      expect(sanitized, contains("ರೋಗವನ್ನು ಪತ್ತೆಹಚ್ಚಲು ಎಲೆಯ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ"));
      // Unicode characters must be perfectly intact
      expect(sanitized.runes.length, greaterThan(20));
    });

    test('English unit expansions: g/L, ml/L, %, WP', () {
      const rawText = "Spray 2.5 g/L Mancozeb 75% WP or 1 ml/L score.";
      final sanitized = SpeechTextSanitizer.sanitize(rawText, 'en');

      expect(sanitized, contains("grams per liter"));
      expect(sanitized, contains("percent"));
      expect(sanitized, contains("wettable powder"));
      expect(sanitized, contains("milliliters per liter"));
      expect(sanitized.contains("g/L"), isFalse);
      expect(sanitized.contains("%"), isFalse);
      expect(sanitized.contains("WP"), isFalse);
    });

    test('Kannada unit expansions: g/L, ml/L, %, WP', () {
      const rawText = "ಪ್ರತಿ ಲೀಟರ್‌ಗೆ ೨ g/L ಮ್ಯಾಂಕೋಜೆಬ್ 75% WP ಸಿಂಪಡಿಸಿ.";
      final sanitized = SpeechTextSanitizer.sanitize(rawText, 'kn');

      expect(sanitized, contains("ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ ಗ್ರಾಂ"));
      expect(sanitized, contains("ಪ್ರತಿಶತ"));
      expect(sanitized, contains("ಪುಡಿ"));
      expect(sanitized.contains("g/L"), isFalse);
      expect(sanitized.contains("%"), isFalse);
      expect(sanitized.contains("WP"), isFalse);
    });

    test('Punctuation, colons and markdown removal without dropping content', () {
      const rawMarkdown = "### Overview:\n* Step 1: Clean infected vines.\n* Step 2: Use drip irrigation.";
      final sanitized = SpeechTextSanitizer.sanitize(rawMarkdown, 'en');

      expect(sanitized.contains("###"), isFalse);
      expect(sanitized.contains("*"), isFalse);
      expect(sanitized.contains(":"), isFalse); // Replaced with breath pause
      expect(sanitized, contains("Overview"));
      expect(sanitized, contains("Clean infected vines"));
      expect(sanitized, contains("Use drip irrigation"));
    });
  });
}
