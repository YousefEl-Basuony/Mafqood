/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: NotificationsScreen — مركز إشعارات نظيف ومرتب زمنياً.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_notification.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import 'widgets/smart_ui_kit.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final uid = context.watch<AuthRepository>().currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      appBar: AppBar(
        backgroundColor: AppColors.navyDeep,
        foregroundColor: AppColors.textLightPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightPrimary,
          ),
        ),
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: repo.watchNotifications(uid),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: MafqoodSurfaceCard(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      size: 40,
                      color: AppColors.textLightSecondary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppStrings.tr(
                        isArabic,
                        'لا توجد إشعارات جديدة حالياً.',
                        'No notifications yet.',
                      ),
                      style: const TextStyle(
                        color: AppColors.textLightSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final now = DateTime.now();
          final today =
              items.where((n) => _isSameDay(n.createdAt, now)).toList();
          final earlier =
              items.where((n) => !_isSameDay(n.createdAt, now)).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (today.isNotEmpty) ...[
                _DateLabel(title: AppStrings.tr(isArabic, 'اليوم', 'Today')),
                ...today.asMap().entries.map(
                      (e) => SmoothListEntry(
                        index: e.key,
                        child: _NotificationRow(
                          n: e.value,
                          isArabic: isArabic,
                        ),
                      ),
                    ),
              ],
              if (earlier.isNotEmpty) ...[
                const SizedBox(height: 14),
                _DateLabel(
                  title: AppStrings.tr(
                    isArabic,
                    'أمس / سابقاً',
                    'Yesterday / Earlier',
                  ),
                ),
                ...earlier.asMap().entries.map(
                      (e) => SmoothListEntry(
                        index: e.key + today.length,
                        child: _NotificationRow(
                          n: e.value,
                          isArabic: isArabic,
                        ),
                      ),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateLabel extends StatelessWidget {
  const _DateLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textLightSecondary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.n, required this.isArabic});

  final AppNotification n;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<MafqoodRepository>();
    final accent = switch (n.type) {
      NotificationType.match => AppColors.turquoise,
      NotificationType.message => AppColors.infoBlue,
      NotificationType.reportApproved => AppColors.foundGreen,
      NotificationType.system => AppColors.warningAmber,
    };
    final icon = switch (n.type) {
      NotificationType.match => Icons.compare_arrows_rounded,
      NotificationType.message => Icons.chat_bubble_outline_rounded,
      NotificationType.reportApproved => Icons.check_circle_outline_rounded,
      NotificationType.system => Icons.info_outline_rounded,
    };

    return MafqoodSurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      borderColor: n.isRead
          ? const Color(0xFF283652)
          : accent.withValues(alpha: 0.45),
      onTap: () => repo.markNotificationRead(n.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.localizedTitle(isArabic),
                  style: TextStyle(
                    color: AppColors.textLightPrimary,
                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  n.localizedBody(isArabic),
                  style: const TextStyle(
                    color: AppColors.textLightSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          if (!n.isRead)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}
