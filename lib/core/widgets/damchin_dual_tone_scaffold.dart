import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';

enum DualTonePolarity {
  darkTopLightBottom,
  lightTopDarkBottom,
}

class DamchinSCurveDivider extends StatelessWidget {
  final DualTonePolarity polarity;
  final double height;

  const DamchinSCurveDivider({
    super.key,
    required this.polarity,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final isDarkTop = polarity == DualTonePolarity.darkTopLightBottom;
    final topColor = isDarkTop ? tokens.darkZoneTopEnd : tokens.lightZoneBgEnd;
    final bottomColor =
        isDarkTop ? tokens.lightZoneBg : tokens.darkZoneBottomStart;

    return RepaintBoundary(
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          isComplex: true,
          willChange: false,
          painter: _SCurveWavePainter(
            topColor: topColor,
            bottomColor: bottomColor,
            highlightColor: tokens.seamHighlight,
            isDarkTop: isDarkTop,
            isRtl: isRtl,
          ),
        ),
      ),
    );
  }
}

class _SCurveWavePainter extends CustomPainter {
  final Color topColor;
  final Color bottomColor;
  final Color highlightColor;
  final bool isDarkTop;
  final bool isRtl;

  const _SCurveWavePainter({
    required this.topColor,
    required this.bottomColor,
    required this.highlightColor,
    required this.isDarkTop,
    required this.isRtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    if (!isRtl) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = topColor);

    final Path wavePath;
    if (isDarkTop) {
      wavePath = Path()
        ..moveTo(0, h * (36 / 48))
        ..cubicTo(
          w * (110 / 390),
          h,
          w * (250 / 390),
          h * (4 / 48),
          w,
          h * (14 / 48),
        );
    } else {
      wavePath = Path()
        ..moveTo(0, h * (14 / 48))
        ..cubicTo(
          w * (140 / 390),
          h * (4 / 48),
          w * (280 / 390),
          h,
          w,
          h * (34 / 48),
        );
    }

    final fillArea = Path.from(wavePath)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.save();
    canvas.translate(0, -3);
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = const Color(0x1E0E0E1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = const Color(0x2E0E0E1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    canvas.drawPath(fillArea, Paint()..color = bottomColor);

    canvas.drawPath(
      wavePath,
      Paint()
        ..color = highlightColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SCurveWavePainter oldDelegate) =>
      topColor != oldDelegate.topColor ||
      bottomColor != oldDelegate.bottomColor ||
      highlightColor != oldDelegate.highlightColor ||
      isDarkTop != oldDelegate.isDarkTop ||
      isRtl != oldDelegate.isRtl;
}

class DamchinDualToneScaffold extends StatefulWidget {
  final DualTonePolarity polarity;
  final Widget topZoneChild;
  final Widget? bottomZoneChild;
  final List<Widget>? bottomSlivers;
  final Widget? bottomNavigationBar;
  final double bottomSafePadding;
  final ScrollController? scrollController;

  const DamchinDualToneScaffold({
    super.key,
    required this.polarity,
    required this.topZoneChild,
    this.bottomZoneChild,
    this.bottomSlivers,
    this.bottomNavigationBar,
    this.bottomSafePadding = 120,
    this.scrollController,
  }) : assert(bottomZoneChild != null || bottomSlivers != null);

  @override
  State<DamchinDualToneScaffold> createState() => _DamchinDualToneScaffoldState();
}

class _DamchinDualToneScaffoldState extends State<DamchinDualToneScaffold> {
  ScrollController? _internalController;
  bool _showStatusShield = false;

  ScrollController get _effectiveController =>
      widget.scrollController ?? (_internalController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _effectiveController.addListener(_handleScroll);
  }

  @override
  void didUpdateWidget(covariant DamchinDualToneScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      (oldWidget.scrollController ?? _internalController)
          ?.removeListener(_handleScroll);
      _effectiveController.addListener(_handleScroll);
      _handleScroll();
    }
  }

  void _handleScroll() {
    final controller = _effectiveController;
    if (!controller.hasClients) return;
    final next = controller.offset > 12.0;
    if (next != _showStatusShield && mounted) {
      setState(() => _showStatusShield = next);
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleScroll);
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final isDarkTop = widget.polarity == DualTonePolarity.darkTopLightBottom;
    final useLightStatusIcons = isDarkTop || context.isDarkMode;
    final statusOverlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          useLightStatusIcons ? Brightness.light : Brightness.dark,
      statusBarBrightness:
          useLightStatusIcons ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          (widget.bottomNavigationBar != null || !isDarkTop || context.isDarkMode)
              ? (context.isDarkMode || widget.polarity == DualTonePolarity.lightTopDarkBottom
                  ? Brightness.light
                  : Brightness.dark)
              : Brightness.dark,
    );
    final mediaPadding = MediaQuery.paddingOf(context);
    final effectiveBottomSafePadding = widget.bottomNavigationBar == null
        ? math.max(widget.bottomSafePadding, mediaPadding.bottom + 28.0)
        : widget.bottomSafePadding + mediaPadding.bottom * 0.45;
    final statusShieldBg = isDarkTop ? tokens.darkZoneTopStart : tokens.lightZoneBg;
    final statusShieldBorder = isDarkTop
        ? DamchinColors.darkOutlineVariant.withValues(alpha: 0.45)
        : tokens.neoCardBorder;

    final topDecoration = isDarkTop
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
            ),
          )
        : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.lightZoneBg, tokens.lightZoneBgEnd],
            ),
          );

    final bottomDecoration = isDarkTop
        ? BoxDecoration(color: tokens.lightZoneBg)
        : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.darkZoneBottomStart, tokens.darkZoneBottomEnd],
            ),
          );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalMargin =
        screenWidth < 360 ? 14.0 : DamchinSpacing.pageMargin;
    const maxContentWidth = 680.0;

    Widget wrapResponsiveWidth(Widget child) {
      if (screenWidth <= maxContentWidth) return child;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: child,
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusOverlay,
      child: Scaffold(
        backgroundColor:
            isDarkTop ? tokens.lightZoneBg : tokens.darkZoneBottomEnd,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _effectiveController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    decoration: topDecoration,
                    child: Stack(
                      children: [
                        if (isDarkTop)
                          const Positioned(
                            top: -40,
                            left: -30,
                            child: _AmbientRadialGlow(size: 260),
                          ),
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalMargin,
                              DamchinSpacing.gutterMd,
                              horizontalMargin,
                              DamchinSpacing.gutterLg,
                            ),
                            child: wrapResponsiveWidth(widget.topZoneChild),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: const Offset(0, -1),
                    child: DamchinSCurveDivider(polarity: widget.polarity),
                  ),
                ),
                if (widget.bottomSlivers != null)
                  ...List.generate(widget.bottomSlivers!.length, (index) {
                    final sidePadding = screenWidth > maxContentWidth
                        ? (screenWidth - maxContentWidth) / 2 + horizontalMargin
                        : horizontalMargin;
                    final isFirst = index == 0;
                    final isLast = index == widget.bottomSlivers!.length - 1;
                    return SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePadding,
                        isFirst ? DamchinSpacing.gutterSm : 0,
                        sidePadding,
                        isLast ? effectiveBottomSafePadding : 0,
                      ),
                      sliver: widget.bottomSlivers![index],
                    );
                  })
                else
                  SliverLayoutBuilder(
                    builder: (context, sliverConstraints) {
                      return SliverToBoxAdapter(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: sliverConstraints.remainingPaintExtent,
                          ),
                          child: Container(
                            decoration: bottomDecoration,
                            child: Stack(
                              children: [
                                if (!isDarkTop)
                                  const Positioned(
                                    top: 20,
                                    right: -50,
                                    child: _AmbientRadialGlow(size: 280),
                                  ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    horizontalMargin,
                                    DamchinSpacing.gutterSm,
                                    horizontalMargin,
                                    effectiveBottomSafePadding,
                                  ),
                                  child: wrapResponsiveWidth(widget.bottomZoneChild!),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            if (mediaPadding.top > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: mediaPadding.top,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: _showStatusShield ? 1.0 : 0.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: statusShieldBg,
                        border: Border(
                          bottom: BorderSide(color: statusShieldBorder, width: 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.bottomNavigationBar != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: widget.bottomNavigationBar!,
              ),
          ],
        ),
      ),
    );
  }
}

class _AmbientRadialGlow extends StatelessWidget {
  final double size;
  const _AmbientRadialGlow({required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              DamchinColors.midnightGlow.withValues(alpha: 0.55),
              DamchinColors.midnightDeep.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

class DamchinOfflinePill extends StatelessWidget {
  final String label;
  final bool onDarkSurface;

  const DamchinOfflinePill({
    super.key,
    required this.label,
    required this.onDarkSurface,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = onDarkSurface
        ? DamchinColors.midnightDeep
        : (context.isDarkMode ? DamchinColors.midnightDeep : DamchinColors.inkNavy);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        border: Border.all(color: DamchinColors.darkOutlineVariant, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: DamchinColors.doneEmerald,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: DamchinColors.pureWhite,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
