import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../services/api_service.dart';
import '../services/locale_manager.dart';
import '../services/tts_service.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final TextEditingController _urlController = TextEditingController();

  static const String _enTestSentence =
      "Hello! Welcome to our Crop Disease Detection System. Upload a leaf image to identify the disease and get useful agricultural advice.";

  static const String _knTestSentence =
      "ನಮಸ್ಕಾರ! ನಮ್ಮ ಬೆಳೆ ರೋಗ ಪತ್ತೆ ವ್ಯವಸ್ಥೆಗೆ ಸ್ವಾಗತ. ರೋಗವನ್ನು ಪತ್ತೆಹಚ್ಚಲು ಎಲೆಯ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.";

  @override
  void initState() {
    super.initState();
    _urlController.text = ApiService.instance.baseUrl;
    // Pre-initialize TTS service
    TtsService.instance.init();
  }

  @override
  void dispose() {
    _urlController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _saveUrl() {
    ApiService.instance.setBaseUrl(_urlController.text);
    final isKn = LocaleManager.instance.isKannada;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isKn
              ? "ಸರ್ವರ್ ಸಂಪರ್ಕ ವಿಳಾಸವನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ: ${_urlController.text}"
              : "Backend server URL updated to: ${_urlController.text}",
        ),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }

  void _showAndroidTtsGuideDialog(BuildContext context, bool isKn) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.settings_voice_rounded, color: Color(0xFF2E7D32), size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isKn ? "ಆಂಡ್ರಾಯ್ಡ್ ಕನ್ನಡ ಧ್ವನಿ ಸೆಟ್ಟಿಂಗ್ಸ್" : "Android Kannada TTS Setup",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isKn
                    ? "ನಿಮ್ಮ ಮೊಬೈಲ್‌ನಲ್ಲಿ ಕನ್ನಡ ಧ್ವನಿ ಸ್ಪಷ್ಟವಾಗಿ ಕೇಳಿಸಲು ಈ ಕೆಳಗಿನ ಕ್ರಮಗಳನ್ನು ಅನುಸರಿಸಿ:"
                    : "If Kannada pronunciation sounds robotic, English-accented, or silent on your Android device, follow these steps to install the Google Kannada voice pack:",
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 12),
              _buildStepRow("1", isKn ? "ಫೋನ್ Settings ತೆರೆಯಿರಿ → System / Accessibility ಆಯ್ಕೆಮಾಡಿ." : "Open phone Settings → System (or Accessibility)."),
              _buildStepRow("2", isKn ? "Text-to-Speech (TTS) output ಆಯ್ಕೆಯನ್ನು ಒತ್ತಿರಿ." : "Select 'Text-to-Speech output'."),
              _buildStepRow("3", isKn ? "Preferred Engine ಅನ್ನು 'Speech Services by Google' ಗೆ ಹೊಂದಿಸಿ." : "Set Preferred Engine to 'Speech Services by Google' (com.google.android.tts)."),
              _buildStepRow("4", isKn ? "ಎಂಜಿನ್ ಪಕ್ಕದ Settings ಗೇರ್ ಐಕಾನ್ ಒತ್ತಿ → 'Install voice data' ಆಯ್ಕೆಮಾಡಿ." : "Tap the Settings Gear icon next to Google Engine → Tap 'Install voice data'."),
              _buildStepRow("5", isKn ? "'Kannada (India)' ಹುಡುಕಿ ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ." : "Locate 'Kannada (India)' and tap Download (kn-IN)."),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Color(0xFF2E7D32), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isKn
                            ? "ಅಪ್ಲಿಕೇಶನ್ ಸ್ವಯಂಚಾಲಿತವಾಗಿ ನೈಸರ್ಗಿಕ ಕನ್ನಡ ಧ್ವನಿಯನ್ನು (kn-in-x-knd) ಪತ್ತೆಹಚ್ಚಿ ಬಳಸುತ್ತದೆ."
                            : "KrishiRaksha will automatically bind to the high-fidelity Google Kannada neural voice.",
                        style: const TextStyle(fontSize: 12, color: Color(0xFF1B5E20), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              isKn ? "ಮುಚ್ಚಿ" : "Got it",
              style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(String stepNumber, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: const Color(0xFF2E7D32),
            child: Text(stepNumber, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(instruction, style: const TextStyle(fontSize: 12, height: 1.35, color: Color(0xFF37474F))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isKn = LocaleManager.instance.isKannada;

    final techContent = isKn
        ? "• ಮೊಬೈಲ್ ತಂತ್ರಜ್ಞಾನ: ಫ್ಲಟ್ಟರ್ ಮತ್ತು ಡಾರ್ಟ್ (Flutter & Dart)\n"
            "• ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ಮಾದರಿ: ಮೊಬೈಲ್ ನೆಟ್ (MobileNetV2 Transfer Learning)\n"
            "• ಮೆಷಿನ್ ಲರ್ನಿಂಗ್: ಟೆನ್ಸರ್‌ಫ್ಲೋ ಮತ್ತು ಕೆರಾಸ್ (TensorFlow & Keras)\n"
            "• ಬ್ಯಾಕೆಂಡ್ ಎಪಿಐ: ಪೈಥಾನ್ ಮತ್ತು ಫ್ಲಾಸ್ಕ್ (Python & Flask REST API)\n"
            "• ಕಂಪ್ಯೂಟರ್ ವಿಷನ್: ಓಪನ್‌ಸಿವಿ ಮತ್ತು ನಂಪೈ (OpenCV & NumPy)\n"
            "• ಸ್ಥಳೀಯ ಡೇಟಾಬೇಸ್: ಎಸ್‌ಕ್ಯೂಲೈಟ್ (SQLite)\n"
            "• ಧ್ವನಿ ಎಂಜಿನ್: ಫ್ಲಟ್ಟರ್ ಟಿಟಿಎಸ್ (Flutter TTS) ಮತ್ತು ಧ್ವನಿ ಗುರುತಿಸುವಿಕೆ\n"
            "• ಬೆಂಬಲಿತ ಭಾಷೆಗಳು: ಕನ್ನಡ ಮತ್ತು ಇಂಗ್ಲಿಷ್"
        : "• Mobile: Flutter & Dart (Cross-platform)\n"
            "• Neural Network: MobileNetV2 Transfer Learning\n"
            "• ML Framework: TensorFlow & Keras\n"
            "• Backend API: Python & Flask REST API\n"
            "• Computer Vision: OpenCV & NumPy\n"
            "• Local Database: SQLite with sqflite\n"
            "• Speech Engine: Flutter TTS & Speech-to-Text\n"
            "• Languages: English & ಕನ್ನಡ (Kannada)";

    final datasetContent = isKn
        ? "• ಮೂಲ ಡೇಟಾಸೆಟ್: ಪ್ಲಾಂಟ್ ವಿಲೇಜ್ (PlantVillage raw/color)\n"
            "• ಒಟ್ಟು ಪರಿಶೀಲಿಸಿದ ಚಿತ್ರಗಳು: ೫೪,೩೦೫\n"
            "• ಬೆಳೆ ಜಾತಿಗಳು: ೧೪ ಕೃಷಿ ಬೆಳೆಗಳು\n"
            "• ರೋಗ ವರ್ಗಗಳು: ೨೬ ಎಲೆ ರೋಗಗಳು ಮತ್ತು ೧೨ ಆರೋಗ್ಯಕರ ವರ್ಗಗಳು\n"
            "• ತರಬೇತಿ ವಿಭಜನೆ: ೭೦% ತರಬೇತಿ, ೧೫% ಮೌಲ್ಯಮಾಪನ, ೧೫% ಪರೀಕ್ಷೆ"
        : "• Source: PlantVillage Dataset (raw/color)\n"
            "• Total Images Inspected: 54,305\n"
            "• Crop Categories: 14 Agricultural Species\n"
            "• Disease Classes: 26 Pathogens & 12 Healthy Controls\n"
            "• Stratified Split: 70% Train, 15% Val, 15% Test";

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Text(
          loc.translate('about_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // App Banner Header
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF81C784), width: 1.5),
                    ),
                    child: const Icon(Icons.eco_rounded, size: 54, color: Color(0xFF2E7D32)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    loc.translate('app_name'),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isKn ? "ಆವೃತ್ತಿ 1.0.0 (ಅಧಿಕೃತ ಕೃಷಿ ಆವೃತ್ತಿ)" : "Version 1.0.0 (Production Engineering Release)",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // VOICE ASSISTANT TESTING & DIAGNOSTICS CARD
            _buildTtsTestingCard(context, isKn),
            const SizedBox(height: 14),

            // Objective
            _buildInfoCard(
              icon: Icons.flag_rounded,
              title: loc.translate('about_proj_title'),
              content: loc.translate('about_proj_desc'),
              accentColor: const Color(0xFF2E7D32),
            ),

            // Machine Learning
            _buildInfoCard(
              icon: Icons.psychology_rounded,
              title: loc.translate('about_ml_title'),
              content: loc.translate('about_ml_desc'),
              accentColor: const Color(0xFF1E88E5),
            ),

            // Technologies
            _buildInfoCard(
              icon: Icons.memory_rounded,
              title: loc.translate('about_tech_title'),
              content: techContent,
              accentColor: const Color(0xFF6A1B9A),
            ),

            // Dataset
            _buildInfoCard(
              icon: Icons.dataset_rounded,
              title: loc.translate('about_dataset_title'),
              content: datasetContent,
              accentColor: const Color(0xFFFB8C00),
            ),

            // Limitations
            _buildInfoCard(
              icon: Icons.warning_amber_rounded,
              title: loc.translate('about_limits_title'),
              content: loc.translate('about_limits_desc'),
              accentColor: const Color(0xFFE53935),
            ),

            const SizedBox(height: 12),

            // Backend Server Configuration Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCFD8DC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings_ethernet_rounded, color: Color(0xFF455A64), size: 22),
                      const SizedBox(width: 10),
                      Text(
                        loc.translate('server_config_title'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF37474F)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    loc.translate('server_config_desc'),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlController,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            hintText: "http://127.0.0.1:5000",
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _saveUrl,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(loc.translate('save_btn'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Interactive Voice Assistant Testing Card
  Widget _buildTtsTestingCard(BuildContext context, bool isKn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF81C784), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.record_voice_over_rounded, color: Color(0xFF2E7D32), size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isKn ? "ಧ್ವನಿ ಸಹಾಯಕ ಪರೀಕ್ಷೆ ಮತ್ತು ರೋಗನಿರ್ಣಯ" : "Voice Assistant Testing & Diagnostics",
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
                    ),
                    Text(
                      isKn ? "ಇಂಗ್ಲಿಷ್ ಮತ್ತು ಕನ್ನಡ ಧ್ವನಿ ಗುಣಮಟ್ಟ ಪರೀಕ್ಷಿಸಿ" : "Test smooth English and authentic Kannada voice",
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.help_outline_rounded, color: Color(0xFF2E7D32), size: 22),
                tooltip: isKn ? "ಆಂಡ್ರಾಯ್ಡ್ ಕನ್ನಡ ಧ್ವನಿ ಮಾರ್ಗದರ್ಶಿ" : "Kannada Voice Setup Guide",
                onPressed: () => _showAndroidTtsGuideDialog(context, isKn),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFE8F5E9)),

          // English Voice Test Box
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F8E9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC5E1A5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.language_rounded, size: 16, color: Color(0xFF33691E)),
                    const SizedBox(width: 6),
                    Text(
                      isKn ? "ಇಂಗ್ಲಿಷ್ ಧ್ವನಿ (0.48x ವೇಗ, ನೈಸರ್ಗಿಕ ನಿರರ್ಗಳತೆ)" : "English Voice (0.48x Rate, en-US Neural)",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF33691E)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  "\"$_enTestSentence\"",
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade800, height: 1.35),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<String?>(
                  valueListenable: TtsService.instance.currentPlayingId,
                  builder: (context, activeId, _) {
                    final isThisPlaying = activeId == "test_en";
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(isThisPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 18),
                        label: Text(
                          isThisPlaying
                              ? (isKn ? "ಧ್ವನಿ ನಿಲ್ಲಿಸಿ" : "Stop Speech")
                              : (isKn ? "ಇಂಗ್ಲಿಷ್ ಪರೀಕ್ಷಾ ವಾಕ್ಯ ಆಲಿಸಿ" : "Test English Voice"),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isThisPlaying ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          if (isThisPlaying) {
                            TtsService.instance.stop();
                          } else {
                            TtsService.instance.speak(_enTestSentence, "en", utteranceId: "test_en");
                          }
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Kannada Voice Test Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.record_voice_over_outlined, size: 16, color: Color(0xFFE65100)),
                    const SizedBox(width: 6),
                    Text(
                      isKn ? "ಕನ್ನಡ ಧ್ವನಿ (0.38x ವೇಗ, kn-IN ನಿಖರ ಉಚ್ಚಾರಣೆ)" : "Kannada Voice (0.38x Rate, kn-IN Native)",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFE65100)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  "\"$_knTestSentence\"",
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade800, height: 1.35),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<String?>(
                  valueListenable: TtsService.instance.currentPlayingId,
                  builder: (context, activeId, _) {
                    final isThisPlaying = activeId == "test_kn";
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(isThisPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 18),
                        label: Text(
                          isThisPlaying
                              ? (isKn ? "ಧ್ವನಿ ನಿಲ್ಲಿಸಿ" : "Stop Speech")
                              : (isKn ? "ಕನ್ನಡ ಪರೀಕ್ಷಾ ವಾಕ್ಯ ಆಲಿಸಿ" : "Test Kannada Voice"),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isThisPlaying ? const Color(0xFFD32F2F) : const Color(0xFFE65100),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          if (isThisPlaying) {
                            TtsService.instance.stop();
                          } else {
                            TtsService.instance.speak(_knTestSentence, "kn", utteranceId: "test_kn");
                          }
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          // TTS Architecture Highlights
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isKn ? "ಟಿಟಿಎಸ್ ಎಂಜಿನ್ ವೈಶಿಷ್ಟ್ಯಗಳು:" : "TTS Engine Calibrations:",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF424242)),
                ),
                const SizedBox(height: 4),
                Text(
                  isKn
                      ? "• ಇಂಗ್ಲಿಷ್: 0.48x ನೈಸರ್ಗಿಕ ಸಂಭಾಷಣೆ ದರ, ವಿರಾಮ ಚಿಹ್ನೆ ಸ್ವಚ್ಛತೆ\n"
                          "• ಕನ್ನಡ: 0.38x ನಿಖರ ಒತ್ತಕ್ಷರ ಉಚ್ಚಾರಣಾ ದರ, kn-IN ಲೊಕೇಲ್\n"
                          "• ವಾಕ್ಯಗಳ ವಿಭಜನೆ (Sentence Chunking) ಮೂಲಕ ದೀರ್ಘ ಸಲಹೆಗಳು ಕಟ್ ಆಗುವುದಿಲ್ಲ\n"
                          "• ಚಿಹ್ನೆಗಳು, ಬುಲೆಟ್‌ಗಳು, ಸಂಕ್ಷಿಪ್ತ ರೂಪಗಳನ್ನು (g/L, WP) ನೇರವಾಗಿ ಓದದೆ ಸ್ವಚ್ಛಗೊಳಿಸುತ್ತದೆ"
                      : "• English: Smooth 0.48x conversational rate with en-US neural selection.\n"
                          "• Kannada: Authentic 0.38x pace calibrated for Dravidian conjunct enunciation.\n"
                          "• Sentence Chunking: Automatically segments long text to prevent Android buffer truncation.\n"
                          "• SpeechTextSanitizer: Cleans symbols/markdown and expands units (g/L, WP, %) to natural spoken words.",
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String content,
    required Color accentColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: accentColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF37474F)),
          ),
        ],
      ),
    );
  }
}
