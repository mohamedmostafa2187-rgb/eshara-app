import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import 'on_device_vision_provider.dart';

abstract class VisionProvider {
  Future<VisionAnalysisResult> analyzeLiveScene({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
    String? previousSummary,
  });

  Future<VisionAnalysisResult> analyzeStaticImage({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
  });

  Future<String> askAboutScene({
    required Uint8List? imageBytes,
    required String question,
    required String languageCode,
    required String sceneContext,
    required List<ConversationMessage> history,
  });

  Future<TextTranslationResult> extractAndTranslateText({
    required Uint8List imageBytes,
    required String targetLanguageCode,
    required String uiLanguageCode,
  });
}

class VisionProviderFactory {
  static VisionProvider create(AppSettings settings) {
    if (settings.backendUrl.trim().isNotEmpty) {
      return BackendVisionProvider(baseUrl: settings.backendUrl.trim());
    }
    if (settings.geminiApiKey.trim().isNotEmpty) {
      return GeminiDirectVisionProvider(apiKey: settings.geminiApiKey.trim());
    }
    return OnDeviceVisionProvider();
  }
}

class BackendVisionProvider implements VisionProvider {
  final String baseUrl;
  final http.Client _client;

  BackendVisionProvider({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Uri _endpoint(String path) {
    final clean = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$clean$path');
  }

  @override
  Future<VisionAnalysisResult> analyzeLiveScene({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
    String? previousSummary,
  }) async {
    final resp = await _client
        .post(
          _endpoint('/api/v1/vision/analyze'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image_base64': base64Encode(imageBytes),
            'language': languageCode,
            'detail_level': detailLevel.name,
            'mode': 'live',
            'previous_summary': previousSummary,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode != 200) {
      throw Exception('Backend error (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return VisionAnalysisResult(
      title: (data['title'] as String?) ?? '',
      summary: (data['summary'] as String?) ?? '',
      details: (data['details'] as String?) ?? '',
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.8,
      detectedElements: (data['detected_elements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isSignificantChange: (data['is_significant_change'] as bool?) ?? true,
      isMock: false,
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<VisionAnalysisResult> analyzeStaticImage({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
  }) async {
    final resp = await _client
        .post(
          _endpoint('/api/v1/vision/analyze'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image_base64': base64Encode(imageBytes),
            'language': languageCode,
            'detail_level': detailLevel.name,
            'mode': 'static',
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (resp.statusCode != 200) {
      throw Exception('Backend error (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return VisionAnalysisResult(
      title: (data['title'] as String?) ?? '',
      summary: (data['summary'] as String?) ?? '',
      details: (data['details'] as String?) ?? '',
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.85,
      detectedElements: (data['detected_elements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isSignificantChange: true,
      isMock: false,
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<String> askAboutScene({
    required Uint8List? imageBytes,
    required String question,
    required String languageCode,
    required String sceneContext,
    required List<ConversationMessage> history,
  }) async {
    final resp = await _client
        .post(
          _endpoint('/api/v1/vision/ask'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image_base64': imageBytes != null ? base64Encode(imageBytes) : null,
            'question': question,
            'language': languageCode,
            'scene_context': sceneContext,
            'history': history
                .map((m) => {'role': m.role, 'text': m.text})
                .toList(),
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (resp.statusCode != 200) {
      throw Exception('Backend error (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['answer'] as String?) ?? '';
  }

  @override
  Future<TextTranslationResult> extractAndTranslateText({
    required Uint8List imageBytes,
    required String targetLanguageCode,
    required String uiLanguageCode,
  }) async {
    final resp = await _client
        .post(
          _endpoint('/api/v1/vision/ocr-translate'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image_base64': base64Encode(imageBytes),
            'target_language': targetLanguageCode,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (resp.statusCode != 200) {
      throw Exception('Backend error (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return TextTranslationResult(
      extractedText: (data['extracted_text'] as String?) ?? '',
      translatedText: (data['translated_text'] as String?) ?? '',
      targetLanguage: targetLanguageCode,
      isMock: false,
    );
  }
}

class GeminiDirectVisionProvider implements VisionProvider {
  final String apiKey;
  final http.Client _client;

  GeminiDirectVisionProvider({
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Uri get _uri => Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$apiKey',
      );

  String _stripJsonFences(String raw) {
    var s = raw.trim();
    if (s.startsWith('```')) {
      s = s.replaceFirst(RegExp(r'^```[a-zA-Z]*\n?'), '');
      if (s.endsWith('```')) {
        s = s.substring(0, s.length - 3);
      }
    }
    return s.trim();
  }

  Future<String> _callGemini({
    required String prompt,
    Uint8List? imageBytes,
  }) async {
    final parts = <Map<String, dynamic>>[
      {'text': prompt},
    ];
    if (imageBytes != null) {
      parts.add({
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes),
        }
      });
    }

    final resp = await _client
        .post(
          _uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {'parts': parts}
            ],
            'generationConfig': {
              'temperature': 0.3,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (resp.statusCode != 200) {
      String detail = 'HTTP ${resp.statusCode}';
      try {
        final err = jsonDecode(resp.body) as Map<String, dynamic>;
        final msg = (err['error'] as Map<String, dynamic>?)?['message'];
        if (msg != null) detail = '$detail: $msg';
      } catch (_) {}
      throw Exception('Gemini API ($detail)');
    }

    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? [];
    if (candidates.isEmpty) {
      throw Exception('No response from Gemini');
    }
    final content = candidates.first['content'] as Map<String, dynamic>;
    final respParts = content['parts'] as List<dynamic>;
    return _stripJsonFences((respParts.first['text'] as String?) ?? '{}');
  }

  @override
  Future<VisionAnalysisResult> analyzeLiveScene({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
    String? previousSummary,
  }) async {
    final langName = languageCode == 'ar' ? 'Arabic' : 'English';
    final lengthRule = detailLevel == DetailLevel.brief
        ? '1 to 2 short natural sentences'
        : '2 to 4 clear sentences with helpful details';

    final prompt = '''
You are ESHARA, a smart real-time vision assistant.
Analyze the camera image and reply strictly in $langName as JSON:
{
  "title": "short 2-4 word title",
  "summary": "$lengthRule describing the scene or main new object. If blurry or dark, politely ask to improve lighting or move camera.",
  "details": "optional extra context (1 sentence)",
  "confidence": 0.0 to 1.0,
  "detectedElements": ["item1", "item2"],
  "isSignificantChange": true or false compared to previous summary
}
Previous summary: ${previousSummary ?? 'None (first frame)'}
Rules:
- Never identify people or infer sensitive traits.
- Never give medical diagnoses; advise consulting a specialist for medical/dangerous items.
- If confidence < 0.55, use cautious phrasing.
- If scene is basically unchanged from previous summary, set isSignificantChange=false.
''';

    final raw = await _callGemini(prompt: prompt, imageBytes: imageBytes);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return VisionAnalysisResult(
      title: (data['title'] as String?) ?? '',
      summary: (data['summary'] as String?) ?? '',
      details: (data['details'] as String?) ?? '',
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.8,
      detectedElements: (data['detectedElements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isSignificantChange: (data['isSignificantChange'] as bool?) ?? true,
      isMock: false,
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<VisionAnalysisResult> analyzeStaticImage({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
  }) async {
    return analyzeLiveScene(
      imageBytes: imageBytes,
      languageCode: languageCode,
      detailLevel: detailLevel,
      previousSummary: null,
    );
  }

  @override
  Future<String> askAboutScene({
    required Uint8List? imageBytes,
    required String question,
    required String languageCode,
    required String sceneContext,
    required List<ConversationMessage> history,
  }) async {
    final langName = languageCode == 'ar' ? 'Arabic' : 'English';
    final historyText =
        history.map((m) => '${m.role}: ${m.text}').join('\n');
    final prompt = '''
You are ESHARA, a helpful vision assistant. Answer the user's question in $langName based on the current image and context.
If the camera no longer shows the item asked about, politely note that.
Scene context: $sceneContext
Conversation history:
$historyText
User question: $question
Return JSON: {"answer": "your concise helpful answer"}
''';

    final raw = await _callGemini(prompt: prompt, imageBytes: imageBytes);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return (data['answer'] as String?) ?? '';
  }

  @override
  Future<TextTranslationResult> extractAndTranslateText({
    required Uint8List imageBytes,
    required String targetLanguageCode,
    required String uiLanguageCode,
  }) async {
    final targetName = targetLanguageCode == 'ar' ? 'Arabic' : 'English';
    final prompt = '''
Extract all visible text from the image accurately, then translate it to $targetName.
Return JSON:
{
  "extractedText": "original visible text",
  "translatedText": "translated text in $targetName"
}
''';

    final raw = await _callGemini(prompt: prompt, imageBytes: imageBytes);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return TextTranslationResult(
      extractedText: (data['extractedText'] as String?) ?? '',
      translatedText: (data['translatedText'] as String?) ?? '',
      targetLanguage: targetLanguageCode,
      isMock: false,
    );
  }
}

class DemoVisionProvider implements VisionProvider {
  int _step = 0;

  @override
  Future<VisionAnalysisResult> analyzeLiveScene({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
    String? previousSummary,
  }) async {
    await Future.delayed(const Duration(milliseconds: 550));
    _step++;
    final isAr = languageCode == 'ar';
    final samplesAr = [
      (
        'مكتب عمل (تجريبي)',
        'أمامك مكتب عمل يحتوي على حاسوب محمول وكوب قهوة في إضاءة متوسطة.',
        'وضع التجربة نشط: أضف رابط الخادم أو مفتاح Gemini في الإعدادات لتفعيل الرؤية الحقيقية.',
      ),
      (
        'مشهد داخلي (تجريبي)',
        'يبدو أن الكاميرا موجهة نحو مساحة داخلية هادئة مع عناصر مكتبية قريبة.',
        'هذا وصف تجريبي لاختبار النطق التلقائي ومنع التكرار.',
      ),
    ];
    final samplesEn = [
      (
        'Workspace Desk (Demo)',
        'You are looking at a desk with a laptop and a coffee mug under moderate lighting.',
        'Demo mode is active: configure a Backend URL or Gemini API key in Settings for live AI vision.',
      ),
      (
        'Indoor Scene (Demo)',
        'It appears to be an indoor workspace with nearby desk items.',
        'This is a demo response to test Auto Speak and anti-repetition.',
      ),
    ];

    final idx = (_step - 1) % 2;
    final pick = isAr ? samplesAr[idx] : samplesEn[idx];
    return VisionAnalysisResult(
      title: pick.$1,
      summary: pick.$2,
      details: pick.$3,
      confidence: 0.72,
      detectedElements: isAr ? ['مكتب', 'إضاءة'] : ['desk', 'lighting'],
      isSignificantChange: previousSummary == null || previousSummary != pick.$2,
      isMock: true,
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<VisionAnalysisResult> analyzeStaticImage({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
  }) async {
    return analyzeLiveScene(
      imageBytes: imageBytes,
      languageCode: languageCode,
      detailLevel: detailLevel,
    );
  }

  @override
  Future<String> askAboutScene({
    required Uint8List? imageBytes,
    required String question,
    required String languageCode,
    required String sceneContext,
    required List<ConversationMessage> history,
  }) async {
    await Future.delayed(const Duration(milliseconds: 450));
    if (languageCode == 'ar') {
      return 'إجابة تجريبية لسؤالك "$question": المشهد الحالي يعتمد على وضع التجربة. فعّل مفتاح Gemini أو الخادم من الإعدادات للحصول على إجابات ذكاء اصطناعي حقيقية.';
    }
    return 'Demo answer for "$question": Currently running in Demo Mode. Configure your Backend URL or Gemini API key in Settings for real AI answers.';
  }

  @override
  Future<TextTranslationResult> extractAndTranslateText({
    required Uint8List imageBytes,
    required String targetLanguageCode,
    required String uiLanguageCode,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    const sample = 'ESHARA Smart Vision Assistant';
    final translated = targetLanguageCode == 'ar'
        ? 'إشارة — مساعد الرؤية الذكي (وضع التجربة)'
        : 'ESHARA Smart Vision Assistant (Demo Mode)';
    return TextTranslationResult(
      extractedText: sample,
      translatedText: translated,
      targetLanguage: targetLanguageCode,
      isMock: true,
    );
  }
}
