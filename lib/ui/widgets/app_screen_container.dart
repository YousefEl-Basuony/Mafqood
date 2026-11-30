import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Unified screen container with calm, eye-friendly Dark/Light background
/// and smooth fade-in animation.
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

    Widget body = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      builder: (context, value, childWidget) => Opacity(
        opacity: value,
        child: childWidget,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (useSafeArea) {
      body = SafeArea(child: body);
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgBottom : AppColors.lightBackground,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [AppColors.bgTop, AppColors.bgBottom]
                : const [AppColors.lightBackground, AppColors.lightSurfaceVariant],
          ),
        ),
        child: body,
      ),
    );
  }
}
