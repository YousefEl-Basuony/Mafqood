import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Calm, eye-friendly Deep Slate Navy background (`#0F1A2E` -> `#0B1220`)
/// with zero geometric clutter and zero color banding.
class MafqoodGlassBackground extends StatelessWidget {
  const MafqoodGlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.bgTop,
            AppColors.bgBottom,
          ],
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
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? AppColors.darkBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
