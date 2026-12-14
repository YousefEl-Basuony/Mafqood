import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Deep Charcoal background (`#0A0F14`) with a soft top radial ambient teal
/// glow (`#14B8A6` at `0.14` opacity) and zero geometric clutter.
class MafqoodGlassBackground extends StatelessWidget {
  const MafqoodGlassBackground({
    super.key,
    required this.child,
    this.forceDark = false,
  });

  final Widget child;
  final bool forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark || Theme.of(context).brightness == Brightness.dark;
    final baseBg = isDark ? AppColors.bgBottom : AppColors.lightBackground;

    return ColoredBox(
      color: baseBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -1.05),
                radius: 1.2,
                colors: [
                  AppColors.brandTeal.withValues(alpha: isDark ? 0.14 : 0.08),
                  baseBg.withValues(alpha: 0.0),
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Clean subtle surface panel (`#131B22`) with thin border (`white @ 7%`).
class MafqoodGlassPanel extends StatelessWidget {
  const MafqoodGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.borderColor,
    this.forceDark = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final bool forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark || Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ??
              (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}
