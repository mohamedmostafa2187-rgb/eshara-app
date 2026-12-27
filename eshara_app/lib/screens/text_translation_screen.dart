import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import '../services/speech_service.dart';
import '../services/vision_provider.dart';

class TextTranslationScreen extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final SpeechService speechService;
  final bool autoTranslate;

  const TextTranslationScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.speechService,
    this.autoTranslate = true,
  });

  @override
  State<TextTranslationScreen> createState() => _TextTranslationScreenState();
}

class _TextTranslationScreenState extends State<TextTranslationScreen> {
  final ImagePicker _picker = ImagePicker();
  late String _targetLang;
  Uint8List? _imageBytes;
  TextTranslationResult? _result;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _targetLang = widget.settings.languageCode;
  }

  Future<void> _pickAndProcess(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, maxWidth: 1600);
    if (picked == null) return;

    setState(() => _isBusy = true);
    try {
      final bytes = await picked.readAsBytes();
      final provider = VisionProviderFactory.create(widget.settings);
      final res = await provider.extractAndTranslateText(
        imageBytes: bytes,
        targetLanguageCode: _targetLang,
        uiLanguageCode: widget.settings.languageCode,
      );
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _result = res;
        _isBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.strings.statusOffline}: $e')),
      );
    }
  }

  @override
  void dispose() {
    widget.speechService.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.textTranslationTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: EsharaColors.warningAmber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: EsharaColors.warningAmber.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                s.lightingNotice,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('${s.targetLanguage}: ',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('العربية'),
                  selected: _targetLang == 'ar',
                  onSelected: (_) => setState(() => _targetLang = 'ar'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('English'),
                  selected: _targetLang == 'en',
                  onSelected: (_) => setState(() => _targetLang = 'en'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        _isBusy ? null : () => _pickAndProcess(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(s.capturePhoto),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _isBusy ? null : () => _pickAndProcess(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(s.pickImageForOcr),
                  ),
                ),
              ],
            ),
            if (_isBusy) ...[
              const SizedBox(height: 28),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_imageBytes != null) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(_imageBytes!, height: 170, fit: BoxFit.cover),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.extractedText,
                          style: const TextStyle(
                              color: EsharaColors.skyBlue,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      SelectableText(_result!.extractedText),
                      const Divider(height: 24),
                      Text(s.translatedText,
                          style: const TextStyle(
                              color: EsharaColors.cyanGlow,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      SelectableText(
                        _result!.translatedText,
                        style: const TextStyle(fontSize: 16, height: 1.45),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () {
                          widget.speechService.enqueueSpeak(
                            _result!.translatedText.isNotEmpty
                                ? _result!.translatedText
                                : _result!.extractedText,
                            interrupt: true,
                          );
                        },
                        icon: const Icon(Icons.volume_up_rounded),
                        label: Text(s.listen),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
