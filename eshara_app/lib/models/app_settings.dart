enum DetailLevel { brief, detailed }

class AppSettings {
  final String languageCode; // 'ar' or 'en'
  final double speechRate; // 0.3 .. 1.0
  final double speechVolume; // 0.2 .. 1.0
  final DetailLevel detailLevel;
  final bool autoSpeak;
  final bool dataSaverMode;
  final bool batterySaverMode;
  final double textScale; // 0.9 .. 1.3
  final String backendUrl;
  final String geminiApiKey;

  const AppSettings({
    this.languageCode = 'ar',
    this.speechRate = 0.52,
    this.speechVolume = 1.0,
    this.detailLevel = DetailLevel.brief,
    this.autoSpeak = true,
    this.dataSaverMode = false,
    this.batterySaverMode = false,
    this.textScale = 1.0,
    this.backendUrl = '',
    this.geminiApiKey = '',
  });

  bool get hasLiveAiConfigured =>
      backendUrl.trim().isNotEmpty || geminiApiKey.trim().isNotEmpty;

  Duration get liveVisionInterval {
    if (batterySaverMode) return const Duration(seconds: 7);
    if (dataSaverMode) return const Duration(seconds: 5);
    return const Duration(milliseconds: 3500);
  }

  AppSettings copyWith({
    String? languageCode,
    double? speechRate,
    double? speechVolume,
    DetailLevel? detailLevel,
    bool? autoSpeak,
    bool? dataSaverMode,
    bool? batterySaverMode,
    double? textScale,
    String? backendUrl,
    String? geminiApiKey,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      speechRate: speechRate ?? this.speechRate,
      speechVolume: speechVolume ?? this.speechVolume,
      detailLevel: detailLevel ?? this.detailLevel,
      autoSpeak: autoSpeak ?? this.autoSpeak,
      dataSaverMode: dataSaverMode ?? this.dataSaverMode,
      batterySaverMode: batterySaverMode ?? this.batterySaverMode,
      textScale: textScale ?? this.textScale,
      backendUrl: backendUrl ?? this.backendUrl,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'languageCode': languageCode,
        'speechRate': speechRate,
        'speechVolume': speechVolume,
        'detailLevel': detailLevel.name,
        'autoSpeak': autoSpeak,
        'dataSaverMode': dataSaverMode,
        'batterySaverMode': batterySaverMode,
        'textScale': textScale,
        'backendUrl': backendUrl,
        'geminiApiKey': geminiApiKey,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      languageCode: (json['languageCode'] as String?) ?? 'ar',
      speechRate: (json['speechRate'] as num?)?.toDouble() ?? 0.52,
      speechVolume: (json['speechVolume'] as num?)?.toDouble() ?? 1.0,
      detailLevel: (json['detailLevel'] as String?) == 'detailed'
          ? DetailLevel.detailed
          : DetailLevel.brief,
      autoSpeak: (json['autoSpeak'] as bool?) ?? true,
      dataSaverMode: (json['dataSaverMode'] as bool?) ?? false,
      batterySaverMode: (json['batterySaverMode'] as bool?) ?? false,
      textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
      backendUrl: (json['backendUrl'] as String?) ?? '',
      geminiApiKey: (json['geminiApiKey'] as String?) ?? '',
    );
  }
}
