import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/mafqood_glass_background.dart';

/// Arabic RTL profile screen showing animated user card, interactive 2-column
/// grid of active reports, and a logout action returning to [AppRoutes.login].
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
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.bgBottom,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textLightHeading,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          title: Text(
            'ملفي الشخصي',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textLightHeading,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'الإعدادات',
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.settings),
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.tealTextIcon,
              ),
            ),
          ],
        ),
        body: MafqoodGlassBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            builder: (context, val, child) => Opacity(
                              opacity: val,
                              child: Transform.scale(
                                scale: 0.94 + (0.06 * val),
                                child: child,
                              ),
                            ),
                            child: MafqoodGlassPanel(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 22,
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.tealTextIcon
                                            .withValues(alpha: 0.6),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: CircleAvatar(
                                      radius: 38,
                                      backgroundColor: AppColors.brandTeal
                                          .withValues(alpha: 0.16),
                                      child: const Icon(
                                        Icons.person_rounded,
                                        size: 42,
                                        color: AppColors.tealTextIcon,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'بسمة مفهوم',
                                    style: textTheme.titleLarge?.copyWith(
                                      color: AppColors.textLightHeading,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      '+20 123456789',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textLightMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'بلاغاتي النشطة',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.textLightHeading,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.brandTeal
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${_activeReports.length} بلاغات',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.tealTextIcon,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          GridView.builder(
                            itemCount: _activeReports.length,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.96,
                            ),
                            itemBuilder: (context, index) {
                              final delay = (index * 70).clamp(0, 280);
                              return TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: Duration(milliseconds: 320 + delay),
                                curve: Curves.easeOutCubic,
                                builder: (context, val, child) => Opacity(
                                  opacity: val,
                                  child: Transform.translate(
                                    offset: Offset(0, 16 * (1 - val)),
                                    child: child,
                                  ),
                                ),
                                child: _ActiveReportGridCard(
                                  report: _activeReports[index],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.deleteRoseText,
                      backgroundColor:
                          AppColors.deleteRoseTint.withValues(alpha: 0.10),
                      side: BorderSide(
                        color: AppColors.deleteRoseTint.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveReportGridCard extends StatefulWidget {
  const _ActiveReportGridCard({required this.report});

  final _ProfileReportItem report;

  @override
  State<_ActiveReportGridCard> createState() => _ActiveReportGridCardState();
}

class _ActiveReportGridCardState extends State<_ActiveReportGridCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final report = widget.report;
    final badgeTint =
        report.isFound ? AppColors.foundEmeraldTint : AppColors.lostAmberTint;
    final badgeTextColor =
        report.isFound ? AppColors.foundEmeraldText : AppColors.lostAmberText;
    final statusLabel = report.isFound ? 'تم العثور' : 'قيد البحث';

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 110),
      child: Material(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {},
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.darkBorder),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.brandTeal.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    report.icon,
                    size: 26,
                    color: AppColors.tealTextIcon,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  report.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textLightHeading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
          ),
        ),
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
