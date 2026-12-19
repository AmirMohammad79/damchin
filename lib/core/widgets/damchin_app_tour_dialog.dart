import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../l10n/damchin_formatters.dart';
import '../settings/app_settings_provider.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';
import 'damchin_asset_icon.dart';
import 'damchin_dual_tone_scaffold.dart';
import 'damchin_surfaces.dart';

/// Shows the interactive 5-step guided tour introducing Damchin's core sections.
Future<void> showDamchinAppTourDialog(
  BuildContext context, {
  bool isReplay = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: isReplay,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.78),
    builder: (_) => DamchinAppTourDialog(isReplay: isReplay),
  );
}

class DamchinAppTourDialog extends ConsumerStatefulWidget {
  final bool isReplay;

  const DamchinAppTourDialog({super.key, this.isReplay = false});

  @override
  ConsumerState<DamchinAppTourDialog> createState() =>
      _DamchinAppTourDialogState();
}

class _DamchinAppTourDialogState extends ConsumerState<DamchinAppTourDialog> {
  static const int _totalSteps = 5;

  late final PageController _pageController;
  int _currentIndex = 0;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeAndClose() async {
    if (_isClosing) return;
    _isClosing = true;
    HapticFeedback.lightImpact();
    await ref.read(appSettingsProvider.notifier).markAppTourSeen();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _goToPage(int index) {
    final target = index.clamp(0, _totalSteps - 1);
    if (target == _currentIndex) return;
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      target,
      duration: DamchinMotion.sheetEnter,
      curve: DamchinMotion.sheetCurve,
    );
  }

  void _onNextPressed() {
    if (_currentIndex >= _totalSteps - 1) {
      _completeAndClose();
    } else {
      _goToPage(_currentIndex + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final media = MediaQuery.sizeOf(context);
    final mediaPadding = MediaQuery.paddingOf(context);
    final availW = math.max(240.0, media.width - mediaPadding.horizontal);
    final availH = math.max(240.0, media.height - mediaPadding.vertical);
    final isCompactWidth = availW < 360;
    final isCompactHeight = availH < 640;

    final steps = _buildTourSteps(l10n, isFa: isFa);
    final activeStep = steps[_currentIndex];

    final insetH = isCompactWidth ? 11.0 : 18.0;
    final insetV = isCompactHeight ? 12.0 : 20.0;
    final maxDialogW = math.max(240.0, availW - insetH * 2);
    final maxDialogH = math.max(220.0, availH - insetV * 2);
    final dialogWidth =
        math.min(maxDialogW, isCompactWidth ? maxDialogW : 440.0);
    final double dialogHeight = (maxDialogH * (isCompactHeight ? 0.94 : 0.86))
        .clamp(math.min(220.0, maxDialogH), math.min(648.0, maxDialogH))
        .toDouble();
    final stageRatio = availH < 460 ? 0.27 : (isCompactHeight ? 0.34 : 0.39);
    final double stageHeight =
        (dialogHeight * stageRatio).clamp(84.0, 232.0).toDouble();

    final dialogRadius = BorderRadius.circular(DamchinRadius.xl);
    final outerBorderColor = context.isDarkMode
        ? DamchinColors.darkOutlineVariant
        : tokens.neoCardBorder;

    return Dialog(
      key: const ValueKey('damchin_app_tour_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: insetH,
        vertical: insetV,
      ),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Container(
          key: const ValueKey('tour_dialog_container'),
          decoration: BoxDecoration(
            color: tokens.lightZoneBg,
            borderRadius: dialogRadius,
            boxShadow: [
              BoxShadow(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.50),
                blurRadius: 36,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: dialogRadius,
            border: Border.all(
              color: outerBorderColor,
              width: 1.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: dialogRadius,
            child: Column(
              children: [
                _TourMidnightHeader(
                  sectionLabel: activeStep.sectionBadge,
                  accentColor: activeStep.accentColor,
                  stepBadgeLabel: l10n.tourStepBadge(
                    DamchinFormatters.formatDigits(context, _currentIndex + 1),
                    DamchinFormatters.formatDigits(context, _totalSteps),
                  ),
                  skipLabel: l10n.tourSkip,
                  isCompact: isCompactWidth || isCompactHeight,
                  onSkip: _completeAndClose,
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: steps.length,
                    onPageChanged: (index) {
                      if (_currentIndex != index) {
                        setState(() => _currentIndex = index);
                      }
                    },
                    itemBuilder: (context, index) {
                      final step = steps[index];
                      return _TourSlidePage(
                        step: step,
                        stageHeight: stageHeight,
                        isActive: index == _currentIndex,
                        isCompact: isCompactWidth || isCompactHeight,
                      );
                    },
                  ),
                ),
                _TourFooterBar(
                  currentIndex: _currentIndex,
                  totalSteps: _totalSteps,
                  prevLabel: l10n.tourPrev,
                  nextLabel: l10n.tourNext,
                  finishLabel: l10n.tourFinish,
                  onDotTap: _goToPage,
                  onPrev: _currentIndex > 0
                      ? () => _goToPage(_currentIndex - 1)
                      : null,
                  onNext: _onNextPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<_TourStepData> _buildTourSteps(
    AppLocalizations l10n, {
    required bool isFa,
  }) {
    return [
      _TourStepData(
        id: 'today',
        iconAsset: DamchinAssets.navToday,
        vectorAsset: DamchinAssets.tour1Today,
        sectionBadge: isFa ? 'خانه و امروز' : 'Home & Today',
        accentColor: DamchinColors.violetMid,
        title: l10n.tour1Title,
        description: l10n.tour1Desc,
        goal: l10n.tour1Goal,
      ),
      _TourStepData(
        id: 'calendar',
        iconAsset: DamchinAssets.navCalendar,
        vectorAsset: DamchinAssets.tour2Calendar,
        sectionBadge: isFa ? 'تقویم و ساعت‌ها' : 'Calendar & Hours',
        accentColor: DamchinColors.cyanTint,
        title: l10n.tour2Title,
        description: l10n.tour2Desc,
        goal: l10n.tour2Goal,
      ),
      _TourStepData(
        id: 'focus',
        iconAsset: DamchinAssets.navFocus,
        vectorAsset: DamchinAssets.tour3Focus,
        sectionBadge: isFa ? 'تمرکز و پومودورو' : 'Deep Focus',
        accentColor: DamchinColors.peachTint,
        title: l10n.tour3Title,
        description: l10n.tour3Desc,
        goal: l10n.tour3Goal,
      ),
      _TourStepData(
        id: 'spaces',
        iconAsset: DamchinAssets.navSpaces,
        vectorAsset: DamchinAssets.tour4Spaces,
        sectionBadge: isFa ? 'فضاها و عادت‌ها' : 'Spaces & Habits',
        accentColor: DamchinColors.doneEmerald,
        title: l10n.tour4Title,
        description: l10n.tour4Desc,
        goal: l10n.tour4Goal,
      ),
      _TourStepData(
        id: 'vault',
        iconAsset: DamchinAssets.vaultShieldLock,
        vectorAsset: DamchinAssets.tour5Vault,
        sectionBadge: isFa ? 'آمار، PDF و امنیت' : 'Stats & Privacy',
        accentColor: DamchinColors.violetBloom,
        title: l10n.tour5Title,
        description: l10n.tour5Desc,
        goal: l10n.tour5Goal,
      ),
    ];
  }
}

@immutable
class _TourStepData {
  final String id;
  final String iconAsset;
  final String vectorAsset;
  final String sectionBadge;
  final Color accentColor;
  final String title;
  final String description;
  final String goal;

  const _TourStepData({
    required this.id,
    required this.iconAsset,
    required this.vectorAsset,
    required this.sectionBadge,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.goal,
  });
}

class _TourMidnightHeader extends StatelessWidget {
  final String sectionLabel;
  final Color accentColor;
  final String stepBadgeLabel;
  final String skipLabel;
  final bool isCompact;
  final VoidCallback onSkip;

  const _TourMidnightHeader({
    required this.sectionLabel,
    required this.accentColor,
    required this.stepBadgeLabel,
    required this.skipLabel,
    this.isCompact = false,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Container(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 12 : 14,
        isCompact ? 10 : 11,
        isCompact ? 12 : 14,
        6,
      ),
      decoration: BoxDecoration(
        color: tokens.darkZoneTopStart,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: isCompact ? 28 : 30,
            height: isCompact ? 28 : 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: DamchinColors.pureWhite.withValues(alpha: 0.08),
              border: Border.all(
                color: DamchinColors.pureWhite.withValues(alpha: 0.16),
              ),
            ),
            child: Center(child: DamchinAppLogo(size: isCompact ? 17 : 19)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedContainer(
                duration: DamchinMotion.tabSwitch,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(DamchinRadius.full),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$stepBadgeLabel • $sectionLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w700,
                    fontSize: isCompact ? 10.5 : 11,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          DamchinSkipPill(
            key: const ValueKey('tour_skip_btn'),
            label: skipLabel,
            isCompact: isCompact,
            onTap: onSkip,
          ),
        ],
      ),
    );
  }
}

class _TourSlidePage extends StatelessWidget {
  final _TourStepData step;
  final double stageHeight;
  final bool isActive;
  final bool isCompact;

  const _TourSlidePage({
    required this.step,
    required this.stageHeight,
    required this.isActive,
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    const seamHeight = 26.0;
    final maxStage = math.max(58.0, stageHeight - seamHeight);
    final double illustrationHeight =
        maxStage.clamp(math.min(58.0, maxStage), 200.0).toDouble();

    return Column(
      children: [
        // Midnight Indigo Vector Illustration Stage + Signature S-Curve Divider
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: illustrationHeight,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.center,
                            radius: 0.78,
                            colors: [
                              step.accentColor.withValues(alpha: 0.24),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: AnimatedScale(
                        scale: isActive ? 1.0 : 0.92,
                        duration: DamchinMotion.sheetEnter,
                        curve: DamchinMotion.sheetCurve,
                        child: AnimatedOpacity(
                          opacity: isActive ? 1.0 : 0.72,
                          duration: DamchinMotion.tabSwitch,
                          child: SvgPicture.asset(
                            step.vectorAsset,
                            fit: BoxFit.contain,
                            height: illustrationHeight - 8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const DamchinSCurveDivider(
                polarity: DualTonePolarity.darkTopLightBottom,
                height: seamHeight,
              ),
            ],
          ),
        ),
        // Bottom Light/Dark Adaptive Explanation Canvas
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 16 : 20,
              isCompact ? 6 : 10,
              isCompact ? 16 : 20,
              isCompact ? 10 : 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: step.accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(DamchinRadius.sm),
                        border: Border.all(
                          color: step.accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Center(
                        child: DamchinVectorIcon(
                          step.iconAsset,
                          size: 18,
                          color: step.accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        step.title,
                        style: (isCompact
                                ? context.textTheme.titleMedium
                                : context.textTheme.titleLarge)
                            ?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 10 : 12),
                Text(
                  step.description,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: tokens.lightZoneTextSecondary,
                    height: 1.65,
                  ),
                ),
                SizedBox(height: isCompact ? 12 : 16),
                // Practical "How to use" tip card with harmonious concentric border
                Container(
                  decoration: BoxDecoration(
                    color: tokens.neoCardBg,
                    borderRadius: BorderRadius.circular(DamchinRadius.regular),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.neoCardShadow,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(DamchinRadius.regular),
                    border: Border.all(
                      color: step.accentColor.withValues(alpha: 0.38),
                      width: 1.2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(DamchinRadius.regular),
                    child: Stack(
                      children: [
                        PositionedDirectional(
                          top: 0,
                          bottom: 0,
                          start: 0,
                          width: 4,
                          child: ColoredBox(color: step.accentColor),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            11,
                            12,
                            11,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: step.accentColor.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.tips_and_updates_rounded,
                                  size: 14,
                                  color: step.accentColor,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  step.goal,
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: tokens.lightZoneTextPrimary,
                                    fontWeight: FontWeight.w600,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TourFooterBar extends StatelessWidget {
  final int currentIndex;
  final int totalSteps;
  final String prevLabel;
  final String nextLabel;
  final String finishLabel;
  final ValueChanged<int> onDotTap;
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  const _TourFooterBar({
    required this.currentIndex,
    required this.totalSteps,
    required this.prevLabel,
    required this.nextLabel,
    required this.finishLabel,
    required this.onDotTap,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final isLast = currentIndex >= totalSteps - 1;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: tokens.lightZoneBg,
        border: Border(
          top: BorderSide(
            color: (context.isDarkMode
                    ? DamchinColors.darkOutlineVariant
                    : tokens.neoCardBorder)
                .withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalSteps, (index) {
              final selected = index == currentIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onDotTap(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: AnimatedContainer(
                    duration: DamchinMotion.tabSwitch,
                    curve: DamchinMotion.tabCurve,
                    width: selected ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                      gradient: selected ? DamchinColors.brandGradient : null,
                      color: selected ? null : tokens.neoCardBorder,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale =
                  MediaQuery.textScalerOf(context).scale(14) / 14.0;
              final compactButtons =
                  constraints.maxWidth < 280 || textScale >= 1.28;

              final nextButton = Damchin3DButton(
                key: const ValueKey('tour_next_btn'),
                label: isLast ? finishLabel : nextLabel,
                icon: Icon(
                  isLast
                      ? Icons.rocket_launch_rounded
                      : (isRtl
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded),
                  size: 18,
                  color: DamchinColors.pureWhite,
                ),
                onPressed: onNext,
              );

              if (onPrev == null) {
                return nextButton;
              }

              final prevButton = OutlinedButton(
                key: const ValueKey('tour_prev_btn'),
                onPressed: onPrev,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: tokens.lightZoneTextSecondary,
                  side: BorderSide(color: tokens.neoCardBorder, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(
                  prevLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );

              if (compactButtons) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    nextButton,
                    const SizedBox(height: 8),
                    prevButton,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 2, child: prevButton),
                  const SizedBox(width: 10),
                  Expanded(flex: 3, child: nextButton),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
