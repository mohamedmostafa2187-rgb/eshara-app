enum LiveVisionStatus {
  starting,
  watching,
  analyzing,
  recognized,
  speaking,
  paused,
  offline,
  permissionDenied,
}

class VisionAnalysisResult {
  final String title;
  final String summary;
  final String details;
  final double confidence; // 0.0 .. 1.0
  final List<String> detectedElements;
  final bool isSignificantChange;
  final bool isMock;
  final DateTime timestamp;

  const VisionAnalysisResult({
    required this.title,
    required this.summary,
    this.details = '',
    this.confidence = 0.8,
    this.detectedElements = const [],
    this.isSignificantChange = true,
    this.isMock = false,
    required this.timestamp,
  });

  String spokenSummary(String languageCode) {
    if (confidence < 0.55) {
      if (languageCode == 'ar' && !summary.startsWith('يبدو')) {
        return 'يبدو أنه $summary';
      }
      if (languageCode == 'en' && !summary.toLowerCase().startsWith('it appears')) {
        return 'It appears to be $summary';
      }
    }
    return summary;
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'summary': summary,
        'details': details,
        'confidence': confidence,
        'detectedElements': detectedElements,
        'isSignificantChange': isSignificantChange,
        'isMock': isMock,
        'timestamp': timestamp.toIso8601String(),
      };

  factory VisionAnalysisResult.fromJson(Map<String, dynamic> json) {
    return VisionAnalysisResult(
      title: (json['title'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? '',
      details: (json['details'] as String?) ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.8,
      detectedElements: (json['detectedElements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isSignificantChange: (json['isSignificantChange'] as bool?) ?? true,
      isMock: (json['isMock'] as bool?) ?? false,
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class TextTranslationResult {
  final String extractedText;
  final String translatedText;
  final String targetLanguage;
  final bool isMock;

  const TextTranslationResult({
    required this.extractedText,
    required this.translatedText,
    required this.targetLanguage,
    this.isMock = false,
  });
}

class ConversationMessage {
  final String id;
  final String role; // 'user' or 'assistant'
  final String text;
  final DateTime createdAt;

  const ConversationMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ConversationMessage.fromJson(Map<String, dynamic> json) {
    return ConversationMessage(
      id: (json['id'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      text: (json['text'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class SavedDiscovery {
  final String id;
  final String? imagePath;
  final String title;
  final String summary;
  final String details;
  final double confidence;
  final String category;
  final List<ConversationMessage> messages;
  final DateTime createdAt;

  const SavedDiscovery({
    required this.id,
    this.imagePath,
    required this.title,
    required this.summary,
    this.details = '',
    this.confidence = 0.85,
    this.category = 'general',
    this.messages = const [],
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'title': title,
        'summary': summary,
        'details': details,
        'confidence': confidence,
        'category': category,
        'messages': messages.map((m) => m.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedDiscovery.fromJson(Map<String, dynamic> json) {
    return SavedDiscovery(
      id: (json['id'] as String?) ?? '',
      imagePath: json['imagePath'] as String?,
      title: (json['title'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? '',
      details: (json['details'] as String?) ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.85,
      category: (json['category'] as String?) ?? 'general',
      messages: (json['messages'] as List<dynamic>?)
              ?.map((e) =>
                  ConversationMessage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
