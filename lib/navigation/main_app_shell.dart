import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/localization/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../data/local/app_settings_manager.dart';
import '../screens/my_profile_screen.dart';
import '../screens/reports_abdelrahman/home_feed_screen.dart';
import '../screens/reports_abdelrahman/search_filter_screen.dart';
import '../screens/smart_yousef/chats_inbox_screen.dart';
import '../screens/smart_yousef/smart_matches_screen.dart';

/// Main bottom-navigation shell hosting the 4 primary tabs of Mafqood.
class MainAppShell extends StatefulWidget {
  const MainAppShell({super.key});

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  int _currentIndex = 0;

  static const List<Widget> _tabs = [
    HomeFeedScreen(),
    SearchFilterScreen(),
    ChatsInboxScreen(),
    SmartMatchesScreen(),
    MyProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.navBarBorder : AppColors.lightBorder,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          backgroundColor:
              isDark ? AppColors.navBarSurface : AppColors.lightSurface,
          selectedIndex: _currentIndex,
          indicatorColor: AppColors.tealTextIcon.withValues(alpha: 0.16),
          onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(
                Icons.home_rounded,
                color: AppColors.tealTextIcon,
              ),
              label: AppStrings.tr(isArabic, 'الرئيسية', 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.tealTextIcon,
              ),
              label: AppStrings.tr(isArabic, 'البحث', 'Search'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: const Icon(
                Icons.chat_bubble_rounded,
                color: AppColors.tealTextIcon,
              ),
              label: AppStrings.tr(isArabic, 'المحادثات', 'Chats'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.tealTextIcon,
              ),
              label: AppStrings.tr(isArabic, 'التطابقات', 'Matches'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(
                Icons.person_rounded,
                color: AppColors.tealTextIcon,
              ),
              label: AppStrings.tr(isArabic, 'ملفي', 'Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
