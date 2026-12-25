import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/cloud_sync.dart';
import 'services/history_store.dart';
import 'services/settings_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  // Needed before using plugins (files, Firebase) in main().
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Settings saved on the phone (language, backup, reminder).
  await SettingsStore.instance.load();
  final settings = SettingsStore.instance.settings.value;
  appLanguage.value = settings.language;

  // 2. Scan history saved on the phone.
  await HistoryStore.instance.load();

  // 3. Firebase (optional: the app works offline if it is not set up).
  await CloudSync.instance.init();

  runApp(SkinApp(showWelcome: !settings.acceptedDisclaimer));
}

class SkinApp extends StatelessWidget {
  const SkinApp({super.key, required this.showWelcome});

  /// First launch shows the disclaimer; after that the app opens on Home.
  final bool showWelcome;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skin Lesion Checker',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // LanguageScope rebuilds all screens when the language changes,
      // and Directionality switches to right-to-left for Urdu.
      builder: (context, child) => LanguageScope(
        notifier: appLanguage,
        child: Builder(
          builder: (ctx) => Directionality(
            textDirection: LanguageScope.of(ctx) == AppLanguage.ur
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child!,
          ),
        ),
      ),
      home: showWelcome ? const WelcomeScreen() : const HomeScreen(),
    );
  }
}
