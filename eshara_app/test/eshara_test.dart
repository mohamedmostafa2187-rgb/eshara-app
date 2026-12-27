import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eshara_app/core/l10n/app_strings.dart';
import 'package:eshara_app/models/app_settings.dart';
import 'package:eshara_app/models/vision_models.dart';
import 'package:eshara_app/screens/home_screen.dart';
import 'package:eshara_app/services/live_vision_engine.dart';
import 'package:eshara_app/services/speech_service.dart';
import 'package:eshara_app/services/storage_service.dart';

void main() {
  group('LiveVisionEngine', () {
    test('detects significant frame change and skips identical frames', () {
      final engine = LiveVisionEngine();
      final frame1 = Uint8List.fromList(List.filled(256, 20));
      final frame1Same = Uint8List.fromList(List.filled(256, 21));
      final frame2Different = Uint8List.fromList(List.filled(256, 200));

      expect(engine.hasVisualFrameChanged(frame1), isTrue);
      expect(engine.hasVisualFrameChanged(frame1Same), isFalse);
      expect(engine.hasVisualFrameChanged(frame2Different), isTrue);
    });

    test('prevents repetitive descriptions', () {
      final engine = LiveVisionEngine();
      const desc = 'أمامك مكتب عمل يحتوي على حاسوب محمول وكوب قهوة';
      expect(engine.isDescriptionRepetitive(desc), isFalse);
      engine.recordSpoken(desc);
      expect(engine.isDescriptionRepetitive(desc), isTrue);
      expect(
        engine.isDescriptionRepetitive(
            'أمامك مكتب عمل يحتوي على حاسوب محمول وكوب قهوة!'),
        isTrue,
      );
      expect(
        engine.isDescriptionRepetitive('باب خشبي مفتوح يؤدي إلى الممر'),
        isFalse,
      );
    });
  });

  group('VisionAnalysisResult', () {
    test('adds cautious prefix when confidence is low', () {
      final resAr = VisionAnalysisResult(
        title: 'جهاز',
        summary: 'جهاز تحكم عن بعد',
        confidence: 0.4,
        timestamp: DateTime(2026),
      );
      expect(resAr.spokenSummary('ar'), startsWith('يبدو أنه'));

      final resEn = VisionAnalysisResult(
        title: 'Device',
        summary: 'a remote control',
        confidence: 0.4,
        timestamp: DateTime(2026),
      );
      expect(resEn.spokenSummary('en'), startsWith('It appears to be'));
    });
  });

  group('AppSettings', () {
    test('round-trips JSON serialization', () {
      const original = AppSettings(
        languageCode: 'en',
        speechRate: 0.65,
        detailLevel: DetailLevel.detailed,
        dataSaverMode: true,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.languageCode, 'en');
      expect(restored.speechRate, 0.65);
      expect(restored.detailLevel, DetailLevel.detailed);
      expect(restored.dataSaverMode, isTrue);
    });
  });

  group('HomeScreen widget', () {
    testWidgets('renders Home screen with Live Vision CTA', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              strings: const AppStrings('ar'),
              settings: const AppSettings(),
              speechService: SpeechService(),
              storageService: StorageService(),
              onOpenHistoryTab: () {},
            ),
          ),
        ),
      );

      expect(find.text('ESHARA'), findsOneWidget);
      expect(find.text('ابدأ الرؤية المباشرة'), findsOneWidget);
    });
  });
}
