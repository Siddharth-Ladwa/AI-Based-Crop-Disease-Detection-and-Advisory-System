import 'package:speech_to_text/speech_to_text.dart' as stt;

class SttService {
  static final SttService instance = SttService._internal();
  SttService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;

  bool get isListening => _isListening;
  bool get isAvailable => _isAvailable;

  Future<bool> init() async {
    if (!_isAvailable) {
      _isAvailable = await _speech.initialize(
        onError: (val) => _isListening = false,
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            _isListening = false;
          }
        },
      );
    }
    return _isAvailable;
  }

  Future<void> listen({
    required Function(String text) onResult,
    String languageCode = 'en_US',
  }) async {
    final available = await init();
    if (available) {
      _isListening = true;
      _speech.listen(
        onResult: (val) {
          if (val.recognizedWords.isNotEmpty) {
            onResult(val.recognizedWords);
          }
        },
        localeId: languageCode == 'kn' ? 'kn_IN' : 'en_US',
      );
    }
  }

  Future<void> stop() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
    }
  }
}
