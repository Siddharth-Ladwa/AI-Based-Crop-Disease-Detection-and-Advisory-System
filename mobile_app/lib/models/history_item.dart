class HistoryItem {
  final int? id;
  final String imagePath;
  final String crop;
  final String disease;
  final double confidence;
  final String dateTime;
  final String language;
  final bool isHealthy;
  final String advisoryJson;
  final double severityPercentage;
  final String plotName;

  HistoryItem({
    this.id,
    required this.imagePath,
    required this.crop,
    required this.disease,
    required this.confidence,
    required this.dateTime,
    required this.language,
    required this.isHealthy,
    required this.advisoryJson,
    this.severityPercentage = 0.0,
    this.plotName = 'Field Plot 1',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'imagePath': imagePath,
      'crop': crop,
      'disease': disease,
      'confidence': confidence,
      'dateTime': dateTime,
      'language': language,
      'isHealthy': isHealthy ? 1 : 0,
      'advisoryJson': advisoryJson,
      'severityPercentage': severityPercentage,
      'plotName': plotName,
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'],
      imagePath: map['imagePath'] ?? '',
      crop: map['crop'] ?? '',
      disease: map['disease'] ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      dateTime: map['dateTime'] ?? '',
      language: map['language'] ?? 'en',
      isHealthy: (map['isHealthy'] ?? 0) == 1,
      advisoryJson: map['advisoryJson'] ?? '',
      severityPercentage: (map['severityPercentage'] as num?)?.toDouble() ?? 0.0,
      plotName: map['plotName'] ?? 'Field Plot 1',
    );
  }
}
