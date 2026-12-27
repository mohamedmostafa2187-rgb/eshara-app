import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import '../services/speech_service.dart';
import '../services/storage_service.dart';
import '../widgets/ask_eshara_sheet.dart';

class ResultScreen extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final SpeechService speechService;
  final StorageService storageService;
  final Uint8List imageBytes;
  final VisionAnalysisResult result;

  const ResultScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.speechService,
    required this.storageService,
    required this.imageBytes,
    required this.result,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saved = false;
  bool _expanded = false;
  final List<ConversationMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    if (widget.settings.autoSpeak && !widget.speechService.isMuted) {
      widget.speechService.enqueueSpeak(
        widget.result.spokenSummary(widget.settings.languageCode),
      );
    }
  }

  @override
  void dispose() {
    widget.speechService.stopSpeaking();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saved) return;
    final id = const Uuid().v4();
    final path = await widget.storageService.saveDiscoveryImage(
      id,
      widget.imageBytes,
    );
    await widget.storageService.addDiscovery(
      SavedDiscovery(
        id: id,
        imagePath: path,
        title: widget.result.title,
        summary: widget.result.spokenSummary(widget.settings.languageCode),
        details: widget.result.details,
        confidence: widget.result.confidence,
        messages: List.unmodifiable(_messages),
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.strings.savedToHistory)),
    );
  }

  void _openFollowUp() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AskEsharaSheet(
        strings: widget.strings,
        settings: widget.settings,
        speechService: widget.speechService,
        currentImageBytes: widget.imageBytes,
        sceneContext: widget.result.summary,
        initialMessages: _messages,
        onMessagesChanged: (updated) {
          _messages
            ..clear()
            ..addAll(updated);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final r = widget.result;
    final pct = (r.confidence * 100).round();

    return Scaffold(
      appBar: AppBar(title: Text(s.analysisResult)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(
                widget.imageBytes,
                height: 230,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            if (r.isMock)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  s.demoModeBadge,
                  style: const TextStyle(
                    color: EsharaColors.warningAmber,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            r.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: EsharaColors.skyBlue.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${s.confidenceLabel}: $pct%',
                            style: const TextStyle(
                              fontSize: 12,
                              color: EsharaColors.skyBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      r.spokenSummary(widget.settings.languageCode),
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                    if (r.details.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => setState(() => _expanded = !_expanded),
                        child: Row(
                          children: [
                            Text(
                              s.detailsLabel,
                              style: const TextStyle(
                                color: EsharaColors.skyBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Icon(
                              _expanded
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: EsharaColors.skyBlue,
                            ),
                          ],
                        ),
                      ),
                      if (_expanded) ...[
                        const SizedBox(height: 6),
                        Text(
                          r.details,
                          style: const TextStyle(
                            color: EsharaColors.mutedSlate,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      widget.speechService.enqueueSpeak(
                        r.spokenSummary(widget.settings.languageCode),
                        interrupt: true,
                      );
                    },
                    icon: const Icon(Icons.volume_up_rounded),
                    label: Text(s.listen),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openFollowUp,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(s.askFollowUp),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saved ? null : _save,
              icon: Icon(_saved ? Icons.check_circle : Icons.bookmark_add_outlined),
              label: Text(_saved ? s.savedToHistory : s.saveToHistory),
            ),
            const SizedBox(height: 16),
            Text(
              s.uncertaintyNotice,
              style: const TextStyle(
                fontSize: 12,
                color: EsharaColors.mutedSlate,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
