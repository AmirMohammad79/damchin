import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import 'onboarding_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _pageController;
  int _currentPage = 0;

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

  Future<void> _finishOnboarding() async {
    await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
    if (!mounted) return;
    if (widget.isReplay) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/today');
      }
      return;
    }
    context.go('/today');
  }

  Future<void> _handlePrimaryCta() async {
    if (_currentPage < 3) {
      HapticFeedback.selectionClick();
      await _pageController.animateToPage(
        _currentPage + 1,
        duration: DamchinMotion.tabSwitch,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    await _finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final slides = <_OnboardingSlideData>[
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding1Flow,
        badge: l10n.onboarding1Badge,
        title: l10n.onboarding1Title,
        description: l10n.onboarding1Desc,
        accentColor: DamchinColors.violetMid,
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding2Focus,
        badge: l10n.onboarding2Badge,
        title: l10n.onboarding2Title,
        description: l10n.onboarding2Desc,
        accentColor: DamchinColors.cyanTint,
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding3Spaces,
        badge: l10n.onboarding3Badge,
        title: l10n.onboarding3Title,
        description: l10n.onboarding3Desc,
        accentColor: DamchinColors.doneEmerald,
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding4Vault,
        badge: l10n.onboarding4Badge,
        title: l10n.onboarding4Title,
        description: l10n.onboarding4Desc,
        accentColor: DamchinColors.violetBloom,
        isPersonalizeSlide: true,
      ),
    ];

    final ctaLabel = switch (_currentPage) {
      0 => l10n.onboardingCtaFirst,
      3 => l10n.onboardingStart,
      _ => l10n.onboardingNext,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final safePadding = MediaQuery.paddingOf(context);
            final totalH = constraints.maxHeight;
            final usableH = math.max(360.0, totalH - safePadding.vertical);
            final isCompactH = usableH <= 680;

            const topBarHeight = 42.0;
            const seamHeight = 40.0;
            final topZoneTarget =
                (usableH * (isCompactH ? 0.36 : 0.44)).clamp(155.0, 345.0);
            final seamTop = safePadding.top + topZoneTarget;
            final illustrationHeight =
                math.max(105.0, topZoneTarget - topBarHeight - 6);

            return Stack(
              children: [
                // 1. Top Midnight Canvas
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: seamTop + seamHeight * 0.65,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
                      ),
                    ),
                  ),
                ),
                // 2. Bottom Light / Dark Adaptive Canvas
                Positioned(
                  top: seamTop + seamHeight * 0.45,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [tokens.lightZoneBg, tokens.lightZoneBgEnd],
                      ),
                    ),
                  ),
                ),
                // 3. Signature S-Curve Wave Divider
                Positioned(
                  top: seamTop,
                  left: 0,
                  right: 0,
                  child: const DamchinSCurveDivider(
                    polarity: DualTonePolarity.darkTopLightBottom,
                    height: seamHeight,
                  ),
                ),
                // 4. Foreground Interactive Content
                SafeArea(
                  child: Column(
                    children: [
                      // Skip Bar
                      SizedBox(
                        height: topBarHeight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DamchinSpacing.pageMargin,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedOpacity(
                                duration: DamchinMotion.tabSwitch,
                                opacity: _currentPage < 3 ? 1.0 : 0.0,
                                child: IgnorePointer(
                                  ignoring: _currentPage == 3,
                                  child: TextButton(
                                    key: const ValueKey('onboarding_skip_btn'),
                                    onPressed: _finishOnboarding,
                                    style: TextButton.styleFrom(
                                      foregroundColor: DamchinColors.lavenderMuted,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          DamchinRadius.full,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      l10n.onboardingSkip,
                                      style: context.textTheme.labelMedium?.copyWith(
                                        color: DamchinColors.lavenderMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Synchronized Swipeable Slides
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          physics: const BouncingScrollPhysics(),
                          itemCount: slides.length,
                          onPageChanged: (index) {
                            setState(() => _currentPage = index);
                          },
                          itemBuilder: (context, index) {
                            final slide = slides[index];
                            return _OnboardingSlideView(
                              slide: slide,
                              illustrationHeight: illustrationHeight,
                              seamHeight: seamHeight,
                              isCompact: isCompactH,
                            );
                          },
                        ),
                      ),
                      // Fixed Bottom Action Area (Dots + CTA)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          DamchinSpacing.pageMargin,
                          8,
                          DamchinSpacing.pageMargin,
                          isCompactH ? 14 : 20,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(slides.length, (i) {
                                  final active = i == _currentPage;
                                  return GestureDetector(
                                    onTap: () => _pageController.animateToPage(
                                      i,
                                      duration: DamchinMotion.tabSwitch,
                                      curve: Curves.easeOutCubic,
                                    ),
                                    child: AnimatedContainer(
                                      duration: DamchinMotion.tabSwitch,
                                      curve: Curves.easeOutCubic,
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      width: active ? 26 : 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        gradient: active
                                            ? DamchinColors.brandGradient
                                            : null,
                                        color: active
                                            ? null
                                            : tokens.lightZoneTextSecondary
                                                .withValues(alpha: 0.28),
                                        borderRadius: BorderRadius.circular(
                                          DamchinRadius.full,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              SizedBox(height: isCompactH ? 14 : 18),
                              Damchin3DButton(
                                key: const ValueKey('onboarding_primary_cta'),
                                label: ctaLabel,
                                onPressed: _handlePrimaryCta,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  final String svgAsset;
  final String badge;
  final String title;
  final String description;
  final Color accentColor;
  final bool isPersonalizeSlide;

  const _OnboardingSlideData({
    required this.svgAsset,
    required this.badge,
    required this.title,
    required this.description,
    required this.accentColor,
    this.isPersonalizeSlide = false,
  });
}

class _OnboardingSlideView extends StatelessWidget {
  final _OnboardingSlideData slide;
  final double illustrationHeight;
  final double seamHeight;
  final bool isCompact;

  const _OnboardingSlideView({
    required this.slide,
    required this.illustrationHeight,
    required this.seamHeight,
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Column(
      children: [
        // Top Illustration Area
        SizedBox(
          height: illustrationHeight,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(slide.svgAsset),
                tween: Tween<double>(begin: 0.92, end: 1.0),
                duration: DamchinMotion.sheetEnter,
                curve: DamchinMotion.sheetCurve,
                builder: (context, enterScale, child) {
                  return Opacity(
                    opacity: ((enterScale - 0.92) / 0.08).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, (1.0 - enterScale) * 90),
                      child: Transform.scale(scale: enterScale, child: child),
                    ),
                  );
                },
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 340,
                    maxHeight: illustrationHeight - 12,
                  ),
                  child: SvgPicture.asset(
                    slide.svgAsset,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: seamHeight * 0.85),
        // Bottom Content Area
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: DamchinSpacing.pageMargin,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('${slide.svgAsset}_text'),
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: DamchinMotion.sheetEnter,
                  curve: DamchinMotion.sheetCurve,
                  builder: (context, t, child) {
                    return Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * 10),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 4),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: isCompact ? 3.5 : 5,
                        ),
                        decoration: BoxDecoration(
                          color: slide.accentColor.withValues(
                            alpha: context.isDarkMode ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                          border: Border.all(
                            color: slide.accentColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          slide.badge,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: slide.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(height: isCompact ? 8 : 14),
                      Text(
                        slide.title,
                        textAlign: TextAlign.center,
                        style: (isCompact
                                ? context.textTheme.titleLarge
                                : context.textTheme.headlineMedium)
                            ?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                          fontWeight: FontWeight.w800,
                          height: isCompact ? 1.3 : 1.4,
                        ),
                      ),
                      SizedBox(height: isCompact ? 6 : 12),
                      Text(
                        slide.description,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          fontSize: isCompact ? 13 : null,
                          color: tokens.lightZoneTextSecondary,
                          height: isCompact ? 1.5 : 1.65,
                        ),
                      ),
                      if (slide.isPersonalizeSlide) ...[
                        SizedBox(height: isCompact ? 10 : 16),
                        _QuickPersonalizeCard(isCompact: isCompact),
                      ],
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickPersonalizeCard extends ConsumerWidget {
  final bool isCompact;

  const _QuickPersonalizeCard({this.isCompact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final isDarkSelected = settings.themeMode == ThemeMode.dark;

    return NeoCard(
      borderRadius: DamchinRadius.xl,
      padding: EdgeInsets.all(isCompact ? 10 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _QuickSetupRow(
            label: l10n.onboardingQuickLang,
            icon: Icons.language_rounded,
            firstLabel: l10n.onboardingLangFa,
            secondLabel: l10n.onboardingLangEn,
            firstSelected: settings.locale.languageCode == 'fa',
            onSelectFirst: () => notifier.setLocale(const Locale('fa')),
            onSelectSecond: () => notifier.setLocale(const Locale('en')),
          ),
          SizedBox(height: isCompact ? 7 : 10),
          Divider(height: 1, thickness: 1, color: tokens.recessedLightBg),
          SizedBox(height: isCompact ? 7 : 10),
          _QuickSetupRow(
            label: l10n.onboardingQuickTheme,
            icon: Icons.palette_outlined,
            firstLabel: l10n.onboardingThemeLight,
            secondLabel: l10n.onboardingThemeDark,
            firstSelected: !isDarkSelected,
            onSelectFirst: () => notifier.setThemeMode(ThemeMode.light),
            onSelectSecond: () => notifier.setThemeMode(ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

class _QuickSetupRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final String firstLabel;
  final String secondLabel;
  final bool firstSelected;
  final VoidCallback onSelectFirst;
  final VoidCallback onSelectSecond;

  const _QuickSetupRow({
    required this.label,
    required this.icon,
    required this.firstLabel,
    required this.secondLabel,
    required this.firstSelected,
    required this.onSelectFirst,
    required this.onSelectSecond,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 290;
        final control = RecessedContainer(
          isDarkSurface: false,
          padding: const EdgeInsets.all(3),
          child: Row(
            children: [
              _QuickSegmentPill(
                label: firstLabel,
                selected: firstSelected,
                onTap: onSelectFirst,
              ),
              _QuickSegmentPill(
                label: secondLabel,
                selected: !firstSelected,
                onTap: onSelectSecond,
              ),
            ],
          ),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(icon, size: 15, color: DamchinColors.violetMid),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.lightZoneTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              control,
            ],
          );
        }

        return Row(
          children: [
            Icon(icon, size: 16, color: DamchinColors.violetMid),
            const SizedBox(width: 6),
            SizedBox(
              width: 62,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelMedium?.copyWith(
                  color: tokens.lightZoneTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: control),
          ],
        );
      },
    );
  }
}

class _QuickSegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QuickSegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: DamchinMotion.tabSwitch,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? tokens.neoCardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(DamchinRadius.full),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: tokens.neoCardShadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected
                  ? context.colorScheme.primary
                  : tokens.lightZoneTextSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
