import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/localization/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../data/local/app_settings_manager.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/app_update_service.dart';
import '../navigation/app_routes.dart';
import '../screens/auth_profile_mahmoud/login_screen.dart';
import '../screens/auth_profile_mahmoud/my_profile_screen.dart';
import '../screens/reports_abdelrahman/home_feed_screen.dart';
import '../screens/reports_abdelrahman/search_filter_screen.dart';
import '../screens/Yousef_Screens/smart_matches_screen.dart';
import '../ui/widgets/app_update_dialog.dart';

/// Main shell with lazy-mounted tabs and a Floating Pill Bottom Bar
/// featuring a prominent centered quick-report (`+`) button.
class MainAppShell extends StatefulWidget {
  const MainAppShell({super.key});

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  int _currentIndex = 0;
  final Set<int> _mountedTabs = <int>{0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkAppUpdateOnLaunch());
    });
  }

  Future<void> _checkAppUpdateOnLaunch() async {
    if (!kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true') return;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    final updateInfo = await AppUpdateService.instance.checkForUpdate();
    if (!mounted || updateInfo == null) return;
    final isArabic = context.read<AppSettingsManager>().isArabic;
    await AppUpdateDialog.show(context, updateInfo, isArabic: isArabic);
  }

  void _selectTab(int index) {
    if (index < 0 || index > 3) return;
    setState(() {
      _currentIndex = index;
      _mountedTabs.add(index);
    });
  }

  Widget _buildTab(int index) {
    switch (index) {
      case 0:
        return HomeFeedScreen(onNavigateTab: _selectTab);
      case 1:
        return const SearchFilterScreen();
      case 2:
        return const SmartMatchesScreen();
      case 3:
        return const MyProfileScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = context.watch<AuthRepository>().currentUser;
    if (currentUser == null) {
      return const LoginScreen();
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final pillBg = isDark
        ? AppColors.navBarSurface.withValues(alpha: 0.92)
        : AppColors.lightSurface.withValues(alpha: 0.94);
    final pillBorder = isDark ? AppColors.navBarBorder : AppColors.lightBorder;
    final activePillColor = isDark
        ? AppColors.navBarActivePill
        : AppColors.brandTeal.withValues(alpha: 0.14);

    return Scaffold(
      extendBody: true,
      backgroundColor: isDark ? AppColors.bgBottom : AppColors.lightBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _currentIndex,
              children: List<Widget>.generate(
                4,
                (i) => _mountedTabs.contains(i)
                    ? _buildTab(i)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: bottomInset + 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(color: pillBorder, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _FloatingNavItem(
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          label: AppStrings.tr(isArabic, 'الرئيسية', 'Home'),
                          isSelected: _currentIndex == 0,
                          isDark: isDark,
                          activePillColor: activePillColor,
                          onTap: () => _selectTab(0),
                        ),
                      ),
                      Expanded(
                        child: _FloatingNavItem(
                          icon: Icons.search_rounded,
                          activeIcon: Icons.search_rounded,
                          label: AppStrings.tr(isArabic, 'البحث', 'Search'),
                          isSelected: _currentIndex == 1,
                          isDark: isDark,
                          activePillColor: activePillColor,
                          onTap: () => _selectTab(1),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Tooltip(
                          message: AppStrings.tr(
                            isArabic,
                            'إبلاغ سريع',
                            'Quick Report',
                          ),
                          child: InkWell(
                            key: const Key('floating_quick_report_btn'),
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.reportItem),
                            borderRadius: BorderRadius.circular(26),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: AppColors.tealTextIcon,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 28,
                                color: AppColors.darkContrast,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _FloatingNavItem(
                          icon: Icons.auto_awesome_outlined,
                          activeIcon: Icons.auto_awesome_rounded,
                          label: AppStrings.tr(
                            isArabic,
                            'التطابقات',
                            'Matches',
                          ),
                          isSelected: _currentIndex == 2,
                          isDark: isDark,
                          activePillColor: activePillColor,
                          onTap: () => _selectTab(2),
                        ),
                      ),
                      Expanded(
                        child: _FloatingNavItem(
                          icon: Icons.person_outline_rounded,
                          activeIcon: Icons.person_rounded,
                          label: AppStrings.tr(isArabic, 'حسابي', 'Account'),
                          isSelected: _currentIndex == 3,
                          isDark: isDark,
                          activePillColor: activePillColor,
                          onTap: () => _selectTab(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  const _FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.activePillColor,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final bool isDark;
  final Color activePillColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = isSelected
        ? (isDark ? AppColors.textLightHeading : AppColors.brandCyanTeal)
        : (isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? activePillColor : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 20,
              color: fgColor,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
