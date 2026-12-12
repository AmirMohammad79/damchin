import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/features/onboarding/presentation/onboarding_controller.dart';
import 'package:damchin/features/onboarding/presentation/onboarding_screen.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets('Fresh launch opens OnboardingScreen, steps through all 4 slides, updates theme/locale live on Slide 4, and completes to TodayScreen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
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
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(container.read(onboardingCompletedProvider), isFalse);

    // Slide 1
    expect(find.text('به دم‌چین خوش اومدی؛ روزت رو بچین!'), findsOneWidget);
    expect(find.text('بزن بریم'), findsOneWidget);
    expect(find.text('رد کردن'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    // Slide 2
    expect(find.text('با آرامش، غرقِ کارت شو'), findsOneWidget);
    expect(find.text('ادامه'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    // Slide 3
    expect(find.text('قدم‌های کوچیک، تغییرهای بزرگ'), findsOneWidget);
    expect(find.text('ادامه'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    // Slide 4: interactive locale & theme controls without overflow on 360x640
    expect(tester.takeException(), isNull);
    expect(find.text('اطلاعاتت، فقط مالِ خودته'), findsOneWidget);
    expect(find.text('شروع با دم‌چین'), findsOneWidget);
    expect(find.text('فارسی (شمسی)'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('روشن دوگانه'), findsOneWidget);
    expect(find.text('تاریک نیمه‌شب'), findsOneWidget);

    // Live theme switch -> Midnight Dark
    await tester.tap(find.text('تاریک نیمه‌شب'));
    await tester.pumpAndSettle();
    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);

    // Live language switch -> English (LTR)
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(container.read(appSettingsProvider).locale.languageCode, 'en');
    expect(find.text('Your Data Stays Yours'), findsOneWidget);
    expect(find.text('Start Using Damchin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch back to Persian for final completion
    await tester.tap(find.text('Persian (Jalali)'));
    await tester.pumpAndSettle();
    expect(find.text('شروع با دم‌چین'), findsOneWidget);

    // Complete onboarding -> goes to TodayScreen & persists flag
    await tester.tap(find.byKey(const ValueKey('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(prefs.getBool('damchin_has_seen_onboarding'), isTrue);
    expect(find.text('امروز'), findsWidgets);

    // Also verify Replay entry point from Settings -> Onboarding(isReplay: true)
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('مشاهده مجدد راهنمای شروع'), findsOneWidget);

    await tester.tap(find.text('مشاهده مجدد راهنمای شروع'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    // Skip in replay mode returns cleanly to Settings
    await tester.tap(find.byKey(const ValueKey('onboarding_skip_btn')));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('مشاهده مجدد راهنمای شروع'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Tapping Skip on Slide 1 completes onboarding and sets hasSeenOnboarding = true', (tester) async {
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
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(container.read(onboardingCompletedProvider), isFalse);

    await tester.tap(find.byKey(const ValueKey('onboarding_skip_btn')));
    await tester.pumpAndSettle();

    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(prefs.getBool('damchin_has_seen_onboarding'), isTrue);
    expect(find.text('امروز'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
