import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../localization/app_localizations.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import '../services/locale_manager.dart';
import '../models/history_item.dart';
import '../widgets/responsive_container.dart';
import 'prediction_result_screen.dart';

class ImageUploadScreen extends StatefulWidget {
  final ImageSource? initialSource;
  final Locale? currentLocale;

  const ImageUploadScreen({
    super.key,
    this.initialSource,
    this.currentLocale,
  });

  @override
  State<ImageUploadScreen> createState() => _ImageUploadScreenState();
}

class _ImageUploadScreenState extends State<ImageUploadScreen> {
  XFile? _imageFile;
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  bool _isValidating = false;
  String _loadingMessage = '';
  String? _errorMessage;
  Map<String, dynamic>? _qualityPreview;
  List<Map<String, dynamic>> _samples = [];

  @override
  void initState() {
    super.initState();
    _loadSamples();
    if (widget.initialSource != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pickImage(widget.initialSource!);
      });
    }
  }

  Future<void> _loadSamples() async {
    final items = await ApiService.instance.fetchSamples();
    if (mounted) {
      setState(() => _samples = items);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      setState(() {
        _errorMessage = null;
        _qualityPreview = null;
      });
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _imageFile = picked;
          _imageBytes = bytes;
        });
        await _runPreFlightQualityCheck();
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Failed to access camera/gallery: $e";
      });
    }
  }

  Future<void> _selectSample(Map<String, dynamic> sample) async {
    final bytes = await ApiService.instance.fetchSampleBytes(sample['url'].toString());
    if (bytes == null) return;
    final xfile = XFile.fromData(bytes, name: sample['filename'].toString(), mimeType: 'image/jpeg');
    setState(() {
      _errorMessage = null;
      _qualityPreview = null;
      _imageFile = xfile;
      _imageBytes = bytes;
    });
    await _runPreFlightQualityCheck();
  }

  Future<void> _runPreFlightQualityCheck() async {
    if (_imageFile == null) return;
    setState(() => _isValidating = true);
    final langCode = LocaleManager.instance.languageCode;
    final valRes = await ApiService.instance.validateImage(_imageFile!, language: langCode);
    if (!mounted) return;
    setState(() {
      _isValidating = false;
      _qualityPreview = Map<String, dynamic>.from(valRes['data'] ?? {});
      if (valRes['valid'] != true) {
        _errorMessage = valRes['error']?.toString();
      } else {
        _errorMessage = null;
      }
    });
  }

  Future<void> _analyzeImage() async {
    if (_imageFile == null || _imageBytes == null) return;

    final loc = AppLocalizations.of(context);
    final langCode = LocaleManager.instance.languageCode;

    setState(() {
      _isLoading = true;
      _loadingMessage = loc.translate('validating_image');
      _errorMessage = null;
    });

    try {
      final valRes = await ApiService.instance.validateImage(_imageFile!, language: langCode);
      if (valRes['valid'] != true) {
        throw Exception(valRes['error'] ?? 'Image validation failed.');
      }

      setState(() {
        _loadingMessage = loc.translate('diagnosing');
      });

      final result = await ApiService.instance.predictDisease(_imageFile!, langCode);

      try {
        final historyItem = HistoryItem(
          imagePath: _imageFile!.path,
          crop: result.crop,
          disease: result.disease,
          confidence: result.confidencePercentage,
          dateTime: DateTime.now().toLocal().toString().split('.')[0],
          language: langCode,
          isHealthy: result.isHealthy,
          advisoryJson: result.advisory != null ? jsonEncode(result.advisory!.toJson()) : '',
          severityPercentage: result.severity?.infectedPercentage ?? 0.0,
        );
        await DatabaseHelper.instance.insertHistory(historyItem);
      } catch (dbErr) {
        debugPrint("History save note: $dbErr");
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PredictionResultScreen(
              result: result,
              imageBytes: _imageBytes!,
              currentLocale: LocaleManager.instance.currentLocale,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Text(
          loc.translate('upload_screen_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 820,
          child: _isLoading ? _buildLoadingView(loc) : _buildMainView(loc),
        ),
      ),
    );
  }

  Widget _buildLoadingView(AppLocalizations loc) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF81C784), width: 2),
              ),
              child: const SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 4.0,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2E7D32)),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              _loadingMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "MobileNetV2 + Quality/OOD Gate + Grad-CAM",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainView(AppLocalizations loc) {
    final isKn = LocaleManager.instance.isKannada;
    final bool canAnalyze = _imageBytes != null && _errorMessage == null && !_isValidating;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFCDD2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFC62828)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Color(0xFFB71C1C), fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),

          Container(
            height: 300,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _errorMessage != null
                    ? const Color(0xFFE53935)
                    : (_imageBytes != null ? const Color(0xFF2E7D32) : const Color(0xFFCFD8DC)),
                width: _imageBytes != null ? 2.0 : 1.2,
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _imageBytes != null
                  ? Image.memory(_imageBytes!, fit: BoxFit.contain, width: double.infinity)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, size: 68, color: Colors.grey.shade400),
                        const SizedBox(height: 14),
                        Text(
                          loc.translate('no_image_selected'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
            ),
          ),

          if (_isValidating) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(minHeight: 4, color: Color(0xFF2E7D32)),
          ] else if (_qualityPreview != null && _qualityPreview!['checks'] != null) ...[
            const SizedBox(height: 14),
            _buildQualityMeter(isKn),
          ],

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2E7D32)),
                  label: Text(
                    loc.translate('take_photo'),
                    style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, color: Color(0xFF1E88E5)),
                  label: Text(
                    loc.translate('upload_gallery'),
                    style: const TextStyle(color: Color(0xFF1E88E5), fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF1E88E5), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),

          if (_samples.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              isKn ? "ತ್ವರಿತ ಪರೀಕ್ಷೆ (ಮಾದರಿ ಎಲೆಗಳು):" : "Quick Demo (Sample Leaves):",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _samples
                  .map((s) => ActionChip(
                        avatar: const Icon(Icons.eco_outlined, size: 16, color: Color(0xFF2E7D32)),
                        label: Text(s['label'].toString(), style: const TextStyle(fontSize: 12)),
                        backgroundColor: const Color(0xFFE8F5E9),
                        onPressed: () => _selectSample(s),
                      ))
                  .toList(),
            ),
          ],

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: canAnalyze ? _analyzeImage : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              disabledBackgroundColor: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: canAnalyze ? 3 : 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_rounded, color: Colors.white, size: 24),
                const SizedBox(width: 10),
                Text(
                  loc.translate('analyze_leaf'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityMeter(bool isKn) {
    final checks = Map<String, dynamic>.from(_qualityPreview!['checks'] ?? {});
    final score = (_qualityPreview!['quality_score'] as num?)?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_outlined, size: 18, color: Color(0xFF2E7D32)),
              const SizedBox(width: 6),
              Text(
                isKn ? "ಚಿತ್ರದ ಗುಣಮಟ್ಟ: $score/100" : "Photo Quality Score: $score/100",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _qualityChip(isKn ? "ಸ್ಪಷ್ಟತೆ" : "Sharpness", checks['sharpness'] == true),
              _qualityChip(isKn ? "ಬೆಳಕು" : "Lighting", checks['lighting'] == true),
              _qualityChip(isKn ? "ಎಲೆ ಪತ್ತೆ" : "Leaf Detected", checks['leaf_detected'] == true),
              _qualityChip(isKn ? "ಗಾತ್ರ" : "Resolution", checks['resolution'] == true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qualityChip(String label, bool ok) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ok ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: ok ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ok ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
            ),
          ),
        ],
      ),
    );
  }
}
