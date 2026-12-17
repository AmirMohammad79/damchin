import 'dart:async';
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
import 'core/widgets/damchin_asset_icon.dart';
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

class _DamchinAppState extends ConsumerState<DamchinApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prefs = ref.read(sharedPreferencesProvider);
      final db = ref.read(damchinDatabaseProvider);
      final alarms = ref.read(localAlarmServiceProvider);
      final settings = ref.read(appSettingsProvider);
      final isFa = settings.locale.languageCode == 'fa';
      await DamchinSeedData.purgeSampleSeedDataIfNeeded(db: db, prefs: prefs);
      // Pre-compile SVG vectors in background isolates after first frame.
      unawaited(DamchinAssets.precacheCoreVectors());
      if (!mounted) return;
      if (settings.localAlarmsEnabled) {
        final tasks = await db.watchAllActiveTasks().first;
        if (!mounted) return;
        unawaited(
          alarms.syncAllTaskAlarms(
            tasks,
            isPersian: isFa,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (ref.read(currentDayProvider) != today) {
        ref.read(currentDayProvider.notifier).state = today;
      }
      final settings = ref.read(appSettingsProvider);
      if (settings.localAlarmsEnabled) {
        final db = ref.read(damchinDatabaseProvider);
        final alarms = ref.read(localAlarmServiceProvider);
        final isFa = settings.locale.languageCode == 'fa';
        unawaited(
          db.watchAllActiveTasks().first.then((tasks) {
            if (!mounted) return Future<void>.value();
            return alarms.syncAllTaskAlarms(tasks, isPersian: isFa).then((_) {});
          }),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    final locale = ref.watch(appSettingsProvider.select((s) => s.locale));
    final router = ref.read(damchinRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: DamchinTheme.light(),
      darkTheme: DamchinTheme.dark(),
      themeMode: themeMode,
      locale: locale,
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
