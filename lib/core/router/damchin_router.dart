import 'package:flutter/material.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/focus/presentation/focus_screen.dart';
import '../../features/onboarding/presentation/onboarding_controller.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/spaces_habits/presentation/spaces_habits_screen.dart';
import '../../features/task_editor/presentation/task_editor_sheet.dart';
import '../../features/today/presentation/today_controller.dart';
import '../../features/today/presentation/today_screen.dart';
import '../../features/vault_stats/presentation/vault_stats_screen.dart';
import '../widgets/damchin_asset_icon.dart';
import '../widgets/damchin_bottom_navigation.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final damchinRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/today',
    redirect: (context, state) {
      final hasSeen = ref.read(onboardingCompletedProvider);
      final isOnboarding = state.matchedLocation == '/onboarding';
      if (!hasSeen && !isOnboarding) {
        return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final isReplay = state.uri.queryParameters['replay'] == 'true' ||
              state.extra == true;
          return OnboardingScreen(isReplay: isReplay);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => navigationShell,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) {
                  final l10n = AppLocalizations.of(context);
                  return TodayScreen(
                    onOpenVault: () => context.go('/vault'),
                    bottomNavigationBar: _buildMainNavBar(
                      context,
                      currentIndex: 0,
                      useDarkGlass: false,
                      onFabPressed: () {
                        final targetDate =
                            ref.read(preferredTaskCreationDateProvider);
                        showDamchinTaskEditorSheet(
                          context,
                          initialDate: targetDate,
                        );
                      },
                      fabTooltip: l10n.newButton,
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => CalendarScreen(
                  bottomNavigationBar: _buildMainNavBar(
                    context,
                    currentIndex: 1,
                    useDarkGlass: true,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/focus',
                builder: (context, state) => FocusScreen(
                  bottomNavigationBar: _buildMainNavBar(
                    context,
                    currentIndex: 2,
                    useDarkGlass: true,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/spaces',
                builder: (context, state) => SpacesHabitsScreen(
                  bottomNavigationBar: _buildMainNavBar(
                    context,
                    currentIndex: 3,
                    useDarkGlass: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/vault',
        builder: (context, state) {
          final l10n = AppLocalizations.of(context);
          return VaultStatsScreen(
            bottomNavigationBar: DamchinBottomNavBar(
              currentIndex: 3,
              useDarkGlass: false,
              items: [
                DamchinNavTabItem(
                  label: l10n.navToday,
                  svgAsset: DamchinAssets.navToday,
                  fallbackOutlineIcon: Icons.today_outlined,
                ),
                DamchinNavTabItem(
                  label: l10n.navCalendar,
                  svgAsset: DamchinAssets.navCalendar,
                  fallbackOutlineIcon: Icons.calendar_month_outlined,
                ),
                DamchinNavTabItem(
                  label: l10n.navFocus,
                  svgAsset: DamchinAssets.navFocus,
                  fallbackOutlineIcon: Icons.timer_outlined,
                ),
                DamchinNavTabItem(
                  label: l10n.navVault,
                  svgAsset: DamchinAssets.vaultShieldLock,
                  fallbackOutlineIcon: Icons.shield_outlined,
                ),
              ],
              onTap: (index) {
                switch (index) {
                  case 0:
                    context.go('/today');
                  case 1:
                    context.go('/calendar');
                  case 2:
                    context.go('/focus');
                  case 3:
                    break;
                }
              },
            ),
          );
        },
      ),
    ],
  );
});

Widget _buildMainNavBar(
  BuildContext context, {
  required int currentIndex,
  required bool useDarkGlass,
  VoidCallback? onFabPressed,
  String? fabTooltip,
}) {
  final l10n = AppLocalizations.of(context);
  final shell = StatefulNavigationShell.of(context);

  return DamchinBottomNavBar(
    currentIndex: currentIndex,
    useDarkGlass: useDarkGlass,
    onFabPressed: onFabPressed,
    fabTooltip: fabTooltip,
    items: [
      DamchinNavTabItem(
        label: l10n.navToday,
        svgAsset: DamchinAssets.navToday,
        fallbackOutlineIcon: Icons.today_outlined,
      ),
      DamchinNavTabItem(
        label: l10n.navCalendar,
        svgAsset: DamchinAssets.navCalendar,
        fallbackOutlineIcon: Icons.calendar_month_outlined,
      ),
      DamchinNavTabItem(
        label: l10n.navFocus,
        svgAsset: DamchinAssets.navFocus,
        fallbackOutlineIcon: Icons.timer_outlined,
      ),
      DamchinNavTabItem(
        label: l10n.navSpaces,
        svgAsset: DamchinAssets.navSpaces,
        fallbackOutlineIcon: Icons.grid_view_outlined,
      ),
    ],
    onTap: (index) => shell.goBranch(
      index,
      initialLocation: index == shell.currentIndex,
    ),
  );
}
