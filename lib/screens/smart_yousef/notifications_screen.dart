/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: NotificationsScreen — مركز إشعارات بألوان Mafqood الرسمية.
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
      backgroundColor: AppColors.bgTop,
      appBar: AppBar(
        backgroundColor: AppColors.bgTop,
        foregroundColor: AppColors.textLightHeading,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightHeading,
          ),
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: StreamBuilder<List<AppNotification>>(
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
                        color: AppColors.textLightMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppStrings.tr(
                          isArabic,
                          'لا توجد إشعارات جديدة حالياً.',
                          'No notifications yet.',
                        ),
                        style: const TextStyle(
                          color: AppColors.textLightMuted,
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
          color: AppColors.textLightLabel,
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
      NotificationType.match => AppColors.matchBadgeTint,
      NotificationType.message => AppColors.tealTextIcon,
      NotificationType.reportApproved => AppColors.foundEmeraldTint,
      NotificationType.system => AppColors.lostAmberTint,
    };
    final textAccent = switch (n.type) {
      NotificationType.match => AppColors.matchBadgeText,
      NotificationType.message => AppColors.tealTextIcon,
      NotificationType.reportApproved => AppColors.foundEmeraldText,
      NotificationType.system => AppColors.lostAmberText,
    };
    final icon = switch (n.type) {
      NotificationType.match => Icons.compare_arrows_rounded,
      NotificationType.message => Icons.chat_bubble_outline_rounded,
      NotificationType.reportApproved => Icons.check_circle_outline_rounded,
      NotificationType.system => Icons.info_outline_rounded,
    };

    return MafqoodSurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      backgroundColor:
          n.isRead ? AppColors.cardSurface : AppColors.unreadCardSurface,
      borderColor:
          n.isRead ? AppColors.darkBorder : accent.withValues(alpha: 0.45),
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
            child: Icon(icon, color: textAccent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.localizedTitle(isArabic),
                  style: TextStyle(
                    color: AppColors.textLightHeading,
                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  n.localizedBody(isArabic),
                  style: const TextStyle(
                    color: AppColors.textLightMuted,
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
              decoration: BoxDecoration(
                color: AppColors.mintHighlight,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
