import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/focus_audio_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/features/focus/presentation/focus_controller.dart';
import 'package:damchin/features/focus/presentation/focus_screen.dart';

class _HangingFocusAudioService extends FocusAudioService {
  @override
  Future<void> setRainSound(bool enabled) => Completer<void>().future;

  @override
  Future<void> setKeepScreenAwake(bool enabled) => Completer<void>().future;

  @override
  Future<void> dispose() async {}
}

class _NoopFocusAudioService extends FocusAudioService {
  final List<bool> rainCalls = <bool>[];

  @override
  Future<void> setRainSound(bool enabled) async {
    rainCalls.add(enabled);
  }

  @override
  Future<void> setKeepScreenAwake(bool enabled) async {}

  @override
  Future<void> dispose() async {}
}

class _FakeAudioPlayer extends Fake implements AudioPlayer {
  Completer<Duration?>? assetLoadCompleter;
  String? loadedAsset;
  LoopMode _loopMode = LoopMode.off;
  double _volume = 1.0;
  bool _playing = false;
  int playCount = 0;
  int pauseCount = 0;

  @override
  LoopMode get loopMode => _loopMode;

  @override
  double get volume => _volume;

  @override
  bool get playing => _playing;

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) async {
    loadedAsset = assetPath;
    if (assetLoadCompleter != null) {
      return assetLoadCompleter!.future;
    }
    return const Duration(seconds: 16);
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    _loopMode = mode;
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
  }

  @override
  Future<void> play() async {
    _playing = true;
    playCount++;
  }

  @override
  Future<void> pause() async {
    _playing = false;
    pauseCount++;
  }

  @override
  Future<void> dispose() async {
    _playing = false;
  }
}

void main() {
  test('switches focus presets and computes progress accurately', () async {
    final db = DamchinDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
        focusAudioServiceProvider.overrideWithValue(_NoopFocusAudioService()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    final notifier = container.read(focusControllerProvider.notifier);

    expect(container.read(focusControllerProvider).totalSeconds, 25 * 60);

    notifier.selectPreset(FocusPreset.deep50);
    expect(container.read(focusControllerProvider).totalSeconds, 50 * 60);

    notifier.selectPreset(FocusPreset.freeflow);
    expect(container.read(focusControllerProvider).remainingSeconds, 0);
  });

  testWidgets('FocusScreen starts timer and ticks down even if audio/wakelock channels stall', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          focusAudioServiceProvider.overrideWithValue(_HangingFocusAudioService()),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const FocusScreen(bottomNavigationBar: SizedBox(height: 60)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('۲۵:۰۰'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('۲۴:۵۷'), findsOneWidget);

    // Pause before disposing to stop periodic timer cleanly.
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  test('toggleRainSound toggles audio immediately even when timer is paused', () async {
    final db = DamchinDatabase(NativeDatabase.memory());
    final audio = _NoopFocusAudioService();
    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
        focusAudioServiceProvider.overrideWithValue(audio),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    final notifier = container.read(focusControllerProvider.notifier);

    await notifier.toggleRainSound();
    expect(container.read(focusControllerProvider).rainSoundEnabled, isTrue);
    expect(audio.rainCalls, [true]);

    await notifier.toggleRainSound();
    expect(container.read(focusControllerProvider).rainSoundEnabled, isFalse);
    expect(audio.rainCalls, [true, false]);

    // Turn on again, start timer, then pause -> audio pauses with timer
    await notifier.toggleRainSound();
    await notifier.togglePlayPause();
    await notifier.togglePlayPause();
    expect(audio.rainCalls, [true, false, true, true, false]);
  });

  test('FocusAudioService avoids race condition when toggled off during asset load', () async {
    final fakePlayer = _FakeAudioPlayer()..assetLoadCompleter = Completer<Duration?>();
    final service = FocusAudioService(playerFactory: () => fakePlayer);
    addTearDown(service.dispose);

    final enableFuture = service.setRainSound(true);
    // Toggle off before asset finishes loading
    final disableFuture = service.setRainSound(false);

    fakePlayer.assetLoadCompleter!.complete(const Duration(seconds: 16));
    await Future.wait([enableFuture, disableFuture]);

    expect(fakePlayer.loadedAsset, FocusAudioService.ambientAssetPath);
    expect(fakePlayer.loopMode, LoopMode.one);
    expect(fakePlayer.playCount, 0);
    expect(service.isRainPlaying, isFalse);

    // Turning back on starts playback cleanly
    await service.setRainSound(true);
    expect(fakePlayer.playCount, 1);
    expect(fakePlayer.playing, isTrue);
    expect(service.isRainPlaying, isTrue);

    // Turning off pauses immediately
    await service.setRainSound(false);
    expect(fakePlayer.pauseCount, greaterThanOrEqualTo(1));
    expect(fakePlayer.playing, isFalse);
    expect(service.isRainPlaying, isFalse);
  });

  test('calm ambient WAV asset exists and has valid header', () {
    final ambientFile = File('assets/audio/calm_ambient.wav');
    expect(ambientFile.existsSync(), isTrue);
    final bytes = ambientFile.readAsBytesSync();
    expect(bytes.length, greaterThan(44));
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    expect(File('assets/audio/rain_loop.wav').existsSync(), isFalse);
  });

  test('FocusAudioService.setKeepScreenAwake sequential guard resolves latest intent under rapid toggles', () async {
    final firstCompleter = Completer<void>();
    final recordedCalls = <bool>[];
    var callIdx = 0;

    final service = FocusAudioService(
      wakelockToggle: (enable) {
        recordedCalls.add(enable);
        if (callIdx++ == 0) {
          return firstCompleter.future;
        }
        return Future<void>.value();
      },
    );
    addTearDown(service.dispose);

    final f1 = service.setKeepScreenAwake(true);
    final f2 = service.setKeepScreenAwake(false);

    firstCompleter.complete();
    await Future.wait([f1, f2]);

    expect(recordedCalls, [true, false]);
    expect(service.isWakelockEnabled, isFalse);
  });

  test('Focus haptic and keepAwake preferences persist across app restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final db1 = DamchinDatabase(NativeDatabase.memory());
    final container1 = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db1),
        sharedPreferencesProvider.overrideWithValue(prefs),
        focusAudioServiceProvider.overrideWithValue(_NoopFocusAudioService()),
      ],
    );

    final ctrl1 = container1.read(focusControllerProvider.notifier);
    expect(container1.read(focusControllerProvider).hapticEnabled, isTrue);
    expect(container1.read(focusControllerProvider).keepAwakeEnabled, isTrue);

    ctrl1.toggleHaptic();
    await ctrl1.toggleKeepAwake();
    await Future<void>.delayed(Duration.zero);

    expect(container1.read(focusControllerProvider).hapticEnabled, isFalse);
    expect(container1.read(focusControllerProvider).keepAwakeEnabled, isFalse);

    container1.dispose();
    await db1.close();

    // Simulate cold relaunch using same SharedPreferences instance.
    final db2 = DamchinDatabase(NativeDatabase.memory());
    final container2 = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db2),
        sharedPreferencesProvider.overrideWithValue(prefs),
        focusAudioServiceProvider.overrideWithValue(_NoopFocusAudioService()),
      ],
    );
    addTearDown(() async {
      container2.dispose();
      await db2.close();
    });

    final restored = container2.read(focusControllerProvider);
    expect(restored.hapticEnabled, isFalse);
    expect(restored.keepAwakeEnabled, isFalse);
  });

  testWidgets('FocusScreen suppresses all haptic calls when hapticEnabled is false', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final hapticCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          hapticCalls.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          focusAudioServiceProvider.overrideWithValue(_NoopFocusAudioService()),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const FocusScreen(bottomNavigationBar: SizedBox(height: 60)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Turn haptic OFF (should stay silent on turn-off too!)
    await tester.tap(find.text('لرزش لمسی'));
    await tester.pumpAndSettle();
    expect(hapticCalls, isEmpty);

    // Tap Play, Pause, Reset, Preset, Music, KeepAwake -> zero haptic calls!
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.replay_rounded));
    await tester.pump();
    await tester.tap(find.text('۵۰/۱۰ عمیق'));
    await tester.pump();
    await tester.tap(find.text('موسیقی آرامش‌بخش'));
    await tester.pump();
    await tester.tap(find.text('بیدار ماندن صفحه'));
    await tester.pump();

    expect(hapticCalls, isEmpty);

    // Turning haptic back ON triggers confirmation haptic feedback.
    await tester.tap(find.text('لرزش لمسی'));
    await tester.pumpAndSettle();
    expect(hapticCalls, hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  testWidgets('FocusScreen replaces bottom intro with 7-day history filters (1d/3d/7d) and keeps top guide sheet without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());

    final now = DateTime.now();
    final todayNoon = DateTime(now.year, now.month, now.day, 12, 0);
    final yesterday = todayNoon.subtract(const Duration(days: 1));
    final twoDaysAgo = todayNoon.subtract(const Duration(days: 2));
    final fiveDaysAgo = todayNoon.subtract(const Duration(days: 5));
    final fifteenDaysAgo = todayNoon.subtract(const Duration(days: 15));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_focus_1d',
        title: 'مرور جزوه معماری',
        spaceId: 'space_study',
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_focus_3d',
        title: 'تمرین الگوریتم',
        spaceId: 'space_work',
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_focus_7d',
        title: 'گزارش هفتگی',
        spaceId: 'space_work',
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_focus_old',
        title: 'جلسه ماهانه قدیم',
        spaceId: 'space_personal',
      ),
      const [],
    );

    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_1d',
        taskId: const Value('t_focus_1d'),
        spaceId: const Value('space_study'),
        preset: const Value(FocusPreset.classic25),
        durationMinutes: 25,
        completedAt: Value(yesterday),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_3d',
        taskId: const Value('t_focus_3d'),
        spaceId: const Value('space_work'),
        preset: const Value(FocusPreset.deep50),
        durationMinutes: 50,
        completedAt: Value(twoDaysAgo),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_7d',
        taskId: const Value('t_focus_7d'),
        spaceId: const Value('space_work'),
        preset: const Value(FocusPreset.classic25),
        durationMinutes: 25,
        completedAt: Value(fiveDaysAgo),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_old',
        taskId: const Value('t_focus_old'),
        spaceId: const Value('space_personal'),
        preset: const Value(FocusPreset.freeflow),
        durationMinutes: 40,
        completedAt: Value(fifteenDaysAgo),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          focusAudioServiceProvider.overrideWithValue(_NoopFocusAudioService()),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const FocusScreen(bottomNavigationBar: SizedBox(height: 60)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('مدیریت زمان با تکنیک پومودورو'), findsOneWidget);
    expect(find.byKey(const ValueKey('pomodoro_intro_card')), findsNothing);
    expect(find.byKey(const ValueKey('focus_history_card')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('focus_download_pdf_btn')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Default: Past Week (7d) shows all 3 sessions from last 7 days, excludes 15d old session
    expect(find.text('سوابق تمرکز ۷ روز اخیر'), findsOneWidget);
    expect(find.text('مرور جزوه معماری'), findsOneWidget);
    expect(find.text('تمرین الگوریتم'), findsOneWidget);
    expect(find.text('گزارش هفتگی'), findsOneWidget);
    expect(find.text('جلسه ماهانه قدیم'), findsNothing);
    expect(find.byKey(const ValueKey('focus_download_pdf_btn')), findsOneWidget);

    // Switch to Past 3 Days
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('focus_range_3d')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('focus_range_3d')));
    await tester.pumpAndSettle();
    expect(find.text('مرور جزوه معماری'), findsOneWidget);
    expect(find.text('تمرین الگوریتم'), findsOneWidget);
    expect(find.text('گزارش هفتگی'), findsNothing);

    // Switch to Past Day (1d)
    await tester.tap(find.byKey(const ValueKey('focus_range_1d')));
    await tester.pumpAndSettle();
    expect(find.text('مرور جزوه معماری'), findsOneWidget);
    expect(find.text('تمرین الگوریتم'), findsNothing);
    expect(find.text('گزارش هفتگی'), findsNothing);

    // Top guide icon still opens Pomodoro introduction sheet
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pomodoro_guide_btn')),
      -260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pomodoro_guide_btn')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('چرا پومودورو؟'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
