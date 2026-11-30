/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: AdminDashboardScreen — لوحة إدارة بألوان Mafqood الرسمية.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/mafqood_repository.dart';
import 'widgets/smart_ui_kit.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textLightHeading,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'لوحة الإدارة', 'Admin Dashboard'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightHeading,
          ),
        ),
      ),
      body: MafqoodScreenBackdrop(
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
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: AppStrings.tr(isArabic, 'النشطة', 'Active'),
                        value: activeCount,
                        color: AppColors.tealTextIcon,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: AppStrings.tr(isArabic, 'المكتملة', 'Resolved'),
                        value: resolvedCount,
                        color: AppColors.foundEmeraldText,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: AppStrings.tr(isArabic, 'المعلقة', 'Pending'),
                        value: pending.length,
                        color: AppColors.lostAmberText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.tr(
                        isArabic,
                        'بلاغات بانتظار المراجعة',
                        'Pending Review',
                      ),
                      style: const TextStyle(
                        color: AppColors.textLightHeading,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${pending.length}',
                      style: const TextStyle(
                        color: AppColors.textLightMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (pending.isEmpty)
                  MafqoodSurfaceCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 38,
                          color: AppColors.foundEmeraldText,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.tr(
                            isArabic,
                            'لا توجد بلاغات معلقة حالياً.',
                            'No pending reports right now.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textLightMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...pending.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final report = entry.value;
                    return SmoothListEntry(
                      index: idx,
                      child: MafqoodSurfaceCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.lostAmberTint
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    AppStrings.reportTypeLabel(
                                      report.type,
                                      isArabic,
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.lostAmberText,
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
                                      color: AppColors.textLightMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report.title,
                              style: const TextStyle(
                                color: AppColors.textLightHeading,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              report.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textLightLabel,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: AppColors.tealTextIcon,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    report.location,
                                    style: const TextStyle(
                                      color: AppColors.textLightMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.approvedStart,
                                          AppColors.approvedEnd,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: ElevatedButton(
                                      onPressed: () async {
                                        await repo.approveReport(report.id);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            backgroundColor:
                                                AppColors.unreadCardSurface,
                                            content: Text(
                                              AppStrings.tr(
                                                isArabic,
                                                'تمت الموافقة على البلاغ',
                                                'Report approved',
                                              ),
                                              style: const TextStyle(
                                                color:
                                                    AppColors.textLightHeading,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        foregroundColor: AppColors.darkContrast,
                                        minimumSize: const Size(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: Text(
                                        AppStrings.tr(
                                          isArabic,
                                          'موافقة',
                                          'Approve',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        repo.deleteReport(report.id),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.deleteRoseText,
                                      backgroundColor: AppColors.deleteRoseTint
                                          .withValues(alpha: 0.10),
                                      side: BorderSide(
                                        color: AppColors.deleteRoseTint
                                            .withValues(alpha: 0.45),
                                      ),
                                      minimumSize: const Size(0, 40),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      AppStrings.tr(isArabic, 'حذف', 'Delete'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MafqoodSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.textLightHeading,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textLightMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
