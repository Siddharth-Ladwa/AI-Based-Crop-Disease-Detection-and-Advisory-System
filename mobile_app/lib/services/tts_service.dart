import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'speech_text_sanitizer.dart';

/// Professional Text-to-Speech service supporting fluent, natural English
/// and clear, authentically pronounced Kannada.
/// Features voice discovery, language-specific rate/pitch calibration,
/// sentence chunking for long advisory text, and synchronized playback tracking.
class TtsService {
  static final TtsService instance = TtsService._internal();
  TtsService._internal();

  FlutterTts? _flutterTts;
  bool _isInitialized = false;
  bool _isCancelled = false;

  // Reactive state notifiers for UI synchronization
  final ValueNotifier<String?> currentPlayingId = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);

  // Backwards compatibility callback
  Function(bool)? onPlaybackChanged;

  // Cached voice configuration
  Map<String, String>? _selectedEnglishVoice;
  Map<String, String>? _selectedKannadaVoice;
  bool _hasKannadaVoice = false;
  String? _activeVoiceName;
  String? _activeEngineName;

  bool get hasKannadaVoice => _hasKannadaVoice;
  String? get activeVoiceName => _activeVoiceName;
  String? get activeEngineName => _activeEngineName;

  /// Initializes the TTS engine and discovers available voices
  Future<void> init() async {
    if (_isInitialized && _flutterTts != null) return;

    try {
      _flutterTts = FlutterTts();

      // On Android, prefer Google Speech Services for high-quality natural voices
      if (!kIsWeb) {
        try {
          if (Platform.isAndroid) {
            final dynamic engines = await _flutterTts!.getEngines;
            if (engines is List && engines.contains('com.google.android.tts')) {
              await _flutterTts!.setEngine('com.google.android.tts');
              _activeEngineName = 'com.google.android.tts';
            }
          } else if (Platform.isIOS) {
            await _flutterTts!.setIosAudioCategory(
              IosTextToSpeechAudioCategory.playback,
              [
                IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
                IosTextToSpeechAudioCategoryOptions.allowBluetooth,
              ],
            );
          }
        } catch (e) {
          debugPrint("TTS engine setup note: $e");
        }
      }

      // Ensure speak calls wait for completion so sentence chunking works seamlessly
      try {
        await _flutterTts!.awaitSpeakCompletion(true);
      } catch (_) {}

      // Discover and catalog available system voices
      await _discoverVoices();

      // Set event handlers
      _flutterTts!.setStartHandler(() {
        isSpeaking.value = true;
        onPlaybackChanged?.call(true);
      });

      _flutterTts!.setCompletionHandler(() {
        // Only reset if no more chunks are pending
        if (_isCancelled) {
          isSpeaking.value = false;
          currentPlayingId.value = null;
          onPlaybackChanged?.call(false);
        }
      });

      _flutterTts!.setCancelHandler(() {
        isSpeaking.value = false;
        currentPlayingId.value = null;
        onPlaybackChanged?.call(false);
      });

      _flutterTts!.setErrorHandler((msg) {
        debugPrint("TTS Error received: $msg");
        isSpeaking.value = false;
        currentPlayingId.value = null;
        onPlaybackChanged?.call(false);
      });

      _isInitialized = true;
    } catch (e) {
      debugPrint("TTS init error: $e");
    }
  }

  /// Scans system voices to find the best natural voices for English and Kannada
  Future<void> _discoverVoices() async {
    try {
      final dynamic rawVoices = await _flutterTts!.getVoices;
      if (rawVoices is! List) return;

      Map<String, String>? bestEn;
      Map<String, String>? bestKn;

      for (var v in rawVoices) {
        if (v is Map) {
          final name = (v['name'] ?? '').toString();
          final locale = (v['locale'] ?? '').toString();
          final voiceMap = {'name': name, 'locale': locale};

          // Check for Kannada voice (kn-IN)
          if (locale.toLowerCase().contains('kn') || name.toLowerCase().contains('kn')) {
            bestKn = voiceMap;
            _hasKannadaVoice = true;
            // Prefer network or neural Kannada voice if available
            if (name.toLowerCase().contains('network') || name.toLowerCase().contains('neural')) {
              bestKn = voiceMap;
            }
          }

          // Check for English voice (en-US / en-IN / en-GB)
          if (locale.toLowerCase().startsWith('en')) {
            // Prioritize natural / neural / network voice
            if (name.toLowerCase().contains('network') ||
                name.toLowerCase().contains('natural') ||
                name.toLowerCase().contains('neural') ||
                name.toLowerCase().contains('sfg') ||
                name.toLowerCase().contains('tpd') ||
                name.toLowerCase().contains('iol')) {
              bestEn = voiceMap;
            } else if (bestEn == null) {
              bestEn = voiceMap;
            }
          }
        }
      }

      _selectedKannadaVoice = bestKn;
      _selectedEnglishVoice = bestEn;

      debugPrint("TTS Voice Discovery:");
      debugPrint("  Kannada Voice: ${_selectedKannadaVoice?['name'] ?? 'Default kn-IN locale'}");
      debugPrint("  English Voice: ${_selectedEnglishVoice?['name'] ?? 'Default en-US locale'}");
    } catch (e) {
      debugPrint("TTS Voice discovery error: $e");
    }
  }

  /// Configures language, voice, speech rate, and pitch separately for each language
  Future<void> _configureVoiceForLanguage(String language) async {
    if (_flutterTts == null) return;
    final isKn = language.toLowerCase().startsWith('kn');

    try {
      await _flutterTts!.setVolume(1.0);

      if (isKn) {
        // KANNADA VOICE CONFIGURATION
        // 1. Set locale to kn-IN
        try {
          await _flutterTts!.setLanguage("kn-IN");
        } catch (_) {
          await _flutterTts!.setLanguage("kn");
        }

        // 2. Set authentic Kannada voice if discovered
        if (_selectedKannadaVoice != null) {
          try {
            await _flutterTts!.setVoice(_selectedKannadaVoice!);
            _activeVoiceName = _selectedKannadaVoice!['name'];
          } catch (_) {}
        } else {
          _activeVoiceName = "System kn-IN Default";
        }

        // 3. Speech Rate: 1.0x standard speaking speed
        await _flutterTts!.setSpeechRate(1.0);

        // 4. Natural human pitch
        await _flutterTts!.setPitch(1.0);
      } else {
        // ENGLISH VOICE CONFIGURATION
        // 1. Set locale to en-US
        try {
          await _flutterTts!.setLanguage("en-US");
        } catch (_) {
          await _flutterTts!.setLanguage("en");
        }

        // 2. Set natural English voice if discovered
        if (_selectedEnglishVoice != null) {
          try {
            await _flutterTts!.setVoice(_selectedEnglishVoice!);
            _activeVoiceName = _selectedEnglishVoice!['name'];
          } catch (_) {}
        } else {
          _activeVoiceName = "System en-US Default";
        }

        // 3. Speech Rate: 1.0x standard speaking speed
        await _flutterTts!.setSpeechRate(1.0);

        // 4. Natural pitch
        await _flutterTts!.setPitch(1.0);
      }
    } catch (e) {
      debugPrint("Error configuring voice for $language: $e");
    }
  }

  /// Splits long text into natural sentence clauses to prevent Android buffer truncation
  List<String> _splitIntoSentenceChunks(String text) {
    // Split along natural sentence endings: periods, exclamation marks, question marks, Kannada purna virama
    final rawSentences = text.split(RegExp(r'(?<=[\.\!\?।])\s+'));
    final List<String> chunks = [];
    String currentChunk = '';

    for (var s in rawSentences) {
      s = s.trim();
      if (s.isEmpty) continue;

      if ((currentChunk.length + s.length) < 180) {
        currentChunk = currentChunk.isEmpty ? s : '$currentChunk $s';
      } else {
        if (currentChunk.isNotEmpty) chunks.add(currentChunk);
        currentChunk = s;
      }
    }
    if (currentChunk.isNotEmpty) chunks.add(currentChunk);
    return chunks.isEmpty ? [text] : chunks;
  }

  /// Speaks text in the specified language with natural voice, custom rate, and clean formatting.
  /// Automatically chunks long advisory messages and provides natural clause pauses.
  Future<void> speak(String rawText, String language, {String? utteranceId}) async {
    try {
      await init();
      await stop();

      if (_flutterTts == null) return;

      _isCancelled = false;
      final id = utteranceId ?? rawText.hashCode.toString();
      currentPlayingId.value = id;
      isSpeaking.value = true;
      onPlaybackChanged?.call(true);

      // Configure separate voice, rate, and pitch for selected language
      await _configureVoiceForLanguage(language);

      // Sanitize text to remove punctuation, symbols, bullets, and expand units
      final cleanText = SpeechTextSanitizer.sanitize(rawText, language);
      if (cleanText.isEmpty) {
        stop();
        return;
      }

      // Split into sentence chunks for natural breathing pauses and to prevent Android speech buffer truncation
      final chunks = _splitIntoSentenceChunks(cleanText);

      for (int i = 0; i < chunks.length; i++) {
        if (_isCancelled) break;
        final chunk = chunks[i];
        if (chunk.isNotEmpty) {
          await _flutterTts!.speak(chunk);
          // Brief breath pause between distinct sentences
          if (i < chunks.length - 1 && !_isCancelled) {
            await Future.delayed(const Duration(milliseconds: 140));
          }
        }
      }
    } catch (e) {
      debugPrint("Error in TTS speak: $e");
    } finally {
      if (!_isCancelled) {
        isSpeaking.value = false;
        currentPlayingId.value = null;
        onPlaybackChanged?.call(false);
      }
    }
  }

  /// Immediately terminates all active speech and resets state
  Future<void> stop() async {
    _isCancelled = true;
    if (_flutterTts != null) {
      try {
        await _flutterTts!.stop();
      } catch (_) {}
    }
    isSpeaking.value = false;
    currentPlayingId.value = null;
    onPlaybackChanged?.call(false);
  }

  /// Returns diagnostic details about the active TTS configuration
  Map<String, dynamic> getDiagnostics() {
    return {
      "isInitialized": _isInitialized,
      "activeEngine": _activeEngineName ?? "System Default",
      "activeVoice": _activeVoiceName ?? "Automatic",
      "hasKannadaVoice": _hasKannadaVoice,
      "kannadaVoice": _selectedKannadaVoice?['name'] ?? "kn-IN (Locale default)",
      "englishVoice": _selectedEnglishVoice?['name'] ?? "en-US (Locale default)",
    };
  }
}
