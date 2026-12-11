import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/database/damchin_seed_data.dart';
import 'core/providers/damchin_providers.dart';
import 'core/router/damchin_router.dart';
import 'core/settings/app_settings_provider.dart';
import 'core/theme/damchin_theme.dart';
import 'features/vault_stats/presentation/app_lock_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const DamchinApp(),
    ),
  );
}

class DamchinApp extends ConsumerStatefulWidget {
  const DamchinApp({super.key});

  @override
  ConsumerState<DamchinApp> createState() => _DamchinAppState();
}

class _DamchinAppState extends ConsumerState<DamchinApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(localAlarmServiceProvider).initialize();
      final prefs = ref.read(sharedPreferencesProvider);
      final db = ref.read(damchinDatabaseProvider);
      final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
      await DamchinSeedData.seedIfFirstLaunch(db: db, prefs: prefs, isPersian: isFa);
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(damchinRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: DamchinTheme.light(),
      darkTheme: DamchinTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (context, child) {
        return DamchinAppLockGate(
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
