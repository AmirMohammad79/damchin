import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/focus_audio_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/core/widgets/damchin_app_tour_dialog.dart';
import 'package:damchin/core/widgets/damchin_asset_icon.dart';
import 'package:damchin/core/widgets/damchin_bottom_navigation.dart';
import 'package:damchin/features/calendar/presentation/calendar_screen.dart';
import 'package:damchin/features/focus/presentation/focus_screen.dart';
import 'package:damchin/features/spaces_habits/presentation/spaces_habits_screen.dart';
import 'package:damchin/features/task_editor/presentation/task_editor_sheet.dart';
import 'package:damchin/features/today/presentation/today_screen.dart';
import 'package:damchin/features/vault_stats/presentation/vault_stats_screen.dart';

class _NoopFocusAudioService extends FocusAudioService {
  @override
  Future<void> setRainSound(bool enabled) async {}

  @override
  Future<void> setKeepScreenAwake(bool enabled) async {}

  @override
  Future<void> dispose() async {}
}

Widget _dummyNavBar() {
  return DamchinBottomNavBar(
    currentIndex: 0,
    useDarkGlass: false,
    onTap: (_) {},
    onFabPressed: () {},
    items: const [
      DamchinNavTabItem(
        label: 'امروز',
        svgAsset: DamchinAssets.navToday,
        fallbackOutlineIcon: Icons.today_outlined,
      ),
      DamchinNavTabItem(
        label: 'تقویم',
        svgAsset: DamchinAssets.navCalendar,
        fallbackOutlineIcon: Icons.calendar_month_outlined,
      ),
      DamchinNavTabItem(
        label: 'تمرکز',
        svgAsset: DamchinAssets.navFocus,
        fallbackOutlineIcon: Icons.timer_outlined,
      ),
      DamchinNavTabItem(
        label: 'فضاها',
        svgAsset: DamchinAssets.navSpaces,
        fallbackOutlineIcon: Icons.grid_view_outlined,
      ),
    ],
  );
}

Future<void> _pumpResponsiveScreen(
  WidgetTester tester, {
  required Size size,
  required double textScale,
  required DamchinDatabase db,
  required SharedPreferences prefs,
  required Widget child,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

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
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: widget!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  late DamchinDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'damchin_initial_seed_v1_done': true});
    prefs = await SharedPreferences.getInstance();
    db = DamchinDatabase(NativeDatabase.memory());
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't1',
        title: 'طراحی سیستم پشتیبان‌گیری آفلاین و بررسی معماری',
        spaceId: 'space_work',
      ),
      const [],
    );
    await db.addHabit(HabitsCompanion.insert(id: 'h1', title: 'مطالعه ۲۰ صفحه آفلاین'));
  });

  tearDown(() async {
    await db.close();
  });

  const viewports = <({String name, Size size, double scale})>[
    (name: 'compact 320px @ 1.3x', size: Size(320, 568), scale: 1.3),
    (name: 'standard 390px @ 1.0x', size: Size(390, 844), scale: 1.0),
    (name: 'tablet 840px @ 1.15x', size: Size(840, 1024), scale: 1.15),
  ];

  for (final vp in viewports) {
    testWidgets('All core screens render without overflow on ${vp.name}', (tester) async {
      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: TodayScreen(onOpenVault: () {}, bottomNavigationBar: _dummyNavBar()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: CalendarScreen(bottomNavigationBar: _dummyNavBar()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: FocusScreen(bottomNavigationBar: _dummyNavBar()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: SpacesHabitsScreen(bottomNavigationBar: _dummyNavBar()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: VaultStatsScreen(bottomNavigationBar: _dummyNavBar()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: const Scaffold(body: DamchinTaskEditorSheet()),
      );

      await _pumpResponsiveScreen(
        tester,
        size: vp.size,
        textScale: vp.scale,
        db: db,
        prefs: prefs,
        child: const Scaffold(body: DamchinAppTourDialog(isReplay: true)),
      );
    });
  }
}
