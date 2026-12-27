import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/eshara_theme.dart';
import 'models/app_settings.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/speech_service.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EsharaApp());
}

class EsharaApp extends StatefulWidget {
  const EsharaApp({super.key});

  @override
  State<EsharaApp> createState() => _EsharaAppState();
}

class _EsharaAppState extends State<EsharaApp> {
  final StorageService _storage = StorageService();
  final SpeechService _speech = SpeechService();
  AppSettings _settings = const AppSettings();
  int _tabIndex = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final loaded = await _storage.loadSettings();
    await _speech.init(
      languageCode: loaded.languageCode,
      rate: loaded.speechRate,
      volume: loaded.speechVolume,
    );
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _loaded = true;
    });
  }

  Future<void> _updateSettings(AppSettings updated) async {
    setState(() => _settings = updated);
    await _storage.saveSettings(updated);
    await _speech.updateSettings(
      languageCode: updated.languageCode,
      rate: updated.speechRate,
      volume: updated.speechVolume,
    );
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_settings.languageCode);
    final locale = Locale(_settings.languageCode);

    return MaterialApp(
      title: 'ESHARA',
      debugShowCheckedModeBanner: false,
      theme: EsharaTheme.buildTheme(textScale: _settings.textScale),
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(_settings.textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: !_loaded
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : Scaffold(
              body: IndexedStack(
                index: _tabIndex,
                children: [
                  HomeScreen(
                    strings: strings,
                    settings: _settings,
                    speechService: _speech,
                    storageService: _storage,
                    onOpenHistoryTab: () => setState(() => _tabIndex = 1),
                  ),
                  HistoryScreen(
                    key: ValueKey('history_$_tabIndex'),
                    strings: strings,
                    storageService: _storage,
                  ),
                  SettingsScreen(
                    strings: strings,
                    settings: _settings,
                    storageService: _storage,
                    onSettingsChanged: _updateSettings,
                  ),
                ],
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tabIndex,
                onDestinationSelected: (i) => setState(() => _tabIndex = i),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    label: strings.navHome,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.history_outlined),
                    selectedIcon: const Icon(Icons.history_rounded),
                    label: strings.navHistory,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings_rounded),
                    label: strings.navSettings,
                  ),
                ],
              ),
            ),
    );
  }
}
