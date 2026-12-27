import 'dart:math';
import 'dart:typed_data';

/// Lightweight local frame-change detector & anti-repetition guard for Live Vision.
/// Prevents sending every frame to cloud AI and avoids repeating identical speech.
class LiveVisionEngine {
  Uint8List? _lastSampledSignature;
  final List<String> _spokenHistory = [];
  DateTime? _lastCloudCallAt;
  final List<DateTime> _recentCalls = [];

  static const int maxCallsPerMinute = 15;

  /// Samples bytes evenly across the image buffer to create a compact signature
  /// without decoding the entire JPEG/YUV frame on every tick.
  Uint8List _computeSignature(Uint8List bytes, {int sampleCount = 64}) {
    if (bytes.isEmpty) return Uint8List(0);
    final sig = Uint8List(sampleCount);
    final step = max(1, bytes.length ~/ sampleCount);
    for (int i = 0; i < sampleCount; i++) {
      final idx = min(bytes.length - 1, i * step);
      sig[i] = bytes[idx];
    }
    return sig;
  }

  /// Returns true if the current frame differs enough from the previous analyzed frame.
  bool hasVisualFrameChanged(Uint8List frameBytes, {double threshold = 10.5}) {
    final current = _computeSignature(frameBytes);
    final prev = _lastSampledSignature;
    if (prev == null || prev.length != current.length) {
      _lastSampledSignature = current;
      return true;
    }

    int diffSum = 0;
    for (int i = 0; i < current.length; i++) {
      diffSum += (current[i] - prev[i]).abs();
    }
    final avgDiff = diffSum / current.length;
    if (avgDiff >= threshold) {
      _lastSampledSignature = current;
      return true;
    }
    return false;
  }

  /// Enforces rate limits and minimum interval between cloud requests.
  bool canMakeCloudRequest(Duration minInterval) {
    final now = DateTime.now();
    if (_lastCloudCallAt != null &&
        now.difference(_lastCloudCallAt!) < minInterval) {
      return false;
    }
    _recentCalls.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (_recentCalls.length >= maxCallsPerMinute) {
      return false;
    }
    return true;
  }

  void recordCloudRequest() {
    final now = DateTime.now();
    _lastCloudCallAt = now;
    _recentCalls.add(now);
  }

  /// Checks whether a candidate description is too similar to recent spoken descriptions.
  bool isDescriptionRepetitive(String candidate) {
    final normalized = _normalize(candidate);
    if (normalized.isEmpty) return true;

    for (final prev in _spokenHistory.reversed.take(4)) {
      if (prev == normalized) return true;
      final sim = _jaccardSimilarity(normalized, prev);
      if (sim >= 0.72) return true;
    }
    return false;
  }

  void recordSpoken(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return;
    _spokenHistory.add(normalized);
    if (_spokenHistory.length > 10) {
      _spokenHistory.removeAt(0);
    }
  }

  void resetSession() {
    _lastSampledSignature = null;
    _spokenHistory.clear();
    _lastCloudCallAt = null;
    _recentCalls.clear();
  }

  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  double _jaccardSimilarity(String a, String b) {
    final setA = a.split(' ').where((w) => w.length > 1).toSet();
    final setB = b.split(' ').where((w) => w.length > 1).toSet();
    if (setA.isEmpty || setB.isEmpty) return 0.0;
    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    return union == 0 ? 0.0 : intersection / union;
  }
}
