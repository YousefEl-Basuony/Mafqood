import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Shared Mafqood brand emblem combining a location pin and magnifying glass.
class MafqoodLogo extends StatelessWidget {
  const MafqoodLogo({
    super.key,
    this.size = 96,
    this.backgroundColor,
    this.iconColor = Colors.white,
    this.accentColor = AppColors.turquoiseDark,
    this.badgeBorderColor,
  });

  final double size;
  final Color? backgroundColor;
  final Color iconColor;
  final Color accentColor;
  final Color? badgeBorderColor;

  @override
  Widget build(BuildContext context) {
    final containerBg =
        backgroundColor ?? Colors.white.withValues(alpha: 0.12);
    final borderColor =
        badgeBorderColor ?? Colors.white.withValues(alpha: 0.24);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: containerBg,
              borderRadius: BorderRadius.circular(size * 0.28),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Icon(
              Icons.location_on_rounded,
              size: size * 0.56,
              color: iconColor,
            ),
          ),
          Positioned(
            bottom: -size * 0.06,
            right: -size * 0.06,
            child: Container(
              width: size * 0.40,
              height: size * 0.40,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: badgeBorderColor ?? AppColors.navyDeep,
                  width: 2.5,
                ),
              ),
              child: Icon(
                Icons.search_rounded,
                size: size * 0.22,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
