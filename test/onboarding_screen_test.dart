import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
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
    expect(find.text('به دم‌چین خوش اومدی!'), findsOneWidget);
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

  const responsiveMatrix = <({String name, Size size, double scale})>[
    (name: 'compact 320x568 @ 1.3x', size: Size(320, 568), scale: 1.3),
    (name: 'small phone 360x640 @ 1.15x', size: Size(360, 640), scale: 1.15),
    (name: 'standard phone 412x915 @ 1.0x', size: Size(412, 915), scale: 1.0),
    (name: 'landscape phone 640x360 @ 1.0x', size: Size(640, 360), scale: 1.0),
    (name: 'landscape tall 844x390 @ 1.15x', size: Size(844, 390), scale: 1.15),
    (name: 'tablet 840x1024 @ 1.2x', size: Size(840, 1024), scale: 1.2),
  ];

  for (final vp in responsiveMatrix) {
    testWidgets('OnboardingScreen all 4 slides fit without overflow on ${vp.name}', (tester) async {
      tester.view.physicalSize = vp.size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final settings = ref.watch(appSettingsProvider);
              return MaterialApp(
                locale: settings.locale,
                themeMode: settings.themeMode,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(vp.scale),
                  ),
                  child: child!,
                ),
                home: const OnboardingScreen(isReplay: true),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final skipRect =
          tester.getRect(find.byKey(const ValueKey('onboarding_skip_btn')));
      expect(skipRect.height, lessThanOrEqualTo(42));
      expect(skipRect.width, lessThanOrEqualTo(110));
      expect(skipRect.top, lessThanOrEqualTo(90));

      for (var step = 0; step < 3; step++) {
        await tester.tap(find.byKey(const ValueKey('onboarding_primary_cta')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // On Slide 4, test switching locale -> EN and dark theme without overflow
      final enFinder = find.text('English');
      await tester.ensureVisible(enFinder);
      await tester.pumpAndSettle();
      await tester.tap(enFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final darkFinder = find.text('Midnight Dark');
      await tester.ensureVisible(darkFinder);
      await tester.pumpAndSettle();
      await tester.tap(darkFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  }
}
