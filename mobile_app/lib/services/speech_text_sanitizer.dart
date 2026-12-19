/// Professional Speech Text Sanitizer for Agricultural TTS.
/// Preprocesses both English and Kannada agricultural text into clean,
/// natural, and phonetically fluent sentences without spoken symbols or punctuation.
class SpeechTextSanitizer {
  static String sanitize(String rawText, String language) {
    if (rawText.isEmpty) return '';
    final isKn = language.toLowerCase().startsWith('kn');
    String text = rawText;

    // 1. Remove markdown formatting markers (*, #, _, `, ~)
    text = text.replaceAll(RegExp(r'[\*\#\_`~]'), '');

    // 2. Remove bullet point characters and decorative icons
    text = text.replaceAll(RegExp(r'^[•·▪▫\-\–\—\+]\s*', multiLine: true), '');
    text = text.replaceAll(RegExp(r'[•·▪▫]'), ' ');

    // 3. Remove list numbering at start of lines (e.g., "1. ", "2) ", "೧. ", "೨) ")
    text = text.replaceAll(RegExp(r'^[0-9೧೨೩೪೫೬೭೮೯]+[\.\)\-]\s*', multiLine: true), '');
    text = text.replaceAll(RegExp(r'\s+[0-9೧೨೩೪೫೬೭೮೯]+[\.\)\-]\s+'), ' ');

    if (isKn) {
      // 4. Kannada Agricultural Units & Abbreviations
      text = text.replaceAll(RegExp(r'\b(g/L|g/l|ಗ್ರಾಂ/ಲೀ)\b', caseSensitive: false), ' ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ ಗ್ರಾಂ ');
      text = text.replaceAll(RegExp(r'\b(ml/L|ml/l|ಮಿ\.ಲೀ/ಲೀ)\b', caseSensitive: false), ' ಪ್ರತಿ ಲೀಟರ್ ನೀರಿಗೆ ಮಿಲಿಲೀಟರ್ ');
      text = text.replaceAll(RegExp(r'\b(kg/ha|ಕೆ\.ಜಿ/ಹೆ)\b', caseSensitive: false), ' ಪ್ರತಿ ಹೆಕ್ಟೇರಿಗೆ ಕಿಲೋಗ್ರಾಂ ');
      text = text.replaceAll('%', ' ಪ್ರತಿಶತ ');
      text = text.replaceAll(RegExp(r'\bWP\b', caseSensitive: false), ' ಪುಡಿ ');
      text = text.replaceAll(RegExp(r'\bEC\b', caseSensitive: false), ' ದ್ರವ ');
      text = text.replaceAll('/', ' ಅಥವಾ ');

      // Remove parenthesis and brackets without reading them
      text = text.replaceAll(RegExp(r'[\(\)\[\]\{\}]'), ' ');
      // Replace colons and semicolons with natural breath pauses
      text = text.replaceAll(':', ', ');
      text = text.replaceAll(';', ', ');
      text = text.replaceAll('-', ' ');
    } else {
      // 5. English Agricultural Units & Abbreviations
      text = text.replaceAll(RegExp(r'\b(g/L|g/l)\b', caseSensitive: false), ' grams per liter ');
      text = text.replaceAll(RegExp(r'\b(ml/L|ml/l)\b', caseSensitive: false), ' milliliters per liter ');
      text = text.replaceAll(RegExp(r'\b(kg/ha)\b', caseSensitive: false), ' kilograms per hectare ');
      text = text.replaceAll('%', ' percent ');
      text = text.replaceAll(RegExp(r'\bWP\b', caseSensitive: false), ' wettable powder ');
      text = text.replaceAll(RegExp(r'\bEC\b', caseSensitive: false), ' emulsifiable concentrate ');
      text = text.replaceAll('/', ' or ');

      // Remove parenthesis and brackets without reading them
      text = text.replaceAll(RegExp(r'[\(\)\[\]\{\}]'), ' ');
      // Replace colons and semicolons with natural breath pauses
      text = text.replaceAll(':', ', ');
      text = text.replaceAll(';', ', ');
      text = text.replaceAll('-', ' ');
    }

    // 6. Normalize punctuation, breath pauses, and whitespace
    text = text.replaceAll('\n', '. ');
    text = text.replaceAll(RegExp(r'\.{2,}'), '.'); // Remove "..." or ".."
    text = text.replaceAllMapped(RegExp(r'([,\.\!\?])([^\s0-9])'), (m) => '${m[1]} ${m[2]}');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    return text;
  }
}
