import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Calm, eye-friendly Deep Slate Navy background (`#0F1A2E` -> `#0B1220`)
/// with zero geometric clutter and zero color banding.
class MafqoodGlassBackground extends StatelessWidget {
  const MafqoodGlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [AppColors.bgTop, AppColors.bgBottom]
              : const [AppColors.lightBackground, Color(0xFFEAF2FA)],
        ),
      ),
      child: child,
    );
  }
}

/// Clean elevated dark-mode panel (`#131D31`) with thin border (`#263554`).
class MafqoodGlassPanel extends StatelessWidget {
  const MafqoodGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 16,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
