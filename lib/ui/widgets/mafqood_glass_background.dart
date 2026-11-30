import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Eye-friendly frosted-glass background combining deep slate tones,
/// soft teal/sky ambient diffusion, and subtle diagonal glass sheen.
class MafqoodGlassBackground extends StatelessWidget {
  const MafqoodGlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Deep eye-friendly slate base gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.outerViewportDarkest,
                AppColors.bgTop,
                AppColors.bgBottom,
              ],
            ),
          ),
        ),
        // 2. Soft ambient light pools (low-glare, wide radius)
        Positioned(
          top: -110,
          right: -90,
          child: _SoftLightPool(
            size: 320,
            color: AppColors.brandTeal.withValues(alpha: 0.16),
          ),
        ),
        Positioned(
          top: 180,
          left: -120,
          child: _SoftLightPool(
            size: 280,
            color: AppColors.matchBadgeTint.withValues(alpha: 0.09),
          ),
        ),
        Positioned(
          bottom: -130,
          right: -60,
          child: _SoftLightPool(
            size: 340,
            color: AppColors.brandCyanTeal.withValues(alpha: 0.12),
          ),
        ),
        // 3. Subtle diagonal glass reflection & frosted diffusion
        Positioned.fill(
          child: CustomPaint(
            painter: _GlassSheenPainter(),
          ),
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              color: AppColors.bgTop.withValues(alpha: 0.18),
            ),
          ),
        ),
        // 4. Foreground content
        child,
      ],
    );
  }
}

/// Frosted glass container for cards and forms over [MafqoodGlassBackground].
class MafqoodGlassPanel extends StatelessWidget {
  const MafqoodGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 18,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.cardSurface.withValues(alpha: 0.82),
                AppColors.elevatedContainer.withValues(alpha: 0.72),
              ],
            ),
            border: Border.all(
              color: borderColor ?? AppColors.darkBorder.withValues(alpha: 0.9),
              width: 1.1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SoftLightPool extends StatelessWidget {
  const _SoftLightPool({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}

class _GlassSheenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.mintHighlight.withValues(alpha: 0.045),
          Colors.transparent,
          AppColors.skyHighlight.withValues(alpha: 0.03),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(0, size.height * 0.18)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.05,
        size.width,
        size.height * 0.28,
      )
      ..lineTo(size.width, size.height * 0.56)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.38,
        0,
        size.height * 0.52,
      )
      ..close();

    canvas.drawPath(path, sheenPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
