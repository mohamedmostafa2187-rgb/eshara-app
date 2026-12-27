import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import '../services/speech_service.dart';
import '../services/vision_provider.dart';

class AskEsharaSheet extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final SpeechService speechService;
  final Uint8List? currentImageBytes;
  final String sceneContext;
  final List<ConversationMessage> initialMessages;
  final void Function(List<ConversationMessage> updated)? onMessagesChanged;

  const AskEsharaSheet({
    super.key,
    required this.strings,
    required this.settings,
    required this.speechService,
    required this.currentImageBytes,
    required this.sceneContext,
    this.initialMessages = const [],
    this.onMessagesChanged,
  });

  @override
  State<AskEsharaSheet> createState() => _AskEsharaSheetState();
}

class _AskEsharaSheetState extends State<AskEsharaSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ConversationMessage> _messages = [];
  bool _isThinking = false;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _messages.addAll(widget.initialMessages);
    widget.speechService.stopSpeaking();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    widget.speechService.stopListening();
    super.dispose();
  }

  Future<void> _sendQuestion(String text) async {
    final q = text.trim();
    if (q.isEmpty || _isThinking) return;

    _controller.clear();
    final userMsg = ConversationMessage(
      id: const Uuid().v4(),
      role: 'user',
      text: q,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final provider = VisionProviderFactory.create(widget.settings);
      final answer = await provider.askAboutScene(
        imageBytes: widget.currentImageBytes,
        question: q,
        languageCode: widget.settings.languageCode,
        sceneContext: widget.sceneContext,
        history: _messages,
      );

      final assistantMsg = ConversationMessage(
        id: const Uuid().v4(),
        role: 'assistant',
        text: answer,
        createdAt: DateTime.now(),
      );

      if (!mounted) return;
      setState(() {
        _messages.add(assistantMsg);
        _isThinking = false;
      });
      widget.onMessagesChanged?.call(List.unmodifiable(_messages));
      _scrollToBottom();
      await widget.speechService.enqueueSpeak(answer, interrupt: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(ConversationMessage(
          id: const Uuid().v4(),
          role: 'assistant',
          text: '${widget.strings.statusOffline} ($e)',
          createdAt: DateTime.now(),
        ));
        _isThinking = false;
      });
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await widget.speechService.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);
    final started = await widget.speechService.startListening(
      onResult: (recognized, isFinal) {
        if (!mounted) return;
        setState(() {
          _controller.text = recognized;
        });
        if (isFinal) {
          setState(() => _isListening = false);
          if (recognized.trim().isNotEmpty) {
            _sendQuestion(recognized);
          }
        }
      },
    );
    if (!started && mounted) {
      setState(() => _isListening = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, _) {
        return Container(
          decoration: const BoxDecoration(
            color: EsharaColors.surfaceNavy,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: EsharaColors.borderGlow, width: 1.2),
            ),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            left: 16,
            right: 16,
            top: 12,
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: EsharaColors.mutedSlate.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: EsharaColors.skyBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.chatTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.volume_off, color: EsharaColors.mutedSlate),
                    tooltip: s.stopAudio,
                    onPressed: () => widget.speechService.stopSpeaking(),
                  ),
                ],
              ),
              if (_isListening || _isThinking)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isListening ? s.listeningNow : s.thinkingNow,
                        style: const TextStyle(
                          color: EsharaColors.skyBlue,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _messages.isEmpty
                    ? Center(
                        child: Text(
                          s.tapMicToSpeak,
                          style: const TextStyle(color: EsharaColors.mutedSlate),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isUser = msg.role == 'user';
                          return Align(
                            alignment: isUser
                                ? AlignmentDirectional.centerEnd
                                : AlignmentDirectional.centerStart,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.78,
                              ),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? EsharaColors.skyBlue.withValues(alpha: 0.22)
                                    : EsharaColors.cardNavy,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isUser
                                      ? EsharaColors.skyBlue.withValues(alpha: 0.5)
                                      : EsharaColors.borderGlow,
                                ),
                              ),
                              child: Text(
                                msg.text,
                                style: const TextStyle(fontSize: 15, height: 1.4),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton.filled(
                    onPressed: _toggleMic,
                    style: IconButton.styleFrom(
                      backgroundColor: _isListening
                          ? EsharaColors.dangerRed
                          : EsharaColors.cardNavy,
                    ),
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: EsharaColors.coolWhite,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendQuestion,
                      decoration: InputDecoration(
                        hintText: s.typeQuestionHint,
                        filled: true,
                        fillColor: EsharaColors.cardNavy,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: EsharaColors.borderGlow),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _sendQuestion(_controller.text),
                    style: IconButton.styleFrom(
                      backgroundColor: EsharaColors.skyBlue,
                      foregroundColor: EsharaColors.deepNavy,
                    ),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
