import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/localization/app_strings.dart';
import '../core/models/report_item.dart';
import '../core/theme/app_colors.dart';
import '../data/local/app_settings_manager.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/mafqood_repository.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/app_card.dart';
import '../ui/widgets/app_screen_container.dart';
import '../ui/widgets/mafqood_network_image.dart';

/// Production-grade, adaptive profile screen connected to [AuthRepository]
/// and [MafqoodRepository], with quick access to Admin Dashboard & Settings.
class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  void _logout(BuildContext context) async {
    await context.read<AuthRepository>().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsManager>();
    final isArabic = settings.isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthRepository>();
    final repo = context.watch<MafqoodRepository>();
    final user = auth.currentUser;

    final titleColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final subtitleColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;

    return AppScreenContainer(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: titleColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'ملفي الشخصي', 'My Profile'),
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: Icon(
              Icons.notifications_none_rounded,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
          ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإعدادات', 'Settings'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
          ),
        ],
      ),
      child: StreamBuilder<List<ReportItem>>(
        stream: repo.watchReports(),
        builder: (context, snapshot) {
          final allReports = snapshot.data ?? [];
          final myReports = user == null
              ? allReports
              : allReports.where((r) => r.userId == user.uid).toList();
          final resolvedCount =
              myReports.where((r) => r.status == ReportStatus.found).length;
          final activeCount = myReports.length - resolvedCount;

          return ListView(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, val, child) => Opacity(
                  opacity: val,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - val)),
                    child: child,
                  ),
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.brandTeal,
                                width: 1.8,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 30,
                              backgroundColor:
                                  AppColors.brandTeal.withValues(alpha: 0.16),
                              child: const Icon(
                                Icons.person_rounded,
                                size: 32,
                                color: AppColors.tealTextIcon,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        user?.name ??
                                            AppStrings.tr(
                                              isArabic,
                                              'يوسف محمد البسيوني',
                                              'Mafqood User',
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: titleColor,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    if (user?.isAdmin == true)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.brandTeal
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          AppStrings.tr(
                                            isArabic,
                                            'أدمن',
                                            'Admin',
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.tealTextIcon,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  user?.email ?? 'yousef@mafqood.app',
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user?.phone ?? '01012345678',
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12,
                                  ),
                                ),
                                if (user?.department.isNotEmpty == true) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    user!.department,
                                    style: const TextStyle(
                                      color: AppColors.tealTextIcon,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        height: 1,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'بلاغاتي',
                                'My Reports',
                              ),
                              value: '${myReports.length}',
                              color: AppColors.tealTextIcon,
                            ),
                          ),
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'قيد البحث',
                                'Active',
                              ),
                              value: '$activeCount',
                              color: AppColors.lostAmberTint,
                            ),
                          ),
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'تم العثور',
                                'Resolved',
                              ),
                              value: '$resolvedCount',
                              color: AppColors.foundEmeraldTint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (user?.isAdmin == true) ...[
                AppCard(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.adminDashboard),
                  borderColor: AppColors.brandTeal.withValues(alpha: 0.45),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.brandTeal.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_outlined,
                          color: AppColors.tealTextIcon,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'لوحة تحكم الإدارة',
                                'Admin Dashboard',
                              ),
                              style: TextStyle(
                                color: titleColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'مراجعة البلاغات المعلقة والموافقة عليها',
                                'Review and approve pending reports',
                              ),
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: subtitleColor),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr(isArabic, 'بلاغاتي النشطة', 'My Reports'),
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.reportItem),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      AppStrings.tr(isArabic, 'بلاغ جديد', 'New Report'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (myReports.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    AppStrings.tr(
                      isArabic,
                      'لا توجد بلاغات مسجلة باسمك حالياً.',
                      'No reports submitted under your account yet.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: subtitleColor),
                  ),
                )
              else
                ...myReports.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final report = entry.value;
                  final resolved = report.status == ReportStatus.found;
                  final badgeTint = resolved
                      ? AppColors.foundEmeraldTint
                      : AppColors.lostAmberTint;
                  final delay = (idx * 55).clamp(0, 220);

                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 260 + delay),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, child) => Opacity(
                      opacity: val,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - val)),
                        child: child,
                      ),
                    ),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.itemDetails,
                        arguments: report,
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.brandTeal.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: report.imageUrl != null &&
                                      report.imageUrl!.isNotEmpty
                                  ? MafqoodNetworkImage(
                                      source: report.imageUrl!,
                                      fit: BoxFit.cover,
                                      fallback: Icon(
                                        _categoryIcon(report.category),
                                        color: AppColors.tealTextIcon,
                                        size: 22,
                                      ),
                                    )
                                  : Icon(
                                      _categoryIcon(report.category),
                                      color: AppColors.tealTextIcon,
                                      size: 22,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  report.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: AppStrings.tr(isArabic, 'تعديل', 'Edit'),
                            onPressed: () => Navigator.of(context).pushNamed(
                              AppRoutes.reportItem,
                              arguments: report,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.tealTextIcon,
                              size: 20,
                            ),
                          ),
                          if (!resolved)
                            IconButton(
                              tooltip: AppStrings.tr(
                                isArabic,
                                'تحديد كـ تم العثور',
                                'Mark as found',
                              ),
                              onPressed: () async {
                                await repo.updateReportStatus(
                                  report.id,
                                  ReportStatus.found,
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.brandTeal,
                                    content: Text(
                                      AppStrings.tr(
                                        isArabic,
                                        'تم تحديث حالة البلاغ إلى تم العثور!',
                                        'Report marked as found!',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.darkContrast,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.foundEmeraldText,
                                size: 22,
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeTint.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              AppStrings.statusLabel(report.status, isArabic),
                              style: TextStyle(
                                color: badgeTint,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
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
                label: Text(
                  AppStrings.tr(isArabic, 'تسجيل الخروج', 'Sign Out'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _categoryIcon(ItemCategory category) {
    switch (category) {
      case ItemCategory.wallet:
        return Icons.account_balance_wallet_outlined;
      case ItemCategory.phone:
        return Icons.smartphone_outlined;
      case ItemCategory.keys:
        return Icons.vpn_key_outlined;
      case ItemCategory.bag:
        return Icons.backpack_outlined;
      case ItemCategory.cards:
        return Icons.credit_card_outlined;
      case ItemCategory.other:
        return Icons.inventory_2_outlined;
    }
  }
}

class _ProfileMiniStat extends StatelessWidget {
  const _ProfileMiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: isDark
                ? AppColors.textLightMuted
                : AppColors.textDarkSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
