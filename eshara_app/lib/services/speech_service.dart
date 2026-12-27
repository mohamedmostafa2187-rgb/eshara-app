import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Sequential TTS queue + STT helper so audio never overlaps and can be interrupted immediately.
class SpeechService extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  final Queue<String> _queue = Queue<String>();
  bool _isSpeaking = false;
  bool _isMuted = false;
  bool _isListening = false;
  bool _ttsInitialized = false;
  bool _sttInitialized = false;
  String _languageCode = 'ar';
  double _rate = 0.52;
  double _volume = 1.0;

  bool get isSpeaking => _isSpeaking;
  bool get isMuted => _isMuted;
  bool get isListening => _isListening;

  Future<void> init({
    required String languageCode,
    required double rate,
    required double volume,
  }) async {
    _languageCode = languageCode;
    _rate = rate;
    _volume = volume;

    if (!_ttsInitialized) {
      try {
        await _tts.awaitSpeakCompletion(true);
        _tts.setCompletionHandler(() {
          _isSpeaking = false;
          notifyListeners();
          _processNext();
        });
        _tts.setCancelHandler(() {
          _isSpeaking = false;
          notifyListeners();
        });
        _tts.setErrorHandler((_) {
          _isSpeaking = false;
          notifyListeners();
        });
      } catch (_) {
        // Ignore on platforms/tests without TTS plugin implementation
      }
      _ttsInitialized = true;
    }

    await _applyTtsSettings();
  }

  Future<void> updateSettings({
    required String languageCode,
    required double rate,
    required double volume,
  }) async {
    _languageCode = languageCode;
    _rate = rate;
    _volume = volume;
    await _applyTtsSettings();
  }

  Future<void> _applyTtsSettings() async {
    try {
      await _tts.setLanguage(_languageCode == 'ar' ? 'ar-SA' : 'en-US');
      await _tts.setSpeechRate(_rate);
      await _tts.setVolume(_volume);
      await _tts.setPitch(1.0);
    } catch (_) {
      // Ignore on unsupported platforms/emulators
    }
  }

  void setMuted(bool muted) {
    _isMuted = muted;
    if (muted) {
      stopSpeaking();
    }
    notifyListeners();
  }

  Future<void> enqueueSpeak(String text, {bool interrupt = false}) async {
    final clean = text.trim();
    if (clean.isEmpty || _isMuted) return;

    if (interrupt) {
      _queue.clear();
      await _tts.stop();
      _isSpeaking = false;
    }

    if (_queue.isNotEmpty && _queue.last == clean) return;
    _queue.add(clean);
    if (!_isSpeaking) {
      await _processNext();
    }
  }

  Future<void> _processNext() async {
    if (_isSpeaking || _queue.isEmpty || _isMuted) return;
    final next = _queue.removeFirst();
    _isSpeaking = true;
    notifyListeners();
    try {
      await _tts.speak(next);
    } catch (_) {
      _isSpeaking = false;
      notifyListeners();
    }
  }

  Future<void> stopSpeaking() async {
    _queue.clear();
    _isSpeaking = false;
    try {
      await _tts.stop();
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> startListening({
    required void Function(String text, bool isFinal) onResult,
  }) async {
    await stopSpeaking();

    if (!_sttInitialized) {
      _sttInitialized = await _stt.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            notifyListeners();
          }
        },
        onError: (_) {
          _isListening = false;
          notifyListeners();
        },
      );
    }

    if (!_sttInitialized) return false;

    _isListening = true;
    notifyListeners();
    await _stt.listen(
      localeId: _languageCode == 'ar' ? 'ar_SA' : 'en_US',
      onResult: (res) {
        onResult(res.recognizedWords, res.finalResult);
        if (res.finalResult) {
          _isListening = false;
          notifyListeners();
        }
      },
    );
    return true;
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _stt.stop();
      _isListening = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _stt.stop();
    super.dispose();
  }
}
