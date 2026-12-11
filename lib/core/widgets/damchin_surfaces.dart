import 'dart:ui';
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

    final card = Container(
      decoration: BoxDecoration(
        color: tokens.neoCardBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: tokens.neoCardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: tokens.neoCardShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (accentStripColor != null)
                Container(width: 4, color: accentStripColor),
              Expanded(child: Padding(padding: padding, child: child)),
            ],
          ),
        ),
      ),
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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73080A1A),
            blurRadius: 32,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: tokens.darkGlassBg,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: tokens.darkGlassBorder, width: 1),
            ),
            child: child,
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        gradient: DamchinColors.primary3dButtonGradient,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        border: Border.all(
          color: DamchinColors.pureWhite.withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: DamchinColors.lightPrimary.withValues(alpha: 0.36),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 8)],
          Text(
            label,
            style: context.textTheme.labelLarge?.copyWith(
              color: DamchinColors.pureWhite,
              fontWeight: FontWeight.w700,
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

  const DamchinCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.isDarkGlass = true,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    final button = DamchinTapScale(
      onTap: onTap,
      child: Container(
        width: DamchinSpacing.minTouchTarget,
        height: DamchinSpacing.minTouchTarget,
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
