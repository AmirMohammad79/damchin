import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/focus_audio_service.dart';
import 'package:damchin/features/focus/presentation/focus_controller.dart';

class _NoopFocusAudioService extends FocusAudioService {
  @override
  Future<void> setRainSound(bool enabled) async {}

  @override
  Future<void> setKeepScreenAwake(bool enabled) async {}

  @override
  Future<void> dispose() async {}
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
}
