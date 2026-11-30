import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/app_card.dart';

/// Arabic RTL profile screen showing user details, a 2-column grid of active
/// reports, and a logout action returning to [AppRoutes.login].
class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  static const List<_ProfileReportItem> _activeReports = [
    _ProfileReportItem(
      title: 'محفظة جلد بنية',
      icon: Icons.account_balance_wallet_rounded,
      isFound: false,
    ),
    _ProfileReportItem(
      title: 'مفاتيح سيارة',
      icon: Icons.vpn_key_rounded,
      isFound: true,
    ),
    _ProfileReportItem(
      title: 'هاتف محمول',
      icon: Icons.smartphone_rounded,
      isFound: false,
    ),
    _ProfileReportItem(
      title: 'شنطة ظهر سوداء',
      icon: Icons.backpack_rounded,
      isFound: true,
    ),
  ];

  void _logout(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;
    final subtitleColor =
        isDark ? AppColors.textLightSecondary : AppColors.textDarkSecondary;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'ملفي الشخصي',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 22,
                          ),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 42,
                                backgroundColor: AppColors.turquoiseDark
                                    .withValues(alpha: 0.16),
                                child: const Icon(
                                  Icons.person_rounded,
                                  size: 46,
                                  color: AppColors.turquoiseDark,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'بسمة مفهوم',
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  '+20 123456789',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: subtitleColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'بلاغاتي النشطة',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.turquoiseDark
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_activeReports.length} بلاغات',
                                style: textTheme.labelMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.turquoiseLight
                                      : AppColors.turquoiseDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.96,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: _activeReports
                              .map(
                                (report) => _ActiveReportGridCard(
                                  report: report,
                                  isDark: isDark,
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _logout(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveReportGridCard extends StatelessWidget {
  const _ActiveReportGridCard({
    required this.report,
    required this.isDark,
  });

  final _ProfileReportItem report;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeTint =
        report.isFound ? AppColors.foundGreen : AppColors.warningAmber;
    final badgeTextColor = report.isFound
        ? (isDark ? AppColors.foundEmeraldText : AppColors.foundGreen)
        : (isDark ? AppColors.lostAmberText : AppColors.warningAmber);
    final statusLabel = report.isFound ? 'تم العثور' : 'قيد البحث';

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.turquoiseDark.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              report.icon,
              size: 28,
              color: isDark
                  ? AppColors.turquoiseLight
                  : AppColors.turquoiseDark,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            report.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeTint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: textTheme.labelMedium?.copyWith(
                color: badgeTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileReportItem {
  const _ProfileReportItem({
    required this.title,
    required this.icon,
    required this.isFound,
  });

  final String title;
  final IconData icon;
  final bool isFound;
}
