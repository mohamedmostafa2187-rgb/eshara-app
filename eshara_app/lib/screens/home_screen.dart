import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../services/speech_service.dart';
import '../services/storage_service.dart';
import '../services/vision_provider.dart';
import '../widgets/eshara_logo.dart';
import 'live_vision_screen.dart';
import 'result_screen.dart';
import 'text_translation_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final SpeechService speechService;
  final StorageService storageService;
  final VoidCallback onOpenHistoryTab;

  const HomeScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.speechService,
    required this.storageService,
    required this.onOpenHistoryTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isBusy = false;

  Future<void> _openLiveVision() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveVisionScreen(
          strings: widget.strings,
          settings: widget.settings,
          speechService: widget.speechService,
        ),
      ),
    );
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    if (_isBusy) return;
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: widget.settings.dataSaverMode ? 1024 : 1600,
      imageQuality: widget.settings.dataSaverMode ? 75 : 88,
    );
    if (picked == null) return;

    setState(() => _isBusy = true);
    try {
      final Uint8List bytes = await picked.readAsBytes();
      final provider = VisionProviderFactory.create(widget.settings);
      final result = await provider.analyzeStaticImage(
        imageBytes: bytes,
        languageCode: widget.settings.languageCode,
        detailLevel: widget.settings.detailLevel,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            strings: widget.strings,
            settings: widget.settings,
            speechService: widget.speechService,
            storageService: widget.storageService,
            imageBytes: bytes,
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.strings.statusOffline}: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _openTextTranslation({required bool translateMode}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TextTranslationScreen(
          strings: widget.strings,
          settings: widget.settings,
          speechService: widget.speechService,
          autoTranslate: translateMode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final isMuted = widget.speechService.isMuted;

    return SafeArea(
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const EsharaLogo(size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.appName,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            s.tagline,
                            style: const TextStyle(
                              fontSize: 11,
                              color: EsharaColors.skyBlue,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusPill(
                      icon: isMuted ? Icons.volume_off : Icons.volume_up,
                      label: '${s.languageCode.toUpperCase()} • ${isMuted ? s.voiceMuted : s.voiceOn}',
                      color: isMuted
                          ? EsharaColors.warningAmber
                          : EsharaColors.skyBlue,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (widget.settings.hasLiveAiConfigured
                            ? EsharaColors.successGreen
                            : EsharaColors.warningAmber)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (widget.settings.hasLiveAiConfigured
                              ? EsharaColors.successGreen
                              : EsharaColors.warningAmber)
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.settings.hasLiveAiConfigured
                            ? Icons.cloud_done_outlined
                            : Icons.science_outlined,
                        size: 18,
                        color: widget.settings.hasLiveAiConfigured
                            ? EsharaColors.successGreen
                            : EsharaColors.warningAmber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.settings.hasLiveAiConfigured
                              ? s.liveAiBadge
                              : s.demoModeBadge,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.welcomeTitle,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.welcomeBody,
                          style: const TextStyle(
                            fontSize: 14,
                            color: EsharaColors.mutedSlate,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _openLiveVision,
                            icon: const Icon(Icons.visibility_rounded, size: 24),
                            label: Text(s.startLiveVision),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _pickAndAnalyze(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: Text(
                                  s.analyzeGalleryImage,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _pickAndAnalyze(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: Text(s.capturePhoto),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.text_snippet_outlined,
                        label: s.readText,
                        onTap: () => _openTextTranslation(translateMode: false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.translate_rounded,
                        label: s.translateText,
                        onTap: () => _openTextTranslation(translateMode: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.history_rounded,
                        label: s.discoveriesShortcut,
                        onTap: widget.onOpenHistoryTab,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_isBusy)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShortcutCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: EsharaColors.skyBlue, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
