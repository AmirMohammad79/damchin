import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';
import 'damchin_asset_icon.dart';
import 'damchin_surfaces.dart';

class DamchinNavTabItem {
  final String label;
  final String svgAsset;
  final IconData fallbackOutlineIcon;

  const DamchinNavTabItem({
    required this.label,
    required this.svgAsset,
    required this.fallbackOutlineIcon,
  });
}

class DamchinOrbFab extends StatelessWidget {
  final VoidCallback onPressed;
  final String? tooltip;

  const DamchinOrbFab({
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    final orb = DamchinTapScale(
      onTap: onPressed,
      pressedScale: 0.93,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [DamchinColors.violetMid, DamchinColors.lightPrimary]
                : const [DamchinColors.pureWhite, Color(0xFFECEEF9)],
          ),
          border: Border.all(
            color: isDark
                ? DamchinColors.pureWhite.withValues(alpha: 0.25)
                : DamchinColors.pureWhite,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: DamchinColors.periwinkleStart.withValues(alpha: 0.34),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: const Color(0xFF181E4A).withValues(alpha: 0.14),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.add_rounded,
          size: 30,
          color: isDark ? DamchinColors.pureWhite : DamchinColors.lightPrimary,
        ),
      ),
    );

    if (tooltip == null) return orb;
    return Tooltip(message: tooltip!, child: orb);
  }
}

class DamchinBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final List<DamchinNavTabItem> items;
  final ValueChanged<int> onTap;
  final bool useDarkGlass;
  final VoidCallback? onFabPressed;
  final String? fabTooltip;

  const DamchinBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.useDarkGlass,
    this.onFabPressed,
    this.fabTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final effectiveDark = useDarkGlass || context.isDarkMode;

    final barBg = effectiveDark ? tokens.darkTabBarBg : tokens.lightTabBarBg;
    final topBorderColor = effectiveDark
        ? const Color(0x1FFFFFFF)
        : const Color(0xF2FFFFFF);
    final activeTextColor =
        effectiveDark ? DamchinColors.pureWhite : DamchinColors.lightPrimary;
    final inactiveColor =
        effectiveDark ? DamchinColors.lavenderMuted : DamchinColors.coolSlate;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 360 ? 8.0 : 16.0;

    Widget bar = RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(DamchinRadius.xl),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: barBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(DamchinRadius.xl),
                  ),
                  border: Border(
                    top: BorderSide(color: topBorderColor, width: 1),
                  ),
                  boxShadow: effectiveDark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x14181E4A),
                            blurRadius: 16,
                            offset: Offset(0, -6),
                          ),
                        ],
                ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    onFabPressed != null ? 16 : 10,
                    horizontalPad,
                    8,
                  ),
                  child: Row(
                    children: List.generate(items.length, (index) {
                      final item = items[index];
                      final isSelected = index == currentIndex;

                      return Expanded(
                        child: DamchinTapScale(
                          onTap: () => onTap(index),
                          pressedScale: 0.92,
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: DamchinSpacing.minTouchTarget,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: DamchinMotion.tabSwitch,
                                  child: isSelected
                                      ? DamchinVectorIcon(
                                          item.svgAsset,
                                          key: ValueKey('active_$index'),
                                          size: 24,
                                        )
                                      : Icon(
                                          item.fallbackOutlineIcon,
                                          key: ValueKey('inactive_$index'),
                                          size: 22,
                                          color: inactiveColor,
                                        ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      context.textTheme.labelSmall?.copyWith(
                                    color: isSelected
                                        ? activeTextColor
                                        : inactiveColor,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              ),
            ),
          ),
          if (onFabPressed != null)
            Positioned(
              top: -28,
              child: DamchinOrbFab(
                onPressed: onFabPressed!,
                tooltip: fabTooltip,
              ),
            ),
        ],
      ),
    );

    if (screenWidth > 620) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: bar,
        ),
      );
    }
    return bar;
  }
}
