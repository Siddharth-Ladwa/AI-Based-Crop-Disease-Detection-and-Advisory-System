import '../lib/services/speech_text_sanitizer.dart';

void main() {
  print("=== KRISHIRAKSHA TEXT-TO-SPEECH VERIFICATION SUITE ===");

  // Test 1: English Test Sentence
  const enSentence =
      "Hello! Welcome to our Crop Disease Detection System. Upload a leaf image to identify the disease and get useful agricultural advice.";
  final sanitizedEn = SpeechTextSanitizer.sanitize(enSentence, 'en');
  print("\n1. English Test Sentence:");
  print("Input:  $enSentence");
  print("Output: $sanitizedEn");
  assert(sanitizedEn.contains("Hello"), "Must contain Hello");
  assert(sanitizedEn.contains("Welcome to our Crop Disease Detection System"), "Must contain welcome");
  assert(!sanitizedEn.contains('*') && !sanitizedEn.contains('#'), "No symbols");
  print("[PASS] English sentence verified successfully.");

  // Test 2: Kannada Test Sentence
  const knSentence =
      "ನಮಸ್ಕಾರ! ನಮ್ಮ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ವ್ಯವಸ್ಥೆಗೆ ಸ್ವಾಗತ. ರೋಗವನ್ನು ಪತ್ತೆಹಚ್ಚಲು ಎಲೆಯ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.";
  final sanitizedKn = SpeechTextSanitizer.sanitize(knSentence, 'kn');
  print("\n2. Kannada Test Sentence:");
  print("Input:  $knSentence");
  print("Output: $sanitizedKn");
  assert(sanitizedKn.contains("ನಮಸ್ಕಾರ"), "Must contain namaskara");
  assert(sanitizedKn.contains("ನಮ್ಮ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ವ್ಯವಸ್ಥೆಗೆ ಸ್ವಾಗತ"), "Must contain welcome");
  assert(sanitizedKn.runes.length > 20, "Must preserve Kannada runes");
  print("[PASS] Kannada sentence verified successfully.");

  // Test 3: Technical units & symbols expansion
  const enAdvisory = "Apply 2.5 g/L Mancozeb (75% WP) or 1 ml/L Score: Spray evenly.";
  final sanitizedAdvisoryEn = SpeechTextSanitizer.sanitize(enAdvisory, 'en');
  print("\n3. English Technical Units Expansion:");
  print("Input:  $enAdvisory");
  print("Output: $sanitizedAdvisoryEn");
  assert(sanitizedAdvisoryEn.contains("grams per liter"), "g/L expanded");
  assert(sanitizedAdvisoryEn.contains("percent"), "% expanded");
  assert(sanitizedAdvisoryEn.contains("wettable powder"), "WP expanded");
  assert(sanitizedAdvisoryEn.contains("milliliters per liter"), "ml/L expanded");
  assert(!sanitizedAdvisoryEn.contains("("), "parenthesis removed");
  assert(!sanitizedAdvisoryEn.contains(":"), "colon replaced with pause");
  print("[PASS] English technical units expansion verified.");

  // Test 4: Kannada Technical units & symbols expansion
  const knAdvisory = "ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ 2.5 g/L ಮ್ಯಾಂಕೋಜೆಬ್ (75% WP) ಅಥವಾ 1 ml/L ಸ್ಕೋರ್: ಸಮವಾಗಿ ಸಿಂಪಡಿಸಿ.";
  final sanitizedAdvisoryKn = SpeechTextSanitizer.sanitize(knAdvisory, 'kn');
  print("\n4. Kannada Technical Units Expansion:");
  print("Input:  $knAdvisory");
  print("Output: $sanitizedAdvisoryKn");
  assert(sanitizedAdvisoryKn.contains("ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ ಗ್ರಾಂ"), "Kannada g/L expanded");
  assert(sanitizedAdvisoryKn.contains("ಪ್ರತಿಶತ"), "Kannada % expanded");
  assert(sanitizedAdvisoryKn.contains("ಪುಡಿ"), "Kannada WP expanded");
  assert(sanitizedAdvisoryKn.contains("ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ ಮಿಲಿಲೀಟರ್"), "Kannada ml/L expanded");
  assert(!sanitizedAdvisoryKn.contains("("), "parenthesis removed");
  assert(!sanitizedAdvisoryKn.contains(":"), "colon replaced with pause");
  print("[PASS] Kannada technical units expansion verified.");

  print("\n=================================================");
  print("ALL TEXT-TO-SPEECH VERIFICATION TESTS PASSED (4/4)");
  print("=================================================");
}
