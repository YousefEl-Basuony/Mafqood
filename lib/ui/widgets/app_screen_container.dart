import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Deep Charcoal scaffold container with a soft top radial ambient glow
/// and clean Light Mode support.
class AppScreenContainer extends StatelessWidget {
  const AppScreenContainer({
    super.key,
    required this.child,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.useSafeArea = true,
  });

  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final EdgeInsetsGeometry padding;
  final bool useSafeArea;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = isDark ? AppColors.bgBottom : AppColors.lightBackground;

    Widget body = Padding(
      padding: padding,
      child: child,
    );

    if (useSafeArea) {
      body = SafeArea(child: body);
    }

    return Scaffold(
      backgroundColor: baseBg,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: baseBg,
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
          body,
        ],
      ),
    );
  }
}
