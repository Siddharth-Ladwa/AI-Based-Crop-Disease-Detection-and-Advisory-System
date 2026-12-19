import 'advisory_model.dart';

class QualityReport {
  final bool valid;
  final String reasonCode;
  final int qualityScore;
  final List<String> warnings;
  final Map<String, dynamic> metrics;
  final Map<String, dynamic> checks;

  QualityReport({
    required this.valid,
    required this.reasonCode,
    required this.qualityScore,
    required this.warnings,
    required this.metrics,
    required this.checks,
  });

  factory QualityReport.fromJson(Map<String, dynamic> json) {
    return QualityReport(
      valid: json['valid'] ?? true,
      reasonCode: json['reason_code'] ?? 'OK',
      qualityScore: (json['quality_score'] as num?)?.toInt() ?? 0,
      warnings: (json['warnings'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      metrics: Map<String, dynamic>.from(json['metrics'] ?? {}),
      checks: Map<String, dynamic>.from(json['checks'] ?? {}),
    );
  }
}

class SeverityInfo {
  final double infectedPercentage;
  final String severityLevel;
  final String severityLabel;

  SeverityInfo({
    required this.infectedPercentage,
    required this.severityLevel,
    required this.severityLabel,
  });

  factory SeverityInfo.fromJson(Map<String, dynamic> json) {
    return SeverityInfo(
      infectedPercentage: (json['infected_percentage'] as num?)?.toDouble() ?? 0.0,
      severityLevel: json['severity_level'] ?? 'unknown',
      severityLabel: json['severity_label'] ?? '',
    );
  }
}

class PredictionResult {
  final String status;
  final bool isLowConfidence;
  final String confidenceTier;
  final double confidence;
  final double confidencePercentage;
  final String rawClass;
  final String crop;
  final String disease;
  final bool isHealthy;
  final String language;
  final AdvisoryModel? advisory;
  final String? warning;
  final List<AlternativePrediction> topPredictions;
  final QualityReport? quality;
  final SeverityInfo? severity;
  final String? gradcamImage;
  final String? localImagePath;

  PredictionResult({
    required this.status,
    required this.isLowConfidence,
    this.confidenceTier = 'moderate',
    required this.confidence,
    required this.confidencePercentage,
    required this.rawClass,
    required this.crop,
    required this.disease,
    required this.isHealthy,
    required this.language,
    this.advisory,
    this.warning,
    required this.topPredictions,
    this.quality,
    this.severity,
    this.gradcamImage,
    this.localImagePath,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json, {String? imagePath}) {
    List<AlternativePrediction> alts = [];
    if (json['top_predictions'] != null) {
      for (var item in json['top_predictions']) {
        alts.add(AlternativePrediction.fromJson(item));
      }
    }

    return PredictionResult(
      status: json['status'] ?? 'unknown',
      isLowConfidence: json['is_low_confidence'] ?? false,
      confidenceTier: json['confidence_tier'] ?? ((json['is_low_confidence'] ?? false) ? 'low' : 'high'),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      confidencePercentage: (json['confidence_percentage'] as num?)?.toDouble() ?? 0.0,
      rawClass: json['raw_class'] ?? '',
      crop: json['crop'] ?? '',
      disease: json['disease'] ?? '',
      isHealthy: json['is_healthy'] ?? false,
      language: json['language'] ?? 'en',
      advisory: json['advisory'] != null ? AdvisoryModel.fromJson(json['advisory']) : null,
      warning: json['warning'],
      topPredictions: alts,
      quality: json['quality'] != null ? QualityReport.fromJson(json['quality']) : null,
      severity: json['severity'] != null ? SeverityInfo.fromJson(json['severity']) : null,
      gradcamImage: json['gradcam_image'],
      localImagePath: imagePath,
    );
  }
}

class AlternativePrediction {
  final String className;
  final String crop;
  final String disease;
  final double confidencePercentage;

  AlternativePrediction({
    required this.className,
    required this.crop,
    required this.disease,
    required this.confidencePercentage,
  });

  factory AlternativePrediction.fromJson(Map<String, dynamic> json) {
    return AlternativePrediction(
      className: json['class_name'] ?? '',
      crop: json['crop'] ?? '',
      disease: json['disease'] ?? '',
      confidencePercentage: (json['confidence_percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
