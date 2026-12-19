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
import 'package:damchin/core/widgets/damchin_app_tour_dialog.dart';
import 'package:damchin/features/vault_stats/presentation/vault_stats_screen.dart';
import 'package:damchin/main.dart';

class _TourTestAlarmService extends LocalAlarmService {
  AlarmPermissionStatus statusToReturn;

  _TourTestAlarmService({required this.statusToReturn});

  @override
  Future<void> initialize() async {}

  @override
  Future<AlarmPermissionStatus> checkPermissionsStatus() async => statusToReturn;

  @override
  Future<bool> ensurePermissions({bool requestExact = true}) async {
    statusToReturn = const AlarmPermissionStatus(
      platformSupported: true,
      notificationsGranted: true,
      exactAlarmsGranted: true,
    );
    return true;
  }

  @override
  Future<int> syncAllTaskAlarms(
    List<TaskWithDetails> tasks, {
    bool isPersian = true,
  }) async =>
      0;
}

void main() {
  testWidgets(
    'App tour launches after permissions dialog, steps through all 5 sections, and persists completion',
    (tester) async {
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

      final fakeAlarms = _TourTestAlarmService(
        statusToReturn: const AlarmPermissionStatus(
          platformSupported: true,
          notificationsGranted: false,
          exactAlarmsGranted: false,
        ),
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

      // Permissions dialog appears first
      expect(find.byType(AppPermissionsDialog), findsOneWidget);
      expect(find.byType(DamchinAppTourDialog), findsNothing);

      await tester.tap(find.byKey(const ValueKey('permissions_allow_btn')));
      await tester.pumpAndSettle();

      // Tour dialog automatically follows permissions dialog
      expect(find.byType(AppPermissionsDialog), findsNothing);
      expect(find.byType(DamchinAppTourDialog), findsOneWidget);

      // Verify Skip button sits cleanly at top-left corner of the tour container
      final tourContainerRect =
          tester.getRect(find.byKey(const ValueKey('tour_dialog_container')));
      final tourSkipRect =
          tester.getRect(find.byKey(const ValueKey('tour_skip_btn')));
      expect(tourSkipRect.left - tourContainerRect.left, lessThanOrEqualTo(24));
      expect(tourSkipRect.top - tourContainerRect.top, lessThanOrEqualTo(24));
      expect(tourSkipRect.height, lessThanOrEqualTo(40));

      // Slide 1: Home
      expect(find.text('روزت رو با آرامش و تمرکز بچین'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
      await tester.pumpAndSettle();

      // Slide 2: Calendar
      expect(find.text('به هر ساعت روزت یه نقش مشخص بده'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
      await tester.pumpAndSettle();

      // Slide 3: Focus
      expect(find.text('تایمر رو بزن و غرقِ کارت شو'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
      await tester.pumpAndSettle();

      // Slide 4: Spaces & Habits
      expect(find.text('زندگی‌ت رو مرتب کن، عادت بساز'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
      await tester.pumpAndSettle();

      // Slide 5: Vault & Analytics
      expect(find.text('رشدت رو ببین، خیالت راحت باشه'), findsOneWidget);
      expect(find.text('شروع کنیم!'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(DamchinAppTourDialog), findsNothing);
      expect(container.read(appSettingsProvider).hasSeenAppTour, isTrue);
      expect(prefs.getBool('damchin_has_seen_app_tour'), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'App tour renders cleanly on compact 320px @ 1.3x and Skip persists seen flag',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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
            home: const Scaffold(body: DamchinAppTourDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final err = tester.takeException();
      expect(err, isNull, reason: 'Slide 1 error: $err');
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const ValueKey('tour_next_btn')));
        await tester.pumpAndSettle();
        final stepErr = tester.takeException();
        expect(stepErr, isNull, reason: 'Slide ${i + 2} error: $stepErr');
      }

      await tester.tap(find.byKey(const ValueKey('tour_skip_btn')));
      await tester.pumpAndSettle();

      expect(container.read(appSettingsProvider).hasSeenAppTour, isTrue);
      expect(prefs.getBool('damchin_has_seen_app_tour'), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'Settings screen includes replay row that opens DamchinAppTourDialog',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'damchin_initial_seed_v1_done': true,
        'damchin_has_seen_onboarding': true,
        'damchin_has_seen_app_tour': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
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
            home: const VaultStatsScreen(
              bottomNavigationBar: SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final replayFinder = find.text('آشنایی سریع با بخش‌های برنامه');
      await tester.scrollUntilVisible(
        replayFinder,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(replayFinder, findsOneWidget);
      await tester.tap(replayFinder);
      await tester.pumpAndSettle();

      expect(find.byType(DamchinAppTourDialog), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
