import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/biometric_auth_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/features/vault_stats/presentation/app_lock_gate.dart';
import 'package:damchin/features/vault_stats/presentation/vault_stats_screen.dart';

class _FakeBiometricAuthService extends BiometricAuthService {
  String? storedPin;
  bool biometricsAvailable;
  bool biometricResult;
  int biometricCalls = 0;

  _FakeBiometricAuthService({
    this.storedPin,
    this.biometricsAvailable = true,
    this.biometricResult = false,
  });

  @override
  Future<bool> canCheckBiometrics() async => biometricsAvailable;

  @override
  Future<bool> authenticateBiometric({required String localizedReason}) async {
    biometricCalls++;
    return biometricResult;
  }

  @override
  Future<void> saveLocalPin(String pin) async {
    storedPin = pin;
  }

  @override
  Future<bool> hasLocalPin() async => storedPin != null;

  @override
  Future<bool> verifyLocalPin(String pin) async =>
      storedPin != null && storedPin == pin;

  @override
  Future<void> clearLocalPin() async {
    storedPin = null;
  }
}

void main() {
  testWidgets('AppLockGate unlocks via fallback PIN when fingerprint fails and stays unlocked per session', (tester) async {
    SharedPreferences.setMockInitialValues({
      'damchin_app_lock': true,
      'damchin_biometric_lock': true,
      'damchin_auto_prompt_biometric': true,
      'damchin_lock_session_mode': LockSessionMode.perSession.index,
    });
    final prefs = await SharedPreferences.getInstance();
    final fakeAuth = _FakeBiometricAuthService(
      storedPin: '2580',
      biometricsAvailable: true,
      biometricResult: false, // Biometrics fail
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          biometricAuthServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const DamchinAppLockGate(
            child: Scaffold(body: Center(child: Text('APP_CONTENT'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Locked initially even though biometric auth returned false
    expect(find.text('دم‌چین قفل است'), findsOneWidget);
    expect(find.text('باز کردن با پین'), findsOneWidget);
    expect(fakeAuth.biometricCalls, 1);

    // Wrong PIN shows error
    await tester.enterText(find.byType(TextField), '1111');
    await tester.pumpAndSettle();
    expect(find.text('پین واردشده نادرست است'), findsOneWidget);
    expect(find.text('دم‌چین قفل است'), findsOneWidget);

    // Correct 4-digit PIN unlocks immediately
    await tester.enterText(find.byType(TextField), '2580');
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsNothing);
    expect(find.text('APP_CONTENT'), findsOneWidget);

    // Leaving app to background and coming back stays unlocked in perSession mode
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('دم‌چین قفل است'), findsNothing);
    expect(fakeAuth.biometricCalls, 1);
  });

  testWidgets('AppLockGate 5-minute session grace period only relocks after 5 minutes away', (tester) async {
    var fakeNow = DateTime(2026, 12, 12, 10, 0, 0);
    SharedPreferences.setMockInitialValues({
      'damchin_app_lock': true,
      'damchin_biometric_lock': false,
      'damchin_lock_session_mode': LockSessionMode.fiveMinutes.index,
    });
    final prefs = await SharedPreferences.getInstance();
    final fakeAuth = _FakeBiometricAuthService(
      storedPin: '4321',
      biometricsAvailable: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          biometricAuthServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DamchinAppLockGate(
            nowProvider: () => fakeNow,
            child: const Scaffold(body: Center(child: Text('APP_CONTENT'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '4321');
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsNothing);

    // Away for 2 minutes -> still unlocked
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    fakeNow = fakeNow.add(const Duration(minutes: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsNothing);

    // Away for 6 minutes -> re-locks
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    fakeNow = fakeNow.add(const Duration(minutes: 6));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsOneWidget);
  });

  testWidgets('VaultStatsScreen lets user optionally enable/disable lock, set PIN, and pick session mode', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final fakeAuth = _FakeBiometricAuthService();

    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        biometricAuthServiceProvider.overrideWithValue(fakeAuth),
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
            bottomNavigationBar: SizedBox(height: 60),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
    await tester.pumpAndSettle();

    expect(find.text('امنیت و قفل برنامه'), findsOneWidget);
    expect(container.read(appSettingsProvider).appLockEnabled, isFalse);
    expect(find.text('تنظیم یا تغییر پین ۴ رقمی'), findsNothing);

    // Enable optional App Lock -> prompts user for 4-digit PIN
    final lockRow = find.ancestor(
      of: find.text('قفل برنامه'),
      matching: find.byType(InkWell),
    );
    final lockSwitch = find.descendant(
      of: lockRow,
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(lockSwitch);
    await tester.tap(lockSwitch);
    await tester.pumpAndSettle();

    expect(find.text('تنظیم پین ۴ رقمی'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '7890');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(fakeAuth.storedPin, '7890');
    expect(container.read(appSettingsProvider).appLockEnabled, isTrue);
    expect(find.text('تنظیم یا تغییر پین ۴ رقمی'), findsOneWidget);
    expect(find.text('ورود با اثر انگشت / چهره'), findsOneWidget);
    expect(find.text('با بستن کامل'), findsOneWidget);

    // Switch session mode to 5 minutes (scroll comfortably clear of bottom nav/snackbar)
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بعد از ۵ دقیقه'));
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingsProvider).lockSessionMode,
      LockSessionMode.fiveMinutes,
    );
    expect(
      find.text('اگر بیشتر از ۵ دقیقه از برنامه خارج بمانید، در ورود بعدی دوباره قفل می‌شود.'),
      findsOneWidget,
    );

    // User can freely disable security lock again
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 160));
    await tester.pumpAndSettle();
    await tester.tap(lockSwitch);
    await tester.pumpAndSettle();
    expect(container.read(appSettingsProvider).appLockEnabled, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('AppLockGate immediate mode does not relock after unlock on resumed, and locks cleanly on real exit/re-enter', (tester) async {
    SharedPreferences.setMockInitialValues({
      'damchin_app_lock': true,
      'damchin_biometric_lock': true,
      'damchin_auto_prompt_biometric': true,
      'damchin_lock_session_mode': LockSessionMode.immediate.index,
    });
    final prefs = await SharedPreferences.getInstance();
    final fakeAuth = _FakeBiometricAuthService(
      storedPin: '1234',
      biometricsAvailable: true,
      biometricResult: true, // Succeeds on biometric unlock
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          biometricAuthServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const DamchinAppLockGate(
            child: Scaffold(body: Center(child: Text('APP_CONTENT'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Unlocked once by biometrics at launch
    expect(fakeAuth.biometricCalls, 1);
    expect(find.text('دم‌چین قفل است'), findsNothing);
    expect(find.text('APP_CONTENT'), findsOneWidget);

    // Delayed resumed after biometric dialog / keyboard dismissal MUST NOT relock
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fakeAuth.biometricCalls, 1);
    expect(find.text('دم‌چین قفل است'), findsNothing);

    // Real exit (paused) -> re-enter (resumed) -> locks and prompts biometrics once cleanly
    fakeAuth.biometricResult = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakeAuth.biometricCalls, 2);
    expect(find.text('دم‌چین قفل است'), findsOneWidget);

    // Further resumed (e.g. keyboard open/close while typing PIN) must NOT re-prompt biometrics
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakeAuth.biometricCalls, 2);

    // Unlock via PIN -> must stay unlocked even if resumed fires afterwards
    await tester.enterText(find.byType(TextField), '1234');
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsNothing);
    expect(fakeAuth.biometricCalls, 2);
  });

  testWidgets('AppLockGate defaults to choose-on-screen without auto-opening biometrics until user chooses', (tester) async {
    SharedPreferences.setMockInitialValues({
      'damchin_app_lock': true,
      'damchin_biometric_lock': true,
      'damchin_lock_session_mode': LockSessionMode.immediate.index,
    });
    final prefs = await SharedPreferences.getInstance();
    final fakeAuth = _FakeBiometricAuthService(
      storedPin: '1234',
      biometricsAvailable: true,
      biometricResult: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          biometricAuthServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const DamchinAppLockGate(
            child: Scaffold(body: Center(child: Text('APP_CONTENT'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No forced biometric popup when auto-prompt is OFF; user chooses method freely
    expect(fakeAuth.biometricCalls, 0);
    expect(find.text('دم‌چین قفل است'), findsOneWidget);
    expect(find.byKey(const ValueKey('lock_method_pin_tab')), findsOneWidget);
    expect(find.byKey(const ValueKey('lock_method_bio_tab')), findsOneWidget);

    // User chooses PIN and enters Persian digits '۱۲۳۴' -> unlocks
    await tester.enterText(find.byType(TextField), '۱۲۳۴');
    await tester.pumpAndSettle();
    expect(find.text('APP_CONTENT'), findsOneWidget);
    expect(fakeAuth.biometricCalls, 0);

    // Re-lock on exit & return -> still shows choice without forcing popup
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('دم‌چین قفل است'), findsOneWidget);
    expect(fakeAuth.biometricCalls, 0);

    // User switches to Biometric tab -> triggers fingerprint unlock and unlocks
    await tester.tap(find.byKey(const ValueKey('lock_method_bio_tab')));
    await tester.pumpAndSettle();
    expect(fakeAuth.biometricCalls, 1);
    expect(find.text('APP_CONTENT'), findsOneWidget);
  });

  testWidgets('Set PIN dialog validates, reveals PIN, saves Persian digits, and fits compact 320px @ 1.3x', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final fakeAuth = _FakeBiometricAuthService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          biometricAuthServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const VaultStatsScreen(
              bottomNavigationBar: SizedBox(height: 60),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1050));
    await tester.pumpAndSettle();

    final lockRow = find.ancestor(
      of: find.text('قفل برنامه'),
      matching: find.byType(InkWell),
    );
    final lockSwitch = find.descendant(
      of: lockRow,
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(lockSwitch);
    await tester.pumpAndSettle();
    await tester.tap(lockSwitch);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Verify 4 PIN slot boxes render Left-to-Right even in RTL Persian UI
    final slot0Left = tester.getTopLeft(find.byKey(const ValueKey('set_pin_slot_0'))).dx;
    final slot1Left = tester.getTopLeft(find.byKey(const ValueKey('set_pin_slot_1'))).dx;
    final slot2Left = tester.getTopLeft(find.byKey(const ValueKey('set_pin_slot_2'))).dx;
    final slot3Left = tester.getTopLeft(find.byKey(const ValueKey('set_pin_slot_3'))).dx;
    expect(slot0Left, lessThan(slot1Left));
    expect(slot1Left, lessThan(slot2Left));
    expect(slot2Left, lessThan(slot3Left));

    // Toggle visibility and enter digits '12' -> '۱' fills slot 0 (left of '۲' in slot 1)
    await tester.tap(find.byIcon(Icons.visibility_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('set_pin_text_field')), '12');
    await tester.pumpAndSettle();
    expect(find.text('۱'), findsOneWidget);
    expect(find.text('۲'), findsOneWidget);
    expect(
      tester.getCenter(find.text('۱')).dx,
      lessThan(tester.getCenter(find.text('۲')).dx),
    );

    // Tapping Save with < 4 digits shows inline error
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(find.text('لطفاً دقیقاً ۴ رقم وارد کنید'), findsOneWidget);

    // Enter Persian digits '۹۸۷۶' and save
    await tester.enterText(find.byKey(const ValueKey('set_pin_text_field')), '۹۸۷۶');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(fakeAuth.storedPin, '9876');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
