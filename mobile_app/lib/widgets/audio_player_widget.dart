import 'package:flutter/material.dart';
import '../services/tts_service.dart';

/// Interactive audio button with synchronized playback state tracking.
/// Works cleanly when multiple audio widgets exist on the same screen.
class AudioPlayerWidget extends StatefulWidget {
  final String speechText;
  final String language;
  final String label;
  final String? id;

  const AudioPlayerWidget({
    super.key,
    required this.speechText,
    required this.language,
    required this.label,
    this.id,
  });

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  late final String _widgetId;

  @override
  void initState() {
    super.initState();
    _widgetId = widget.id ?? "${widget.language}_${widget.speechText.hashCode}";
  }

  @override
  void dispose() {
    // Only stop if this specific widget was the one speaking
    if (TtsService.instance.currentPlayingId.value == _widgetId) {
      TtsService.instance.stop();
    }
    super.dispose();
  }

  void _togglePlay(bool isThisPlaying) async {
    if (isThisPlaying) {
      await TtsService.instance.stop();
    } else {
      await TtsService.instance.speak(
        widget.speechText,
        widget.language,
        utteranceId: _widgetId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isKn = widget.language.toLowerCase().startsWith('kn');
    final stopLabel = isKn ? "ಧ್ವನಿ ನಿಲ್ಲಿಸಿ" : "Stop Voice";

    return ValueListenableBuilder<String?>(
      valueListenable: TtsService.instance.currentPlayingId,
      builder: (context, activeId, _) {
        final isThisPlaying = activeId == _widgetId;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: isThisPlaying ? const Color(0xFFFFEBEE) : const Color(0xFFF1F8E9),
            borderRadius: BorderRadius.circular(30.0),
            border: Border.all(
              color: isThisPlaying ? const Color(0xFFE57373) : const Color(0xFF81C784),
              width: 1.2,
            ),
            boxShadow: isThisPlaying
                ? [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30.0),
              onTap: () => _togglePlay(isThisPlaying),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isThisPlaying
                          ? Icons.stop_circle_rounded
                          : Icons.volume_up_rounded,
                      color: isThisPlaying
                          ? const Color(0xFFC62828)
                          : const Color(0xFF2E7D32),
                      size: 22.0,
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      isThisPlaying ? stopLabel : widget.label,
                      style: TextStyle(
                        color: isThisPlaying
                            ? const Color(0xFFB71C1C)
                            : const Color(0xFF1B5E20),
                        fontWeight: FontWeight.bold,
                        fontSize: 13.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
