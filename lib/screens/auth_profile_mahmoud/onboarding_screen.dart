import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/mafqood_glass_background.dart';

/// Three-page RTL onboarding walkthrough introducing Mafqood's core features
/// with floating icon animations and smooth page transitions.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _floatCtrl;
  int _currentPage = 0;
  bool _ctaPressed = false;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      icon: Icons.add_location_alt_rounded,
      accentColor: AppColors.tealTextIcon,
      title: 'ضاع منك حاجة؟ بلّغ في ثواني',
      description:
          'اكتب مواصفات الحاجة ومكانها وارفع صورتها عشان كل زمايلك في الكلية يشوفوها بسرعة.',
    ),
    _OnboardingPageData(
      icon: Icons.volunteer_activism_rounded,
      accentColor: AppColors.brandTeal,
      title: 'لاقيت حاجة في الكلية؟',
      description:
          'نزّل بلاغ سريع وساعد صاحبها يوصلها ويرجّعها بأمان.',
    ),
    _OnboardingPageData(
      icon: Icons.verified_user_rounded,
      accentColor: AppColors.foundEmeraldText,
      title: 'تواصل بأمان من غير رقمك',
      description:
          'اتكلم مع الطرف التاني جوه شات التطبيق الآمن واتفقوا على التسليم من غير ما تشارك بياناتك.',
    ),
  ];

  bool get _isLastPage => _currentPage == _pages.length - 1;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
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
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.bgBottom,
        body: MafqoodGlassBackground(
          forceDark: true,
          child: SafeArea(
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
                          color: AppColors.tealTextIcon,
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
                          isActive: index == _currentPage,
                          floatAnimation: _floatCtrl,
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.tealTextIcon
                              : AppColors.darkBorder,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 28),
                  AnimatedScale(
                    scale: _ctaPressed ? 0.97 : 1.0,
                    duration: const Duration(milliseconds: 110),
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _ctaPressed = true),
                      onTapUp: (_) => setState(() => _ctaPressed = false),
                      onTapCancel: () => setState(() => _ctaPressed = false),
                      child: ElevatedButton(
                        onPressed: _handleNextPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandTeal,
                          foregroundColor: AppColors.darkContrast,
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.25),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Text(
                            _isLastPage ? 'ابدأ الآن' : 'التالي',
                            key: ValueKey(_isLastPage),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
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
    required this.isActive,
    required this.floatAnimation,
  });

  final _OnboardingPageData page;
  final bool isActive;
  final Animation<double> floatAnimation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedScale(
      scale: isActive ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: isActive ? 1.0 : 0.4,
        duration: const Duration(milliseconds: 300),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: floatAnimation,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -8 * floatAnimation.value),
                child: child,
              ),
              child: Container(
                width: 172,
                height: 172,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cardSurface,
                  border: Border.all(
                    color: page.accentColor.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: page.accentColor.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      page.icon,
                      size: 56,
                      color: page.accentColor,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 36),
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.textLightHeading,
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
                  color: AppColors.textLightMuted,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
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
