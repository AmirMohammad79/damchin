import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';

class NeoCheckbox extends StatelessWidget {
  final bool isChecked;
  final ValueChanged<bool> onChanged;
  final String? semanticsLabel;

  const NeoCheckbox({
    super.key,
    required this.isChecked,
    required this.onChanged,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Semantics(
      checked: isChecked,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!isChecked);
        },
        child: SizedBox(
          width: DamchinSpacing.minTouchTarget,
          height: DamchinSpacing.minTouchTarget,
          child: Center(
            child: AnimatedContainer(
              duration: DamchinMotion.tabSwitch,
              curve: Curves.easeOutBack,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isChecked
                    ? DamchinColors.doneEmerald
                    : tokens.recessedLightBg,
                border: Border.all(
                  color: isChecked
                      ? DamchinColors.doneEmerald
                      : context.colorScheme.outlineVariant,
                  width: 1.4,
                ),
                boxShadow: isChecked
                    ? [
                        BoxShadow(
                          color: DamchinColors.doneEmerald.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: isChecked
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: DamchinColors.pureWhite,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

enum DamchinBadgeTone { urgent, routine, done, neutral }

class DamchinSemanticBadge extends StatelessWidget {
  final String label;
  final DamchinBadgeTone tone;

  const DamchinSemanticBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    final (Color bg, Color fg) = switch (tone) {
      DamchinBadgeTone.urgent => (tokens.urgentBadgeBg, tokens.urgentBadgeText),
      DamchinBadgeTone.routine => (tokens.routineBadgeBg, tokens.routineBadgeText),
      DamchinBadgeTone.done => (tokens.doneBadgeBg, tokens.doneBadgeText),
      DamchinBadgeTone.neutral => (
          tokens.recessedLightBg,
          tokens.lightZoneTextSecondary
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
      ),
      child: Text(
        label,
        style: context.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class DamchinAnimatedProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Widget? centerChild;

  const DamchinAnimatedProgressRing({
    super.key,
    required this.progress,
    this.size = 80,
    this.strokeWidth = 8,
    this.centerChild,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  size: Size(size, size),
                  isComplex: true,
                  willChange: true,
                  painter: _RingPainter(
                    progress: animatedValue,
                    strokeWidth: strokeWidth,
                    isRtl: isRtl,
                  ),
                ),
              ),
              if (child != null) child,
            ],
          ),
        );
      },
      child: centerChild,
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final bool isRtl;

  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.isRtl,
  });

  static Size? _cachedSize;
  static double? _cachedStroke;
  static Shader? _cachedShader;

  static Shader _resolveShader(Size size, double strokeWidth, Rect rect) {
    if (_cachedShader != null &&
        _cachedSize == size &&
        _cachedStroke == strokeWidth) {
      return _cachedShader!;
    }
    _cachedSize = size;
    _cachedStroke = strokeWidth;
    _cachedShader = const SweepGradient(
      colors: [
        DamchinColors.periwinkleStart,
        DamchinColors.violetMid,
        DamchinColors.violetBloom,
        DamchinColors.periwinkleStart,
      ],
      stops: [0.0, 0.45, 0.85, 1.0],
      transform: GradientRotation(-math.pi / 2),
    ).createShader(rect);
    return _cachedShader!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x1AFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0.0001) return;

    const startAngle = -math.pi / 2;
    final sweepAngle = (isRtl ? -1 : 1) * 2 * math.pi * progress;
    final shader = _resolveShader(size, strokeWidth, rect);

    // Lightweight translucent outer glow instead of expensive MaskFilter.blur.
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = DamchinColors.violetBloom.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 5
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    final tipAngle = startAngle + sweepAngle;
    final tip = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tip,
      strokeWidth * 0.23,
      Paint()..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      strokeWidth != oldDelegate.strokeWidth ||
      isRtl != oldDelegate.isRtl;
}
