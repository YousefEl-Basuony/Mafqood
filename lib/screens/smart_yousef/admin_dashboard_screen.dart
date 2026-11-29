/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: AdminDashboardScreen — لوحة تحكم الإدارة بهوية كحلي غامق وتركواز.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/mafqood_repository.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();

    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      appBar: AppBar(
        backgroundColor: AppColors.navyDeep,
        foregroundColor: AppColors.textLightPrimary,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.admin_panel_settings_outlined,
              color: AppColors.turquoise,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.tr(isArabic, 'مدير النظام', 'Admin Dashboard'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textLightPrimary,
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyDeep, Color(0xFF131F38)],
          ),
        ),
        child: StreamBuilder<List<ReportItem>>(
          stream: repo.watchReports(),
          builder: (context, snapshot) {
            final all = snapshot.data ?? [];
            final activeCount = all
                .where((r) => r.isApproved && r.status != ReportStatus.found)
                .length;
            final resolvedCount =
                all.where((r) => r.status == ReportStatus.found).length;
            final pending = all.where((r) => !r.isApproved).toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  AppStrings.tr(isArabic, 'ملخص البلاغات', 'Reports Overview'),
                  style: const TextStyle(
                    color: AppColors.textLightPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _AdminStatCard(
                        label: AppStrings.tr(isArabic, 'النشطة', 'Active'),
                        value: '$activeCount',
                        icon: Icons.radar_rounded,
                        color: AppColors.turquoise,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AdminStatCard(
                        label: AppStrings.tr(isArabic, 'المكتملة', 'Resolved'),
                        value: '$resolvedCount',
                        icon: Icons.verified_rounded,
                        color: AppColors.foundGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AdminStatCard(
                        label: AppStrings.tr(isArabic, 'المعلقة', 'Pending'),
                        value: '${pending.length}',
                        icon: Icons.hourglass_top_rounded,
                        color: AppColors.warningAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  AppStrings.tr(
                    isArabic,
                    'البلاغات المعلقة التي تحتاج مراجعة',
                    'Pending Reports for Review',
                  ),
                  style: const TextStyle(
                    color: AppColors.textLightPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                if (pending.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.navySurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.darkBorder),
                    ),
                    child: Text(
                      AppStrings.tr(
                        isArabic,
                        'لا توجد بلاغات معلقة للمراجعة حالياً.',
                        'No pending reports to review right now.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textLightSecondary),
                    ),
                  )
                else
                  ...pending.map(
                    (report) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.navyPrimary.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.warningAmber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.warningAmber
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  AppStrings.reportTypeLabel(
                                    report.type,
                                    isArabic,
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.warningAmber,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  report.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textLightSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            report.title,
                            style: const TextStyle(
                              color: AppColors.textLightPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textLightSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.turquoise,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  report.location,
                                  style: const TextStyle(
                                    color: AppColors.textLightSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    await repo.approveReport(report.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppColors.navyCard,
                                        content: Text(
                                          AppStrings.tr(
                                            isArabic,
                                            'تمت الموافقة على البلاغ',
                                            'Report approved',
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.textLightPrimary,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.turquoise,
                                    foregroundColor: AppColors.navyDeep,
                                    minimumSize: const Size(0, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                  label: Text(
                                    AppStrings.tr(isArabic, 'موافقة', 'Approve'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => repo.deleteReport(report.id),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.lostRed,
                                    side: const BorderSide(
                                      color: AppColors.lostRed,
                                    ),
                                    minimumSize: const Size(0, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    AppStrings.tr(isArabic, 'حذف', 'Delete'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.navyPrimary.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textLightSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
