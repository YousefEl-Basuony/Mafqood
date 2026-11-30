import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';

/// Three-page RTL onboarding walkthrough introducing Mafqood's core features.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      icon: Icons.add_location_alt_rounded,
      accentColor: AppColors.turquoiseDark,
      title: 'بلّغ عن مفقوداتك بسهولة',
      description:
          'أضف تفاصيل الغرض المفقود ومكان فقدانه وصورته في ثوانٍ ليصل بلاغك للمجتمع فوراً.',
    ),
    _OnboardingPageData(
      icon: Icons.volunteer_activism_rounded,
      accentColor: AppColors.brandCyanTeal,
      title: 'ساعد غيرك يلاقي حاجته',
      description:
          'عند عثورك على أي غرض، شارك بلاغاً سريعاً وساعد أصحاب المفقودات في الوصول إليه.',
    ),
    _OnboardingPageData(
      icon: Icons.verified_user_rounded,
      accentColor: AppColors.navyPrimary,
      title: 'تواصل بأمان وسرعة',
      description:
          'تواصل مع الطرف الآخر عبر محادثة آمنة وموثوقة دون مشاركة بياناتك الشخصية قبل التأكد.',
    ),
  ];

  bool get _isLastPage => _currentPage == _pages.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToLogin() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  void _handleNextPressed() {
    if (_isLastPage) {
      _navigateToLogin();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;
    final subtitleColor =
        isDark ? AppColors.textLightSecondary : AppColors.textDarkSecondary;
    final inactiveDotColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _navigateToLogin,
                    child: Text(
                      'تخطي',
                      style: textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? AppColors.turquoiseLight
                            : AppColors.turquoiseDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return _OnboardingPageContent(
                        page: page,
                        isDark: isDark,
                        subtitleColor: subtitleColor,
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (index) {
                    final isActive = index == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: isActive ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive
                            ? (isDark
                                ? AppColors.turquoiseLight
                                : AppColors.turquoiseDark)
                            : inactiveDotColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _handleNextPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.turquoiseDark,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(_isLastPage ? 'ابدأ الآن' : 'التالي'),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageContent extends StatelessWidget {
  const _OnboardingPageContent({
    required this.page,
    required this.isDark,
    required this.subtitleColor,
  });

  final _OnboardingPageData page;
  final bool isDark;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final iconColor = isDark && page.accentColor == AppColors.navyPrimary
        ? AppColors.turquoiseLight
        : page.accentColor;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 172,
          height: 172,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor.withValues(alpha: 0.12),
            border: Border.all(
              color: iconColor.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: 0.18),
              ),
              child: Icon(
                page.icon,
                size: 58,
                color: iconColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 36),
        Text(
          page.title,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            page.description,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: subtitleColor,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
}
