import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/vision_models.dart';

class StorageService {
  static const String _settingsKey = 'eshara_settings_v1';
  static const String _historyKey = 'eshara_history_v1';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<List<SavedDiscovery>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedDiscovery.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return [];
    }
  }

  Future<String?> saveDiscoveryImage(String id, Uint8List bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/eshara_discoveries');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final file = File('${folder.path}/$id.jpg');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> addDiscovery(SavedDiscovery item) async {
    final items = await loadHistory();
    items.insert(0, item);
    await _writeHistory(items);
  }

  Future<void> deleteDiscovery(String id) async {
    final items = await loadHistory();
    final target = items.where((e) => e.id == id).toList();
    for (final t in target) {
      if (t.imagePath != null) {
        final f = File(t.imagePath!);
        if (await f.exists()) {
          await f.delete();
        }
      }
    }
    items.removeWhere((e) => e.id == id);
    await _writeHistory(items);
  }

  Future<void> clearHistory() async {
    final items = await loadHistory();
    for (final t in items) {
      if (t.imagePath != null) {
        final f = File(t.imagePath!);
        if (await f.exists()) {
          await f.delete();
        }
      }
    }
    await _writeHistory([]);
  }

  Future<void> clearAllLocalData() async {
    await clearHistory();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_settingsKey);
    await prefs.remove(_historyKey);
  }

  Future<void> _writeHistory(List<SavedDiscovery> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
