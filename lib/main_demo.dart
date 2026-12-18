import 'dart:async';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/database/damchin_database.dart';
import 'core/demo/damchin_demo_seed.dart';
import 'core/providers/damchin_providers.dart';
import 'core/settings/app_settings_provider.dart';
import 'features/focus/presentation/focus_controller.dart';
import 'main.dart';

/// Isolated showcase entrypoint for QA and Cafe Bazaar screenshot capture.
/// Run via: `flutter run -t lib/main_demo.dart`
/// Never used in `lib/main.dart` / production Release builds.
class DemoFocusController extends FocusController {
  @override
  FocusState build() {
    super.build();
    return const FocusState(
      preset: FocusPreset.classic25,
      totalSeconds: 25 * 60,
      remainingSeconds: 17 * 60 + 45, // ~30% elapsed (~17m remaining during capture)
      isRunning: false,
      isBreakPhase: false,
      currentSession: 1,
      totalSessions: 4,
      linkedTaskId: DamchinDemoSeed.demoUiTaskId,
      rainSoundEnabled: true,
      hapticEnabled: true,
      keepAwakeEnabled: true,
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final demoDb = DamchinDatabase(
    driftDatabase(name: 'damchin_screenshot_demo_db'),
  );
  await DamchinDemoSeed.seedShowcaseState(db: demoDb, prefs: prefs);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      damchinDatabaseProvider.overrideWithValue(demoDb),
      focusControllerProvider.overrideWith(DemoFocusController.new),
    ],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DamchinApp(),
    ),
  );

  // Start the live Focus Timer ticker + soothing ambient sound right after boot
  // so Focus screen renders a genuinely ticking Pomodoro session when visited.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(container.read(focusControllerProvider.notifier).togglePlayPause());
  });
}
