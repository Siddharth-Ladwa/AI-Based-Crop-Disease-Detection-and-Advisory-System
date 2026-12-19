import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../models/prediction_result.dart';
import 'web_storage.dart';

class ApiService {
  static final ApiService instance = ApiService._internal();
  static const String _urlKey = 'krishiraksha_api_url';

  late String _baseUrl;

  ApiService._internal() {
    final saved = storageRead(_urlKey);
    _baseUrl = (saved != null && saved.trim().isNotEmpty) ? saved.trim() : _detectBaseUrl();
  }

  static String _detectBaseUrl() {
    if (kIsWeb) {
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : '127.0.0.1';
      return 'http://$host:5000';
    }
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    } catch (_) {}
    return 'http://127.0.0.1:5000';
  }

  String get baseUrl => _baseUrl;
  void setBaseUrl(String url) {
    _baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    storageWrite(_urlKey, _baseUrl);
  }

  Future<bool> checkHealth() async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/health')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        return data['status'] == 'healthy' && data['model_loaded'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> validateImage(XFile imageFile, {String language = 'en'}) async {
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$_baseUrl/validate-image'));
      req.fields['language'] = language;
      final bytes = await imageFile.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: imageFile.name.isNotEmpty ? imageFile.name : 'upload.jpg',
      ));

      final streamedResponse = await req.send().timeout(const Duration(seconds: 12));
      final res = await http.Response.fromStream(streamedResponse);
      final data = json.decode(utf8.decode(res.bodyBytes));

      if (res.statusCode == 200 && data['valid'] == true) {
        return {'valid': true, 'data': data};
      }
      return {
        'valid': false,
        'error': data['error'] ?? 'Image validation failed.',
        'reason_code': data['reason_code'] ?? 'INVALID',
        'data': data,
      };
    } catch (e) {
      return {'valid': false, 'error': _friendlyNetworkError(e)};
    }
  }

  Future<PredictionResult> predictDisease(XFile imageFile, String language) async {
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$_baseUrl/predict'));
      req.fields['language'] = language;
      final bytes = await imageFile.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: imageFile.name.isNotEmpty ? imageFile.name : 'upload.jpg',
      ));

      final streamedResponse = await req.send().timeout(const Duration(seconds: 35));
      final res = await http.Response.fromStream(streamedResponse);
      final decoded = json.decode(utf8.decode(res.bodyBytes));

      if (res.statusCode == 200) {
        return PredictionResult.fromJson(decoded, imagePath: imageFile.path);
      }
      throw Exception(decoded['message'] ?? decoded['error'] ?? 'Prediction failed on server.');
    } catch (e) {
      if (e is Exception && !e.toString().toLowerCase().contains('failed to fetch') && !e.toString().toLowerCase().contains('connection refused')) {
        rethrow;
      }
      throw Exception(_friendlyNetworkError(e));
    }
  }

  Future<List<Map<String, dynamic>>> fetchSamples() async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/samples')).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes));
        return List<Map<String, dynamic>>.from(data['samples'] ?? []);
      }
    } catch (_) {}
    return [];
  }

  Future<Uint8List?> fetchSampleBytes(String relativeUrl) async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl$relativeUrl')).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> fetchWeatherRisk({
    String district = 'bengaluru',
    bool isHealthy = false,
    String language = 'en',
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/weather-risk?district=$district&is_healthy=$isHealthy&lang=$language');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> calculateDosage({
    required bool isHealthy,
    required String severityLevel,
    required double areaValue,
    required String areaUnit,
    required double tankLiters,
    required String language,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/dosage-calculate'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'is_healthy': isHealthy,
              'severity_level': severityLevel,
              'area_value': areaValue,
              'area_unit': areaUnit,
              'tank_liters': tankLiters,
              'language': language,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> fetchClasses(String language) async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/classes?lang=$language')).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes));
        return List<Map<String, dynamic>>.from(data['classes'] ?? []);
      }
    } catch (_) {}
    return [];
  }

  String _friendlyNetworkError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('failed to fetch') || s.contains('connection refused') || s.contains('socket')) {
      return 'ಬ್ಯಾಕೆಂಡ್ ಸರ್ವರ್ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದೆ! ದಯವಿಟ್ಟು "python app.py" ಚಾಲನೆ ಮಾಡಿ. / Backend server is offline! Please run "python app.py".';
    }
    return 'Network error: $e';
  }
}
