import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/l10n/damchin_formatters.dart';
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
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      await Navigator.of(context).maybePop();
      return;
    }
    if (widget.isReplay) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/today');
      }
      return;
    }
    router.go('/today');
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
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final slides = <_OnboardingSlideData>[
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding1Flow,
        badge: l10n.onboarding1Badge,
        badgeIcon: Icons.auto_awesome_rounded,
        title: l10n.onboarding1Title,
        description: l10n.onboarding1Desc,
        accentColor: DamchinColors.violetMid,
        highlights: [
          _OnboardingHighlight(
            icon: Icons.star_rounded,
            color: DamchinColors.routineAmber,
            title: isFa ? '۳ اولویت برتر روز' : 'Top 3 Daily Priorities',
            subtitle: isFa
                ? 'کارهای مهم را بالای صفحه سنجاق کن تا تمرکزت پخش نشود'
                : 'Pin your most critical tasks at the top of Today',
          ),
          _OnboardingHighlight(
            icon: Icons.checklist_rounded,
            color: DamchinColors.doneEmerald,
            title: isFa ? 'زیرکارها و پیشرفت زنده' : 'Subtasks & Live Progress',
            subtitle: isFa
                ? 'کارهای بزرگ را به قدم‌های کوچک بشکن و درصد پیشرفت ببین'
                : 'Break big goals down with real-time completion bars',
          ),
          _OnboardingHighlight(
            icon: Icons.calendar_today_rounded,
            color: DamchinColors.cyanTint,
            title: isFa ? 'جدول ساعتی و تقویم شمسی' : 'Hourly Timeline & Jalali',
            subtitle: isFa
                ? 'برای هر ساعت روز برنامه‌ریزی کن و فردا و آینده را ببین'
                : 'Timebox your day and preview tomorrow and upcoming days',
          ),
        ],
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding2Focus,
        badge: l10n.onboarding2Badge,
        badgeIcon: Icons.timer_rounded,
        title: l10n.onboarding2Title,
        description: l10n.onboarding2Desc,
        accentColor: DamchinColors.cyanTint,
        highlights: [
          _OnboardingHighlight(
            icon: Icons.timelapse_rounded,
            color: DamchinColors.cyanTint,
            title: isFa ? 'پومودورو ۲۵/۵ و ۵۰/۱۰ دقیقه' : '25/5 & 50/10 Pomodoro',
            subtitle: isFa
                ? 'ریتم تمرکز متناسب با انرژی خودت یا تایمر آزاد انتخاب کن'
                : 'Pick classic, deep focus, or open-ended freeflow mode',
          ),
          _OnboardingHighlight(
            icon: Icons.music_note_rounded,
            color: DamchinColors.violetMid,
            title: isFa ? 'موسیقی ملایم آفلاین' : 'Calming Offline Music',
            subtitle: isFa
                ? 'پخش نوای آرامش‌بخش بدون نیاز به اینترنت حین کار'
                : 'Soothing ambient music to block out distractions',
          ),
          _OnboardingHighlight(
            icon: Icons.analytics_rounded,
            color: DamchinColors.doneEmerald,
            title: isFa ? 'گزارش تمرکز و خروجی PDF' : 'Focus History & PDF',
            subtitle: isFa
                ? 'ثبت زمان هر کار و دریافت گزارش ۷ روزه همراه با نمودار'
                : 'Log sessions per task and export weekly visual PDFs',
          ),
        ],
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding3Spaces,
        badge: l10n.onboarding3Badge,
        badgeIcon: Icons.local_fire_department_rounded,
        title: l10n.onboarding3Title,
        description: l10n.onboarding3Desc,
        accentColor: DamchinColors.doneEmerald,
        highlights: [
          _OnboardingHighlight(
            icon: Icons.grid_view_rounded,
            color: DamchinColors.doneEmerald,
            title: isFa ? 'فضاهای کاری مجزا' : 'Dedicated Workspaces',
            subtitle: isFa
                ? 'تفکیک کار، مطالعه، سلامت، شخصی و صندوق ثبت سریع'
                : 'Keep work, study, health, personal, and inbox organized',
          ),
          _OnboardingHighlight(
            icon: Icons.local_fire_department_rounded,
            color: DamchinColors.routineAmber,
            title: isFa ? 'ردیاب هفتگی و زنجیره عادت' : 'Weekly Habit Streaks',
            subtitle: isFa
                ? 'تیک روزانه با محاسبه هوشمند زنجیره و مهلت امروز'
                : 'Build lasting habits with live streak tracking',
          ),
          _OnboardingHighlight(
            icon: Icons.notifications_active_rounded,
            color: DamchinColors.urgentCoral,
            title: isFa ? 'یادآور دقیق و تعویق سریع' : 'Exact Alarms & Snooze',
            subtitle: isFa
                ? 'تکرار روزانه/سه‌روزه و تعویق مستقیم از داخل نوتیفیکیشن'
                : 'Recurring alerts with one-tap snooze in notifications',
          ),
        ],
      ),
      _OnboardingSlideData(
        svgAsset: DamchinAssets.onboarding4Vault,
        badge: l10n.onboarding4Badge,
        badgeIcon: Icons.verified_user_rounded,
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

    final activeSlide = slides[_currentPage];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final safePadding = MediaQuery.paddingOf(context);
            final totalW = constraints.maxWidth;
            final totalH = constraints.maxHeight;
            final usableW = math.max(240.0, totalW - safePadding.horizontal);
            final usableH = math.max(260.0, totalH - safePadding.vertical);
            final textScale =
                MediaQuery.textScalerOf(context).scale(14) / 14.0;
            final isRtl = Directionality.of(context) == TextDirection.rtl;
            final isCompactW = usableW < 360;
            final isWideTablet = usableW >= 720;
            final useHorizontalLayout =
                usableW >= 540 && (usableH < 540 || usableW > usableH * 1.15);
            final isCompactH =
                usableH < 660 || (usableH < 730 && textScale > 1.15);

            if (useHorizontalLayout) {
              return _buildHorizontalOnboarding(
                context: context,
                l10n: l10n,
                tokens: tokens,
                isFa: isFa,
                isRtl: isRtl,
                safePadding: safePadding,
                usableW: usableW,
                usableH: usableH,
                slides: slides,
                activeSlide: activeSlide,
                ctaLabel: ctaLabel,
              );
            }

            final topBarHeight = isCompactH ? 42.0 : 48.0;
            final seamHeight = isCompactH ? 24.0 : 36.0;
            final heightRatio = ((usableH - 500.0) / 360.0).clamp(0.0, 1.0);
            final scaleRelief = ((textScale - 1.1) * 0.14).clamp(0.0, 0.10);
            final targetFraction =
                (0.25 + heightRatio * 0.12 - scaleRelief).clamp(0.22, 0.38);
            final maxTopZone = math.min(340.0, usableH * 0.40);
            final minTopZone = math.min(topBarHeight + 68.0, usableH * 0.32);
            final topZoneTarget = (usableH * targetFraction).clamp(
              minTopZone,
              math.max(minTopZone, maxTopZone),
            );
            final seamTop = safePadding.top + topZoneTarget;
            final illustrationHeight =
                math.max(58.0, topZoneTarget - topBarHeight - 6.0);
            final contentMaxWidth = isWideTablet ? 560.0 : 480.0;
            final horizontalPad =
                isCompactW ? 14.0 : DamchinSpacing.pageMargin;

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
                  child: DamchinSCurveDivider(
                    polarity: DualTonePolarity.darkTopLightBottom,
                    height: seamHeight,
                  ),
                ),
                // 4. Foreground Interactive Content
                SafeArea(
                  child: Column(
                    children: [
                      // Branded Top Bar (Logo + Step Pill + Responsive Skip)
                      SizedBox(
                        height: topBarHeight,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    DamchinAppLogo(
                                      size: isCompactW ? 21 : 24,
                                    ),
                                    SizedBox(width: isCompactW ? 6 : 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          l10n.appName,
                                          maxLines: 1,
                                          style: context.textTheme.titleMedium
                                              ?.copyWith(
                                            color: DamchinColors.pureWhite,
                                            fontWeight: FontWeight.w800,
                                            fontSize: isCompactW ? 14 : 15,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: isCompactW ? 6 : 8),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isCompactW ? 7 : 9,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: activeSlide.accentColor
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(
                                          DamchinRadius.full,
                                        ),
                                        border: Border.all(
                                          color: activeSlide.accentColor
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Text(
                                        '${DamchinFormatters.formatDigits(context, _currentPage + 1)} / ${DamchinFormatters.formatDigits(context, slides.length)}',
                                        maxLines: 1,
                                        style: context.textTheme.labelSmall
                                            ?.copyWith(
                                          color: DamchinColors.pureWhite,
                                          fontWeight: FontWeight.w700,
                                          fontSize: isCompactW ? 10 : 11,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedOpacity(
                                duration: DamchinMotion.tabSwitch,
                                opacity: _currentPage < 3 ? 1.0 : 0.0,
                                child: IgnorePointer(
                                  ignoring: _currentPage == 3,
                                  child: DamchinSkipPill(
                                    key: const ValueKey('onboarding_skip_btn'),
                                    label: l10n.onboardingSkip,
                                    isCompact: isCompactW || isCompactH,
                                    onTap: _finishOnboarding,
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
                              isCompact: isCompactH || isCompactW,
                              contentMaxWidth: contentMaxWidth,
                              horizontalPadding: horizontalPad,
                            );
                          },
                        ),
                      ),
                      // Fixed Bottom Action Area (Dots + CTA)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          isCompactH ? 4 : 6,
                          horizontalPad,
                          isCompactH ? 10 : 18,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: contentMaxWidth),
                          child: _OnboardingBottomActions(
                            slidesCount: slides.length,
                            currentPage: _currentPage,
                            ctaLabel: ctaLabel,
                            isCompact: isCompactH,
                            onSelectPage: (i) => _pageController.animateToPage(
                              i,
                              duration: DamchinMotion.tabSwitch,
                              curve: Curves.easeOutCubic,
                            ),
                            onPrimaryPressed: _handlePrimaryCta,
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

  Widget _buildHorizontalOnboarding({
    required BuildContext context,
    required AppLocalizations l10n,
    required DamchinThemeTokens tokens,
    required bool isFa,
    required bool isRtl,
    required EdgeInsets safePadding,
    required double usableW,
    required double usableH,
    required List<_OnboardingSlideData> slides,
    required _OnboardingSlideData activeSlide,
    required String ctaLabel,
  }) {
    final startPad = isRtl ? safePadding.right : safePadding.left;
    final startInnerW = (usableW * 0.40).clamp(200.0, 400.0);
    final splitOffset = startPad + startInnerW;
    final isShortH = usableH < 430;

    return Stack(
      children: [
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: 0,
          width: splitOffset,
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
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: splitOffset,
          end: 0,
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
        SafeArea(
          child: Row(
            children: [
              // Start Midnight Pane: Brand Header + Interactive SVG Stage
              SizedBox(
                width: startInnerW,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Row(
                        children: [
                          const DamchinAppLogo(size: 22),
                          const SizedBox(width: 7),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                l10n.appName,
                                maxLines: 1,
                                style: context.textTheme.titleSmall?.copyWith(
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: activeSlide.accentColor
                                  .withValues(alpha: 0.18),
                              borderRadius:
                                  BorderRadius.circular(DamchinRadius.full),
                              border: Border.all(
                                color: activeSlide.accentColor
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              '${DamchinFormatters.formatDigits(context, _currentPage + 1)} / ${DamchinFormatters.formatDigits(context, slides.length)}',
                              maxLines: 1,
                              style: context.textTheme.labelSmall?.copyWith(
                                color: DamchinColors.pureWhite,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: (details) {
                          final vx = details.primaryVelocity ?? 0;
                          if (vx.abs() < 180) return;
                          final forward = isRtl ? vx > 0 : vx < 0;
                          if (forward && _currentPage < slides.length - 1) {
                            _pageController.nextPage(
                              duration: DamchinMotion.tabSwitch,
                              curve: Curves.easeOutCubic,
                            );
                          } else if (!forward && _currentPage > 0) {
                            _pageController.previousPage(
                              duration: DamchinMotion.tabSwitch,
                              curve: Curves.easeOutCubic,
                            );
                          }
                        },
                        child: AnimatedSwitcher(
                          duration: DamchinMotion.sheetEnter,
                          switchInCurve: DamchinMotion.sheetCurve,
                          child: _OnboardingIllustrationStage(
                            key: ValueKey(activeSlide.svgAsset),
                            svgAsset: activeSlide.svgAsset,
                            accentColor: activeSlide.accentColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // End Content Pane: Skip + Swipeable Slides + Footer CTA
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: AnimatedOpacity(
                          duration: DamchinMotion.tabSwitch,
                          opacity: _currentPage < 3 ? 1.0 : 0.0,
                          child: IgnorePointer(
                            ignoring: _currentPage == 3,
                            child: DamchinSkipPill(
                              key: const ValueKey('onboarding_skip_btn'),
                              label: l10n.onboardingSkip,
                              onDarkSurface: false,
                              isCompact: isShortH,
                              onTap: _finishOnboarding,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        physics: const BouncingScrollPhysics(),
                        itemCount: slides.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        itemBuilder: (context, index) {
                          return _OnboardingTextColumn(
                            slide: slides[index],
                            isFa: isFa,
                            isCompact: isShortH,
                            contentMaxWidth: 520,
                            horizontalPadding: isShortH ? 16 : 24,
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isShortH ? 16 : 24,
                        4,
                        isShortH ? 16 : 24,
                        isShortH ? 8 : 14,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: _OnboardingBottomActions(
                          slidesCount: slides.length,
                          currentPage: _currentPage,
                          ctaLabel: ctaLabel,
                          isCompact: isShortH,
                          onSelectPage: (i) => _pageController.animateToPage(
                            i,
                            duration: DamchinMotion.tabSwitch,
                            curve: Curves.easeOutCubic,
                          ),
                          onPrimaryPressed: _handlePrimaryCta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OnboardingBottomActions extends StatelessWidget {
  final int slidesCount;
  final int currentPage;
  final String ctaLabel;
  final bool isCompact;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onPrimaryPressed;

  const _OnboardingBottomActions({
    required this.slidesCount,
    required this.currentPage,
    required this.ctaLabel,
    required this.isCompact,
    required this.onSelectPage,
    required this.onPrimaryPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(slidesCount, (i) {
            final active = i == currentPage;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelectPage(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: AnimatedContainer(
                  duration: DamchinMotion.tabSwitch,
                  curve: Curves.easeOutCubic,
                  width: active ? 30 : 9,
                  height: 9,
                  decoration: BoxDecoration(
                    gradient: active ? DamchinColors.brandGradient : null,
                    color: active
                        ? null
                        : tokens.lightZoneTextSecondary.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: isCompact ? 6 : 12),
        Damchin3DButton(
          key: const ValueKey('onboarding_primary_cta'),
          label: ctaLabel,
          icon: Icon(
            currentPage == slidesCount - 1
                ? Icons.rocket_launch_rounded
                : Icons.arrow_forward_rounded,
            size: 18,
            color: DamchinColors.pureWhite,
          ),
          onPressed: onPrimaryPressed,
        ),
      ],
    );
  }
}

class _OnboardingHighlight {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _OnboardingHighlight({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });
}

class _OnboardingSlideData {
  final String svgAsset;
  final String badge;
  final IconData badgeIcon;
  final String title;
  final String description;
  final Color accentColor;
  final List<_OnboardingHighlight> highlights;
  final bool isPersonalizeSlide;

  const _OnboardingSlideData({
    required this.svgAsset,
    required this.badge,
    required this.badgeIcon,
    required this.title,
    required this.description,
    required this.accentColor,
    this.highlights = const [],
    this.isPersonalizeSlide = false,
  });
}

class _OnboardingSlideView extends StatelessWidget {
  final _OnboardingSlideData slide;
  final double illustrationHeight;
  final double seamHeight;
  final bool isCompact;
  final double contentMaxWidth;
  final double horizontalPadding;

  const _OnboardingSlideView({
    required this.slide,
    required this.illustrationHeight,
    required this.seamHeight,
    required this.isCompact,
    this.contentMaxWidth = 480,
    this.horizontalPadding = DamchinSpacing.pageMargin,
  });

  @override
  Widget build(BuildContext context) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    return Column(
      children: [
        // Top Illustration Stage with subtle radial glow & ring
        SizedBox(
          height: illustrationHeight,
          child: _OnboardingIllustrationStage(
            key: ValueKey(slide.svgAsset),
            svgAsset: slide.svgAsset,
            accentColor: slide.accentColor,
          ),
        ),
        SizedBox(height: seamHeight * 0.58),
        // Bottom Content Area (Balanced vertically without empty void)
        Expanded(
          child: _OnboardingTextColumn(
            slide: slide,
            isFa: isFa,
            isCompact: isCompact,
            contentMaxWidth: contentMaxWidth,
            horizontalPadding: horizontalPadding,
          ),
        ),
      ],
    );
  }
}

class _OnboardingIllustrationStage extends StatelessWidget {
  final String svgAsset;
  final Color accentColor;

  const _OnboardingIllustrationStage({
    super.key,
    required this.svgAsset,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        final maxH =
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0;
        final ringCap = math.min(maxW * 0.78, maxH * 0.94);
        final outerGlow = ringCap.clamp(48.0, 240.0);
        final innerRing = (ringCap * 0.90).clamp(42.0, 216.0);

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(svgAsset),
              tween: Tween<double>(begin: 0.92, end: 1.0),
              duration: DamchinMotion.sheetEnter,
              curve: DamchinMotion.sheetCurve,
              builder: (context, enterScale, child) {
                return Opacity(
                  opacity: ((enterScale - 0.92) / 0.08).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - enterScale) * 40),
                    child: Transform.scale(scale: enterScale, child: child),
                  ),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: outerGlow,
                    height: outerGlow,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accentColor.withValues(alpha: 0.24),
                          accentColor.withValues(alpha: 0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: innerRing,
                    height: innerRing,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.18),
                        width: 1,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(365.0, math.max(80.0, maxW - 32)),
                      maxHeight: math.max(48.0, maxH - 8),
                    ),
                    child: SvgPicture.asset(
                      svgAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingTextColumn extends StatelessWidget {
  final _OnboardingSlideData slide;
  final bool isFa;
  final bool isCompact;
  final double contentMaxWidth;
  final double horizontalPadding;

  const _OnboardingTextColumn({
    required this.slide,
    required this.isFa,
    required this.isCompact,
    required this.contentMaxWidth,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return LayoutBuilder(
      builder: (context, bottomConstraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isCompact ? 2 : 4,
            horizontalPadding,
            isCompact ? 10 : 8,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, bottomConstraints.maxHeight - 12),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentMaxWidth),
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
                          vertical: isCompact ? 4 : 5,
                        ),
                        decoration: BoxDecoration(
                          color: slide.accentColor.withValues(
                            alpha: context.isDarkMode ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(
                            DamchinRadius.full,
                          ),
                          border: Border.all(
                            color: slide.accentColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              slide.badgeIcon,
                              size: 14,
                              color: slide.accentColor,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                slide.badge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: slide.accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isCompact ? 6 : 12),
                      Text(
                        slide.title,
                        textAlign: TextAlign.center,
                        style: (isCompact
                                ? context.textTheme.titleLarge
                                : context.textTheme.headlineMedium)
                            ?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                          fontWeight: FontWeight.w800,
                          height: isCompact ? 1.28 : 1.38,
                        ),
                      ),
                      SizedBox(height: isCompact ? 4 : 10),
                      Text(
                        slide.description,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          fontSize: isCompact ? 12.0 : 13.5,
                          color: tokens.lightZoneTextSecondary,
                          height: isCompact ? 1.4 : 1.6,
                        ),
                      ),
                      if (slide.highlights.isNotEmpty) ...[
                        SizedBox(height: isCompact ? 10 : 18),
                        _OnboardingHighlightsCard(
                          highlights: slide.highlights,
                          isCompact: isCompact,
                        ),
                      ],
                      if (slide.isPersonalizeSlide) ...[
                        if (!isCompact) ...[
                          const SizedBox(height: 14),
                          _TrustGuaranteeRow(isFa: isFa),
                          const SizedBox(height: 12),
                        ] else
                          const SizedBox(height: 8),
                        _QuickPersonalizeCard(isCompact: isCompact),
                      ],
                      SizedBox(height: isCompact ? 4 : 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingHighlightsCard extends StatelessWidget {
  final List<_OnboardingHighlight> highlights;
  final bool isCompact;

  const _OnboardingHighlightsCard({
    required this.highlights,
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return NeoCard(
      borderRadius: DamchinRadius.xl,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 11 : 14,
        vertical: isCompact ? 9 : 13,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < highlights.length; i++) ...[
            if (i > 0) ...[
              SizedBox(height: isCompact ? 7 : 10),
              Divider(height: 1, thickness: 1, color: tokens.recessedLightBg),
              SizedBox(height: isCompact ? 7 : 10),
            ],
            Row(
              children: [
                Container(
                  width: isCompact ? 30 : 36,
                  height: isCompact ? 30 : 36,
                  decoration: BoxDecoration(
                    color: highlights[i].color.withValues(
                      alpha: context.isDarkMode ? 0.22 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(DamchinRadius.md),
                    border: Border.all(
                      color: highlights[i].color.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Icon(
                    highlights[i].icon,
                    size: isCompact ? 16 : 19,
                    color: highlights[i].color,
                  ),
                ),
                SizedBox(width: isCompact ? 9 : 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        highlights[i].title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelLarge?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: isCompact ? 12.5 : 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        highlights[i].subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: tokens.lightZoneTextSecondary,
                          height: 1.35,
                          fontSize: isCompact ? 11 : 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TrustGuaranteeRow extends StatelessWidget {
  final bool isFa;

  const _TrustGuaranteeRow({required this.isFa});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.wifi_off_rounded,
        DamchinColors.doneEmerald,
        isFa ? '۱۰۰٪ آفلاین' : '100% Offline',
      ),
      (
        Icons.fingerprint_rounded,
        DamchinColors.violetMid,
        isFa ? 'قفل اثر انگشت' : 'Biometric Lock',
      ),
      (
        Icons.save_alt_rounded,
        DamchinColors.cyanTint,
        isFa ? 'بکاپ محلی' : 'Local Backup',
      ),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: items.map((item) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: item.$2.withValues(alpha: context.isDarkMode ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(DamchinRadius.full),
            border: Border.all(color: item.$2.withValues(alpha: 0.30)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.$1, size: 13, color: item.$2),
              const SizedBox(width: 5),
              Text(
                item.$3,
                style: context.textTheme.labelSmall?.copyWith(
                  color: item.$2,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      }).toList(),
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
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
        final compact = constraints.maxWidth < 310 || textScale >= 1.2;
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
                  Expanded(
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
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52, maxWidth: 84),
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
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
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
      ),
    );
  }
}
