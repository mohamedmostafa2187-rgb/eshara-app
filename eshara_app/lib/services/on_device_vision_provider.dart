import 'dart:io';
import 'dart:typed_data';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import 'vision_provider.dart';

/// Real on-device Vision & OCR provider using Google ML Kit.
/// Works 100% offline with zero API keys, detecting actual objects and text
/// in front of the camera.
class OnDeviceVisionProvider implements VisionProvider {
  static const Map<String, String> _arLabels = {
    'laptop': 'حاسوب محمول',
    'computer': 'حاسوب',
    'desktop computer': 'حاسوب مكتبي',
    'keyboard': 'لوحة مفاتيح',
    'mouse': 'فأرة حاسوب',
    'monitor': 'شاشة',
    'screen': 'شاشة',
    'television': 'تلفاز',
    'mobile phone': 'هاتف محمول',
    'phone': 'هاتف',
    'smartphone': 'هاتف ذكي',
    'tablet': 'جهاز لوحي',
    'cup': 'كوب',
    'mug': 'كوب',
    'coffee': 'قهوة',
    'tea': 'شاي',
    'bottle': 'زجاجة',
    'water': 'ماء',
    'glass': 'كأس زجاجي',
    'plate': 'طبق',
    'bowl': 'وعاء',
    'food': 'طعام',
    'fruit': 'فاكهة',
    'apple': 'تفاحة',
    'banana': 'موزة',
    'bread': 'خبز',
    'desk': 'مكتب',
    'table': 'طاولة',
    'chair': 'كرسي',
    'couch': 'أريكة',
    'sofa': 'أريكة',
    'bed': 'سرير',
    'pillow': 'وسادة',
    'room': 'غرفة',
    'door': 'باب',
    'window': 'نافذة',
    'wall': 'جدار',
    'floor': 'أرضية',
    'ceiling': 'سقف',
    'light': 'إضاءة',
    'lamp': 'مصباح',
    'book': 'كتاب',
    'paper': 'ورقة',
    'notebook': 'دفتر',
    'pen': 'قلم',
    'pencil': 'قلم رصاص',
    'bag': 'حقيبة',
    'backpack': 'حقيبة ظهر',
    'watch': 'ساعة يد',
    'clock': 'ساعة',
    'glasses': 'نظارة',
    'sunglasses': 'نظارة شمسية',
    'shoe': 'حذاء',
    'clothing': 'ملابس',
    'shirt': 'قميص',
    'hand': 'يد',
    'finger': 'إصبع',
    'person': 'شخص',
    'face': 'وجه',
    'cat': 'قطة',
    'dog': 'كلب',
    'plant': 'نبات',
    'flower': 'زهرة',
    'tree': 'شجرة',
    'sky': 'سماء',
    'car': 'سيارة',
    'vehicle': 'مركبة',
    'bicycle': 'دراجة',
    'building': 'مبنى',
    'street': 'شارع',
    'road': 'طريق',
    'key': 'مفتاح',
    'remote control': 'جهاز تحكم',
    'headphones': 'سماعات',
    'camera': 'كاميرا',
    'box': 'صندوق',
    'medicine': 'دواء',
    'product': 'منتج',
    'text': 'نص',
  };

  String _translateLabel(String label) {
    final lower = label.toLowerCase().trim();
    return _arLabels[lower] ?? label;
  }

  Future<File> _writeTempImage(Uint8List bytes) async {
    final file = File(
      '${Directory.systemTemp.path}/eshara_ml_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  @override
  Future<VisionAnalysisResult> analyzeLiveScene({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
    String? previousSummary,
  }) async {
    final tempFile = await _writeTempImage(imageBytes);
    final inputImage = InputImage.fromFilePath(tempFile.path);

    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.55),
    );
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final labels = await labeler.processImage(inputImage);
      final recognizedText = await textRecognizer.processImage(inputImage);

      final isAr = languageCode == 'ar';
      final topLabels = labels.take(detailLevel == DetailLevel.brief ? 3 : 5).toList();
      final rawText = recognizedText.text.trim().replaceAll('\n', ' ');

      if (topLabels.isEmpty && rawText.isEmpty) {
        return VisionAnalysisResult(
          title: isAr ? 'مشهد غير واضح' : 'Unclear Scene',
          summary: isAr
              ? 'الرؤية غير واضحة حاليًا، حاول تحسين الإضاءة أو تقريب الكاميرا.'
              : 'The scene is unclear. Try improving lighting or moving closer.',
          confidence: 0.35,
          isSignificantChange: false,
          isMock: false,
          timestamp: DateTime.now(),
        );
      }

      final names = topLabels
          .map((l) => isAr ? _translateLabel(l.label) : l.label)
          .toSet()
          .toList();
      final avgConf = topLabels.isEmpty
          ? 0.7
          : topLabels.map((l) => l.confidence).reduce((a, b) => a + b) /
              topLabels.length;

      final String summary;
      if (names.isNotEmpty && rawText.isNotEmpty) {
        final snippet = rawText.length > 45 ? '${rawText.substring(0, 45)}...' : rawText;
        summary = isAr
            ? 'أرى أمامك: ${names.join("، ")}، ويظهر نص: "$snippet".'
            : 'I see ${names.join(", ")}, with visible text: "$snippet".';
      } else if (names.isNotEmpty) {
        summary = isAr
            ? 'أرى أمامك: ${names.join("، ")}.'
            : 'I see ${names.join(", ")}.';
      } else {
        final snippet = rawText.length > 60 ? '${rawText.substring(0, 60)}...' : rawText;
        summary = isAr
            ? 'يظهر نص مكتوب: "$snippet".'
            : 'Visible text detected: "$snippet".';
      }

      final details = topLabels
          .map((l) =>
              '${isAr ? _translateLabel(l.label) : l.label} (${(l.confidence * 100).round()}%)')
          .join(' • ');

      return VisionAnalysisResult(
        title: names.isNotEmpty
            ? names.first
            : (isAr ? 'نص مكتوب' : 'Visible Text'),
        summary: summary,
        details: details,
        confidence: avgConf,
        detectedElements: names,
        isSignificantChange: previousSummary == null || previousSummary != summary,
        isMock: false,
        timestamp: DateTime.now(),
      );
    } finally {
      await labeler.close();
      await textRecognizer.close();
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }

  @override
  Future<VisionAnalysisResult> analyzeStaticImage({
    required Uint8List imageBytes,
    required String languageCode,
    required DetailLevel detailLevel,
  }) {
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
    final isAr = languageCode == 'ar';
    if (sceneContext.isNotEmpty) {
      return isAr
          ? 'بناءً على الرؤية المحلية على الجهاز: $sceneContext. للإجابات التفاعلية العميقة على الأسئلة، أضف مفتاح Gemini API في الإعدادات.'
          : 'Based on on-device vision: $sceneContext. Add a Gemini API key in Settings for deep conversational Q&A.';
    }
    return isAr
        ? 'أضف مفتاح Gemini API في الإعدادات لتفعيل المحادثة الذكية حول المشهد.'
        : 'Add a Gemini API key in Settings to enable conversational AI Q&A.';
  }

  @override
  Future<TextTranslationResult> extractAndTranslateText({
    required Uint8List imageBytes,
    required String targetLanguageCode,
    required String uiLanguageCode,
  }) async {
    final tempFile = await _writeTempImage(imageBytes);
    final inputImage = InputImage.fromFilePath(tempFile.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final text = recognized.text.trim();
      final isAr = uiLanguageCode == 'ar';
      return TextTranslationResult(
        extractedText: text.isEmpty
            ? (isAr ? 'لم يتم اكتشاف نص واضح في الصورة.' : 'No clear text detected.')
            : text,
        translatedText: text.isEmpty
            ? ''
            : (isAr
                ? '$text\n\n(للترجمة التلقائية الفورية، أضف مفتاح Gemini API في الإعدادات)'
                : '$text\n\n(Add a Gemini API key in Settings for automatic translation)'),
        targetLanguage: targetLanguageCode,
        isMock: false,
      );
    } finally {
      await recognizer.close();
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
