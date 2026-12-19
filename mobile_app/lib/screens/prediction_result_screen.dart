import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../models/prediction_result.dart';
import '../services/locale_manager.dart';
import '../widgets/status_badge.dart';
import '../widgets/audio_player_widget.dart';
import '../widgets/responsive_container.dart';
import 'farmer_advisory_screen.dart';
import 'agritech_tools_screen.dart';

class PredictionResultScreen extends StatefulWidget {
  final PredictionResult result;
  final Uint8List imageBytes;
  final Locale? currentLocale;

  const PredictionResultScreen({
    super.key,
    required this.result,
    required this.imageBytes,
    this.currentLocale,
  });

  @override
  State<PredictionResultScreen> createState() => _PredictionResultScreenState();
}

class _PredictionResultScreenState extends State<PredictionResultScreen> {
  bool _showGradCam = false;

  Uint8List? _decodeGradCamBytes() {
    final uri = widget.result.gradcamImage;
    if (uri == null || !uri.contains(',')) return null;
    try {
      return base64Decode(uri.split(',').last);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final activeLocale = widget.currentLocale ?? LocaleManager.instance.currentLocale;
    final isKn = activeLocale.languageCode.toLowerCase().startsWith('kn');
    final loc = AppLocalizations(activeLocale);
    final gradCamBytes = _decodeGradCamBytes();

    final cropName = result.crop.isNotEmpty
        ? result.crop
        : (result.advisory?.crop.isNotEmpty == true ? result.advisory!.crop : result.rawClass);
    final diseaseName = result.disease.isNotEmpty
        ? result.disease
        : (result.advisory?.disease.isNotEmpty == true ? result.advisory!.disease : 'Unknown');

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Text(
          loc.translate('result_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 920,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Image + Grad-CAM Toggle & Summary Header
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0C000000), blurRadius: 10, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                          child: Image.memory(
                            (_showGradCam && gradCamBytes != null) ? gradCamBytes : widget.imageBytes,
                            height: 240,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (gradCamBytes != null)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: ActionChip(
                              avatar: Icon(
                                _showGradCam ? Icons.image_outlined : Icons.thermostat_auto_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              label: Text(
                                _showGradCam
                                    ? (isKn ? "ಮೂಲ ಚಿತ್ರ" : "Original Photo")
                                    : (isKn ? "AI ಹೀಟ್‌ಮ್ಯಾಪ್ (Grad-CAM)" : "AI Heatmap (Grad-CAM)"),
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              backgroundColor: _showGradCam ? const Color(0xFF1565C0) : const Color(0xCC1B5E20),
                              onPressed: () => setState(() => _showGradCam = !_showGradCam),
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(
                            isHealthy: result.isHealthy,
                            text: result.isHealthy
                                ? loc.translate('status_healthy')
                                : loc.translate('status_diseased'),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: result.isLowConfidence
                                  ? const Color(0xFFFFF3E0)
                                  : const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: result.isLowConfidence
                                    ? const Color(0xFFFFB74D)
                                    : const Color(0xFFA5D6A7),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.analytics_outlined,
                                  size: 16,
                                  color: result.isLowConfidence
                                      ? const Color(0xFFE65100)
                                      : const Color(0xFF2E7D32),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "${result.confidencePercentage}% (${result.confidenceTier.toUpperCase()})",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: result.isLowConfidence
                                        ? const Color(0xFFBF360C)
                                        : const Color(0xFF1B5E20),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (result.severity != null) ...[
                _buildSeverityCard(result.severity!, isKn),
                const SizedBox(height: 16),
              ],

              if (result.isLowConfidence) ...[
                _buildLowConfidenceCard(loc, result),
                const SizedBox(height: 16),
              ],

              _buildDiagnosisCard(context, loc, isKn, cropName, diseaseName, result),

              const SizedBox(height: 16),

              // Quick Agritech Action Buttons (Dosage & Weather)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AgritechToolsScreen(
                              initialTab: 1,
                              initialHealthy: result.isHealthy,
                              initialSeverityLevel: result.severity?.severityLevel ?? 'moderate',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calculate_outlined, color: Color(0xFF00695C)),
                      label: Text(
                        isKn ? "ಔಷಧಿ ಪ್ರಮಾಣ ಲೆಕ್ಕ" : "Spray Dosage & Cost",
                        style: const TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Color(0xFF00695C)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AgritechToolsScreen(
                              initialTab: 0,
                              initialHealthy: result.isHealthy,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.cloud_outlined, color: Color(0xFF1565C0)),
                      label: Text(
                        isKn ? "ಹವಾಮಾನ ಅಪಾಯ" : "Weather Spray Risk",
                        style: const TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Color(0xFF1565C0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (result.topPredictions.length > 1)
                _buildAlternativePredictionsCard(loc, result),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeverityCard(SeverityInfo sev, bool isKn) {
    final level = sev.severityLevel;
    final Color barColor = level == 'severe'
        ? const Color(0xFFC62828)
        : (level == 'moderate'
            ? const Color(0xFFEF6C00)
            : (level == 'mild' ? const Color(0xFFFBC02D) : const Color(0xFF2E7D32)));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: barColor.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isKn ? "ಸೋಂಕಿತ ಎಲೆಯ ಪ್ರಮಾಣ" : "Infected Leaf Area (Severity)",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                "${sev.infectedPercentage}%",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (sev.infectedPercentage / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFFEEEEEE),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(sev.severityLabel, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  Widget _buildLowConfidenceCard(AppLocalizations loc, PredictionResult result) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE082), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFF57F17), size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  loc.translate('low_conf_title'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFFE65100)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            result.warning ?? loc.translate('low_conf_msg'),
            style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF4E342E)),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard(
    BuildContext context,
    AppLocalizations loc,
    bool isKn,
    String cropName,
    String diseaseName,
    PredictionResult result,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC8E6C9), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x0C000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${loc.translate('crop_label')}: $cropName",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF388E3C)),
          ),
          const SizedBox(height: 4),
          Text(
            diseaseName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFE0E0E0)),
          if (result.advisory != null) ...[
            Text(
              loc.translate('overview_heading'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF263238)),
            ),
            const SizedBox(height: 6),
            Text(
              result.advisory!.overview,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.45),
            ),
            const SizedBox(height: 18),
            AudioPlayerWidget(
              speechText: result.advisory!.toSpeechText(result.language),
              language: result.language,
              label: loc.translate('listen_advisory'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => FarmerAdvisoryScreen(
                      advisory: result.advisory!,
                      language: result.language,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
              label: Text(
                loc.translate('advisory_title'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAlternativePredictionsCard(AppLocalizations loc, PredictionResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.translate('alt_predictions_title'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF37474F)),
          ),
          const SizedBox(height: 12),
          ...result.topPredictions.map((alt) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "${alt.crop} - ${alt.disease}",
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        "${alt.confidencePercentage}%",
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: alt.confidencePercentage / 100,
                      backgroundColor: const Color(0xFFEEEEEE),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        alt.confidencePercentage > 70 ? const Color(0xFF2E7D32) : const Color(0xFFFFA000),
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
