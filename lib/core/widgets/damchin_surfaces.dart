import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';

class DamchinTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptic;

  const DamchinTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.enableHaptic = true,
  });

  @override
  State<DamchinTapScale> createState() => _DamchinTapScaleState();
}

class _DamchinTapScaleState extends State<DamchinTapScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.enableHaptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _isPressed ? widget.pressedScale : 1.0,
        duration: DamchinMotion.tapFeedback,
        curve: DamchinMotion.tapCurve,
        child: widget.child,
      ),
    );
  }
}

class NeoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentStripColor;
  final VoidCallback? onTap;

  const NeoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = DamchinRadius.lg,
    this.accentStripColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    final Widget body = accentStripColor == null
        ? Padding(padding: padding, child: child)
        : ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: Stack(
              children: [
                Padding(
                  padding: padding.add(const EdgeInsetsDirectional.only(start: 4)),
                  child: child,
                ),
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: 0,
                  width: 4,
                  child: ColoredBox(color: accentStripColor!),
                ),
              ],
            ),
          );

    final card = Container(
      decoration: BoxDecoration(
        color: tokens.neoCardBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: tokens.neoCardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: tokens.neoCardShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: body,
    );

    if (onTap == null) return card;
    return DamchinTapScale(onTap: onTap, child: card);
  }
}

class DarkGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final VoidCallback? onTap;

  const DarkGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = DamchinRadius.xl,
    this.blurSigma = 16,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    final glass = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.darkGlassBg.withValues(alpha: 0.88),
            tokens.darkZoneTopStart.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: tokens.darkGlassBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x52080A1A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return glass;
    return DamchinTapScale(onTap: onTap, child: glass);
  }
}

class RecessedContainer extends StatelessWidget {
  final Widget child;
  final bool isDarkSurface;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const RecessedContainer({
    super.key,
    required this.child,
    this.isDarkSurface = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.borderRadius = DamchinRadius.full,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDarkSurface ? tokens.recessedDarkBg : tokens.recessedLightBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isDarkSurface
              ? const Color(0x14FFFFFF)
              : (context.isDarkMode
                  ? const Color(0x18FFFFFF)
                  : const Color(0xCCFFFFFF)),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

class Damchin3DButton extends StatelessWidget {
  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final bool expand;

  const Damchin3DButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      constraints: const BoxConstraints(minHeight: 48),
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: DamchinColors.primary3dButtonGradient,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        border: Border.all(
          color: DamchinColors.pureWhite.withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: DamchinColors.lightPrimary.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 7)],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: context.textTheme.labelLarge?.copyWith(
                  color: DamchinColors.pureWhite,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return DamchinTapScale(onTap: onPressed, child: content);
  }
}

class DamchinCircleIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback? onTap;
  final bool isDarkGlass;
  final String? tooltip;
  final double size;

  const DamchinCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.isDarkGlass = true,
    this.tooltip,
    this.size = DamchinSpacing.minTouchTarget,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    final button = DamchinTapScale(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isDarkGlass ? tokens.darkGlassBg : tokens.neoCardBg,
          shape: BoxShape.circle,
          border: Border.all(
            color: isDarkGlass ? tokens.darkGlassBorder : tokens.neoCardBorder,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isDarkGlass
                  ? const Color(0x55080A1A)
                  : tokens.neoCardShadow,
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: icon,
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Sleek, responsive capsule action button for Skip/Dismiss in midnight or light headers.
class DamchinSkipPill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool onDarkSurface;
  final bool isCompact;

  const DamchinSkipPill({
    super.key,
    required this.label,
    required this.onTap,
    this.onDarkSurface = true,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final fgColor = onDarkSurface
        ? DamchinColors.pureWhite.withValues(alpha: 0.88)
        : tokens.lightZoneTextSecondary;
    final bgColor = onDarkSurface
        ? DamchinColors.pureWhite.withValues(alpha: 0.08)
        : tokens.recessedLightBg;
    final borderColor = onDarkSurface
        ? DamchinColors.pureWhite.withValues(alpha: 0.18)
        : tokens.neoCardBorder;

    return Semantics(
      button: true,
      label: label,
      child: DamchinTapScale(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: isCompact ? 76 : 96,
              minHeight: isCompact ? 24 : 26,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 9 : 11,
              vertical: isCompact ? 3.5 : 4.5,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(DamchinRadius.full),
              border: Border.all(color: borderColor, width: 0.9),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: context.textTheme.labelSmall?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                  fontSize: isCompact ? 10.5 : 11.5,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
