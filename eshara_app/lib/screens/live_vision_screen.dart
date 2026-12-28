import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';
import '../services/live_vision_engine.dart';
import '../services/speech_service.dart';
import '../services/vision_provider.dart';
import '../widgets/ask_eshara_sheet.dart';

class LiveVisionScreen extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final SpeechService speechService;

  const LiveVisionScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.speechService,
  });

  @override
  State<LiveVisionScreen> createState() => _LiveVisionScreenState();
}

class _LiveVisionScreenState extends State<LiveVisionScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  final LiveVisionEngine _engine = LiveVisionEngine();
  Timer? _analysisTimer;
  bool _isAnalyzingFrame = false;
  bool _isPaused = false;
  bool _isDisposed = false;

  LiveVisionStatus _status = LiveVisionStatus.starting;
  String _lastCaption = '';
  String? _lastError;
  bool _lastIsMock = false;
  Uint8List? _lastFrameBytes;
  final List<ConversationMessage> _sessionMessages = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.speechService.addListener(_onSpeechChanged);
    _initCameraAndStart();
  }

  void _onSpeechChanged() {
    if (!mounted || _isPaused) return;
    if (widget.speechService.isSpeaking) {
      setState(() => _status = LiveVisionStatus.speaking);
    } else if (_status == LiveVisionStatus.speaking) {
      setState(() => _status = LiveVisionStatus.watching);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopAnalysisLoop();
      _cameraController?.dispose();
      _cameraController = null;
      widget.speechService.stopSpeaking();
    } else if (state == AppLifecycleState.resumed && !_isDisposed) {
      _initCameraAndStart();
    }
  }

  Future<void> _initCameraAndStart() async {
    setState(() => _status = LiveVisionStatus.starting);
    final camStatus = await Permission.camera.request();
    if (!camStatus.isGranted) {
      if (mounted) setState(() => _status = LiveVisionStatus.permissionDenied);
      return;
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _status = LiveVisionStatus.offline);
        return;
      }

      // Default to rear camera
      final rearIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _selectedCameraIndex = rearIndex >= 0 ? rearIndex : 0;

      await _startCameraController(_cameras[_selectedCameraIndex]);
      if (!mounted) return;

      setState(() => _status = LiveVisionStatus.watching);
      _startAnalysisLoop();
      // Trigger initial automatic scene analysis right away
      unawaited(_captureAndAnalyze(force: true));
    } catch (_) {
      if (mounted) setState(() => _status = LiveVisionStatus.offline);
    }
  }

  Future<void> _startCameraController(CameraDescription desc) async {
    await _cameraController?.dispose();
    final resolution = widget.settings.batterySaverMode ||
            widget.settings.dataSaverMode
        ? ResolutionPreset.low
        : ResolutionPreset.medium;

    final controller = CameraController(
      desc,
      resolution,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await controller.initialize();
    _cameraController = controller;
  }

  void _startAnalysisLoop() {
    _analysisTimer?.cancel();
    _analysisTimer = Timer.periodic(widget.settings.liveVisionInterval, (_) {
      if (!_isPaused && !_isAnalyzingFrame) {
        _captureAndAnalyze(force: false);
      }
    });
  }

  void _stopAnalysisLoop() {
    _analysisTimer?.cancel();
    _analysisTimer = null;
  }

  Future<void> _captureAndAnalyze({required bool force}) async {
    final controller = _cameraController;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isPaused ||
        _isAnalyzingFrame) {
      return;
    }

    if (!force &&
        !_engine.canMakeCloudRequest(widget.settings.liveVisionInterval)) {
      return;
    }

    _isAnalyzingFrame = true;
    try {
      final xFile = await controller.takePicture();
      final bytes = await xFile.readAsBytes();
      _lastFrameBytes = bytes;

      if (!force && !_engine.hasVisualFrameChanged(bytes)) {
        _isAnalyzingFrame = false;
        return;
      }

      if (mounted) setState(() => _status = LiveVisionStatus.analyzing);
      _engine.recordCloudRequest();

      final provider = VisionProviderFactory.create(widget.settings);
      final result = await provider.analyzeLiveScene(
        imageBytes: bytes,
        languageCode: widget.settings.languageCode,
        detailLevel: widget.settings.detailLevel,
        previousSummary: _lastCaption.isEmpty ? null : _lastCaption,
      );

      if (!mounted || _isPaused) return;

      final spoken = result.spokenSummary(widget.settings.languageCode);
      final isRepetitive = !force &&
          (!result.isSignificantChange || _engine.isDescriptionRepetitive(spoken));

      setState(() {
        _lastError = null;
        _lastIsMock = result.isMock;
        if (!isRepetitive && spoken.isNotEmpty) {
          _lastCaption = spoken;
          _status = LiveVisionStatus.recognized;
        } else {
          _status = LiveVisionStatus.watching;
        }
      });

      if (!isRepetitive &&
          spoken.isNotEmpty &&
          widget.settings.autoSpeak &&
          !widget.speechService.isMuted) {
        _engine.recordSpoken(spoken);
        await widget.speechService.enqueueSpeak(spoken);
      }
    } catch (e) {
      if (mounted && !_isPaused) {
        setState(() {
          _lastError = e.toString().replaceFirst('Exception: ', '');
          _status = LiveVisionStatus.offline;
        });
      }
    } finally {
      _isAnalyzingFrame = false;
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _startCameraController(_cameras[_selectedCameraIndex]);
    if (mounted) setState(() {});
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _status = LiveVisionStatus.paused;
        widget.speechService.stopSpeaking();
      } else {
        _status = LiveVisionStatus.watching;
        _captureAndAnalyze(force: true);
      }
    });
  }

  Future<void> _openAskSheet() async {
    final wasPaused = _isPaused;
    if (!wasPaused) {
      setState(() {
        _isPaused = true;
        _status = LiveVisionStatus.paused;
      });
    }
    await widget.speechService.stopSpeaking();

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AskEsharaSheet(
        strings: widget.strings,
        settings: widget.settings,
        speechService: widget.speechService,
        currentImageBytes: _lastFrameBytes,
        sceneContext: _lastCaption,
        initialMessages: _sessionMessages,
        onMessagesChanged: (updated) {
          _sessionMessages
            ..clear()
            ..addAll(updated);
        },
      ),
    );

    if (!wasPaused && mounted) {
      setState(() {
        _isPaused = false;
        _status = LiveVisionStatus.watching;
      });
    }
  }

  Future<void> _endSession() async {
    _stopAnalysisLoop();
    await widget.speechService.stopSpeaking();
    await _cameraController?.dispose();
    _cameraController = null;
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    widget.speechService.removeListener(_onSpeechChanged);
    _stopAnalysisLoop();
    _cameraController?.dispose();
    widget.speechService.stopSpeaking();
    _engine.resetSession();
    super.dispose();
  }

  String _statusLabel(AppStrings s) {
    switch (_status) {
      case LiveVisionStatus.starting:
        return s.statusStarting;
      case LiveVisionStatus.watching:
        return s.statusWaitingChange;
      case LiveVisionStatus.analyzing:
        return s.statusAnalyzing;
      case LiveVisionStatus.recognized:
        return s.statusRecognized;
      case LiveVisionStatus.speaking:
        return s.statusSpeaking;
      case LiveVisionStatus.paused:
        return s.statusPaused;
      case LiveVisionStatus.offline:
        return s.statusOffline;
      case LiveVisionStatus.permissionDenied:
        return s.cameraPermissionRequired;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final controller = _cameraController;
    final isMuted = widget.speechService.isMuted;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_status == LiveVisionStatus.permissionDenied)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_off,
                        size: 56, color: EsharaColors.warningAmber),
                    const SizedBox(height: 16),
                    Text(
                      s.cameraPermissionRequired,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _initCameraAndStart,
                      child: Text(s.grantPermission),
                    ),
                  ],
                ),
              ),
            )
          else if (controller != null && controller.value.isInitialized)
            CameraPreview(controller)
          else
            const Center(child: CircularProgressIndicator()),

          // Top minimal HUD
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 14,
            right: 14,
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: EsharaColors.deepNavy.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: EsharaColors.borderGlow),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isPaused
                              ? EsharaColors.warningAmber
                              : EsharaColors.successGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _statusLabel(s),
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  onPressed: _isPaused
                      ? null
                      : () => _captureAndAnalyze(force: true),
                  style: IconButton.styleFrom(
                    backgroundColor:
                        EsharaColors.deepNavy.withValues(alpha: 0.78),
                  ),
                  icon: const Icon(Icons.center_focus_strong,
                      color: EsharaColors.skyBlue),
                  tooltip: s.analyzeNow,
                ),
                if (_cameras.length > 1) ...[
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    onPressed: _switchCamera,
                    style: IconButton.styleFrom(
                      backgroundColor:
                          EsharaColors.deepNavy.withValues(alpha: 0.78),
                    ),
                    icon: const Icon(Icons.cameraswitch_outlined,
                        color: EsharaColors.coolWhite),
                    tooltip: s.switchCamera,
                  ),
                ],
              ],
            ),
          ),

          // Bottom caption & controls
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 14,
            left: 14,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: EsharaColors.deepNavy.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: EsharaColors.borderGlow),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_lastError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            _lastError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: EsharaColors.dangerRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else if (_lastIsMock)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            s.demoModeBadge,
                            style: const TextStyle(
                              fontSize: 11,
                              color: EsharaColors.warningAmber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Text(
                        _lastCaption.isEmpty ? s.initialSceneHint : _lastCaption,
                        style: const TextStyle(fontSize: 15, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _HudButton(
                      icon: isMuted ? Icons.volume_off : Icons.volume_up,
                      label: isMuted ? s.unmute : s.mute,
                      onTap: () {
                        setState(() {
                          widget.speechService.setMuted(!isMuted);
                        });
                      },
                    ),
                    _HudButton(
                      icon: _isPaused ? Icons.play_arrow : Icons.pause,
                      label: _isPaused ? s.resume : s.pause,
                      onTap: _togglePause,
                    ),
                    _HudButton(
                      icon: Icons.mic_rounded,
                      label: s.askEshara,
                      highlight: true,
                      onTap: _openAskSheet,
                    ),
                    _HudButton(
                      icon: Icons.close_rounded,
                      label: s.endSession,
                      danger: true,
                      onTap: _endSession,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlight;
  final bool danger;

  const _HudButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlight = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? EsharaColors.dangerRed.withValues(alpha: 0.85)
        : highlight
            ? EsharaColors.skyBlue
            : EsharaColors.deepNavy.withValues(alpha: 0.85);
    final fg = highlight ? EsharaColors.deepNavy : EsharaColors.coolWhite;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: EsharaColors.borderGlow),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                  fontSize: 11, color: fg, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
