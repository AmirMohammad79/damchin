import 'dart:async';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/focus_audio_service.dart';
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
}
