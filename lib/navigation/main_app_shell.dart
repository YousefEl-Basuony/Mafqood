import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/localization/app_strings.dart';
import '../core/models/chat_message.dart';
import '../core/theme/app_colors.dart';
import '../data/local/app_settings_manager.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/mafqood_repository.dart';
import '../screens/login_screen.dart';
import '../screens/my_profile_screen.dart';
import '../screens/reports_abdelrahman/home_feed_screen.dart';
import '../screens/reports_abdelrahman/search_filter_screen.dart';
import '../screens/smart_yousef/chats_inbox_screen.dart';
import '../screens/smart_yousef/smart_matches_screen.dart';

/// Main bottom-navigation shell hosting the 5 primary tabs of Mafqood.
/// Tabs are lazy-mounted on first visit so app cold startup renders only Home.
class MainAppShell extends StatefulWidget {
  const MainAppShell({super.key});

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  int _currentIndex = 0;
  final Set<int> _mountedTabs = <int>{0};

  Widget _buildTab(int index) {
    switch (index) {
      case 0:
        return const HomeFeedScreen();
      case 1:
        return const SearchFilterScreen();
      case 2:
        return const ChatsInboxScreen();
      case 3:
        return const SmartMatchesScreen();
      case 4:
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
    final repo = context.watch<MafqoodRepository>();

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List<Widget>.generate(
          5,
          (i) => _mountedTabs.contains(i)
              ? _buildTab(i)
              : const SizedBox.shrink(),
        ),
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
        child: StreamBuilder<List<ChatThread>>(
          stream: repo.watchChats(currentUser.uid),
          builder: (context, snap) {
            final totalUnread =
                (snap.data ?? const <ChatThread>[]).fold<int>(
              0,
              (sum, t) => sum + t.unreadCountFor(currentUser.uid),
            );
            Widget chatBadge(Widget icon) => Badge(
                  isLabelVisible: totalUnread > 0,
                  backgroundColor: AppColors.brandTeal,
                  textColor: Colors.white,
                  label: Text(
                    totalUnread > 9 ? '9+' : '$totalUnread',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: icon,
                );

            return NavigationBar(
              backgroundColor:
                  isDark ? AppColors.navBarSurface : AppColors.lightSurface,
              selectedIndex: _currentIndex,
              indicatorColor: AppColors.tealTextIcon.withValues(alpha: 0.16),
              onDestinationSelected: (idx) {
                setState(() {
                  _currentIndex = idx;
                  _mountedTabs.add(idx);
                });
              },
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
                  icon: chatBadge(const Icon(Icons.chat_bubble_outline_rounded)),
                  selectedIcon: chatBadge(
                    const Icon(
                      Icons.chat_bubble_rounded,
                      color: AppColors.tealTextIcon,
                    ),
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
            );
          },
        ),
      ),
    );
  }
}
