/// المسؤول عن الملف: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Clean, production-grade UI components for `smart_yousef` screens.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Standard elevated surface card for Mafqood's dark-navy UI.
class MafqoodSurfaceCard extends StatelessWidget {
  const MafqoodSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.borderColor,
    this.onTap,
    this.borderRadius = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final border = borderColor ?? const Color(0xFF283652);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.navySurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Clean circular match-score indicator without flashy gradients.
class MatchScoreBadge extends StatelessWidget {
  const MatchScoreBadge({
    super.key,
    required this.percentage,
    this.size = 50,
  });

  final int percentage;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = percentage >= 85
        ? AppColors.turquoise
        : (percentage >= 70 ? AppColors.infoBlue : AppColors.warningAmber);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: percentage / 100.0),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CleanRingPainter(progress: progress, color: color),
            child: Center(
              child: Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CleanRingPainter extends CustomPainter {
  _CleanRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 3.5;

    final track = Paint()
      ..color = const Color(0xFF2A3954)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _CleanRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Subtle list item entrance animation.
class SmoothListEntry extends StatelessWidget {
  const SmoothListEntry({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final extraMs = (index * 45).clamp(0, 220);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 240 + extraMs),
      curve: Curves.easeOut,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - value)),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
  }
}
