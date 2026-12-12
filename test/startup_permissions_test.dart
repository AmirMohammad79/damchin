import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/local_alarm_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/core/widgets/app_permissions_dialog.dart';
import 'package:damchin/main.dart';

class _FakeLocalAlarmService extends LocalAlarmService {
  AlarmPermissionStatus statusToReturn;
  bool ensureResult;
  int ensureCalls = 0;

  _FakeLocalAlarmService({
    required this.statusToReturn,
    this.ensureResult = true,
  });

  @override
  Future<void> initialize() async {}

  @override
  Future<AlarmPermissionStatus> checkPermissionsStatus() async => statusToReturn;

  @override
  Future<bool> ensurePermissions({bool requestExact = true}) async {
    ensureCalls++;
    if (ensureResult) {
      statusToReturn = const AlarmPermissionStatus(
        platformSupported: true,
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    }
    return ensureResult;
  }

  @override
  Future<int> syncAllTaskAlarms(
    List<TaskWithDetails> tasks, {
    bool isPersian = true,
  }) async =>
      0;
}

void main() {
  testWidgets('TodayScreen requests missing permissions at startup with clear reasons and persists choice', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'damchin_initial_seed_v1_done': true,
      'damchin_has_seen_onboarding': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final fakeAlarms = _FakeLocalAlarmService(
      statusToReturn: const AlarmPermissionStatus(
        platformSupported: true,
        notificationsGranted: false,
        exactAlarmsGranted: false,
      ),
      ensureResult: true,
    );

    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        localAlarmServiceProvider.overrideWithValue(fakeAlarms),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Rationale dialog appears automatically on startup when permissions are missing
    expect(find.byType(AppPermissionsDialog), findsOneWidget);
    expect(find.text('دسترسی‌های مورد نیاز دم‌چین'), findsOneWidget);
    expect(find.text('ارسال اعلان یادآورها'), findsOneWidget);
    expect(find.text('زمان‌بندی دقیق سر ساعت'), findsOneWidget);
    expect(find.text('اثر انگشت و چهره (اختیاری)'), findsOneWidget);

    // Grant permissions via CTA
    await tester.tap(find.byKey(const ValueKey('permissions_allow_btn')));
    await tester.pumpAndSettle();

    expect(fakeAlarms.ensureCalls, 1);
    expect(find.byType(AppPermissionsDialog), findsNothing);
    expect(
      container.read(appSettingsProvider).hasPromptedStartupPermissions,
      isTrue,
    );
    expect(
      prefs.getBool('damchin_startup_permissions_prompted'),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('AppPermissionsDialog renders cleanly on compact 320px @ 1.3x and Not Now marks prompted', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fakeAlarms = _FakeLocalAlarmService(
      statusToReturn: const AlarmPermissionStatus(
        platformSupported: true,
        notificationsGranted: true,
        exactAlarmsGranted: false,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        localAlarmServiceProvider.overrideWithValue(fakeAlarms),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: widget!,
          ),
          home: Scaffold(
            body: AppPermissionsDialog(
              initialStatus: fakeAlarms.statusToReturn,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('فعال'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('permissions_not_now_btn')));
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingsProvider).hasPromptedStartupPermissions,
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
