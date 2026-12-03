/// المسؤول عن الملف: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Crisp, high-contrast UI components & smooth animations for `smart_yousef` screens.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../ui/widgets/mafqood_glass_background.dart';

/// Shared screen backdrop using [MafqoodGlassBackground].
class MafqoodScreenBackdrop extends StatelessWidget {
  const MafqoodScreenBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MafqoodGlassBackground(
      child: SafeArea(child: child),
    );
  }
}

/// Crisp elevated surface card with subtle press scale and shadow.
class MafqoodSurfaceCard extends StatefulWidget {
  const MafqoodSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
    this.borderRadius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  State<MafqoodSurfaceCard> createState() => _MafqoodSurfaceCardState();
}

class _MafqoodSurfaceCardState extends State<MafqoodSurfaceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = widget.backgroundColor ??
        (isDark ? AppColors.cardSurface : AppColors.lightSurface);
    final border = widget.borderColor ??
        (isDark ? AppColors.darkBorder : AppColors.lightBorder);

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Container(
        margin: widget.margin,
        decoration: BoxDecoration(
          color: baseBg,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: border, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: widget.onTap != null
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapUp: widget.onTap != null
                ? (_) => setState(() => _pressed = false)
                : null,
            onTapCancel: widget.onTap != null
                ? () => setState(() => _pressed = false)
                : null,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean circular match-score indicator using Sky-Blue (`#38BDF8` / `#BAE6FD`).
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: percentage / 100.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CleanRingPainter(
              progress: progress,
              color: AppColors.matchBadgeTint,
              trackColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
            child: Center(
              child: Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: isDark
                      ? AppColors.matchBadgeText
                      : AppColors.brandCyanTeal,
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
  _CleanRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 3.5;

    final track = Paint()
      ..color = trackColor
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

/// Smooth staggered slide-up + fade-in entrance animation.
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
    final extraMs = (index * 55).clamp(0, 260);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 280 + extraMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
  }
}
