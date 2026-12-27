import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppStrings strings;
  final AppSettings settings;
  final StorageService storageService;
  final ValueChanged<AppSettings> onSettingsChanged;

  const SettingsScreen({
    super.key,
    required this.strings,
    required this.settings,
    required this.storageService,
    required this.onSettingsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _backendCtrl;
  late TextEditingController _geminiCtrl;
  bool _camGranted = false;
  bool _micGranted = false;

  @override
  void initState() {
    super.initState();
    _backendCtrl = TextEditingController(text: widget.settings.backendUrl);
    _geminiCtrl = TextEditingController(text: widget.settings.geminiApiKey);
    _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    final cam = await Permission.camera.isGranted;
    final mic = await Permission.microphone.isGranted;
    if (!mounted) return;
    setState(() {
      _camGranted = cam;
      _micGranted = mic;
    });
  }

  @override
  void dispose() {
    _backendCtrl.dispose();
    _geminiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final st = widget.settings;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Text(
            s.settingsTitle,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _SectionTitle(s.languageSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.appLanguage,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('العربية')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {st.languageCode},
                    onSelectionChanged: (val) {
                      widget.onSettingsChanged(
                        st.copyWith(languageCode: val.first),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.autoSpeakLabel),
                    value: st.autoSpeak,
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(autoSpeak: v)),
                  ),
                  Text('${s.speechRate}: ${(st.speechRate * 100).round()}%'),
                  Slider(
                    value: st.speechRate,
                    min: 0.3,
                    max: 0.9,
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(speechRate: v)),
                  ),
                  Text('${s.speechVolume}: ${(st.speechVolume * 100).round()}%'),
                  Slider(
                    value: st.speechVolume,
                    min: 0.2,
                    max: 1.0,
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(speechVolume: v)),
                  ),
                  const SizedBox(height: 6),
                  Text(s.detailLevel,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SegmentedButton<DetailLevel>(
                    segments: [
                      ButtonSegment(
                          value: DetailLevel.brief, label: Text(s.brief)),
                      ButtonSegment(
                          value: DetailLevel.detailed, label: Text(s.detailed)),
                    ],
                    selected: {st.detailLevel},
                    onSelectionChanged: (val) => widget.onSettingsChanged(
                      st.copyWith(detailLevel: val.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(s.performanceSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.dataSaver),
                    value: st.dataSaverMode,
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(dataSaverMode: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.batterySaver),
                    value: st.batterySaverMode,
                    onChanged: (v) => widget
                        .onSettingsChanged(st.copyWith(batterySaverMode: v)),
                  ),
                  Text('${s.textSize}: ${(st.textScale * 100).round()}%'),
                  Slider(
                    value: st.textScale,
                    min: 0.9,
                    max: 1.3,
                    divisions: 4,
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(textScale: v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(s.aiProviderSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _backendCtrl,
                    decoration: InputDecoration(
                      labelText: s.backendUrlLabel,
                      hintText: 'https://your-eshara-api.example.com',
                    ),
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(backendUrl: v)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _geminiCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: s.geminiKeyLabel,
                    ),
                    onChanged: (v) =>
                        widget.onSettingsChanged(st.copyWith(geminiApiKey: v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(s.privacySection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.cameraPerm),
                    trailing: TextButton(
                      onPressed: () async {
                        await Permission.camera.request();
                        await _refreshPermissions();
                      },
                      child: Text(_camGranted ? s.granted : s.grantPermission),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.micPerm),
                    trailing: TextButton(
                      onPressed: () async {
                        await Permission.microphone.request();
                        await _refreshPermissions();
                      },
                      child: Text(_micGranted ? s.granted : s.grantPermission),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.privacyNote,
                    style: const TextStyle(
                        fontSize: 12, color: EsharaColors.mutedSlate, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await widget.storageService.clearAllLocalData();
                      _backendCtrl.clear();
                      _geminiCtrl.clear();
                      widget.onSettingsChanged(const AppSettings());
                    },
                    icon: const Icon(Icons.delete_forever,
                        color: EsharaColors.dangerRed),
                    label: Text(
                      s.deleteAllData,
                      style: const TextStyle(color: EsharaColors.dangerRed),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: EsharaColors.skyBlue,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
