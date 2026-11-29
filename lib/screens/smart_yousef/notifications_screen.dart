/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: NotificationsScreen — مركز الإشعارات المصنف زمنياً بهوية كحلي غامق وتركواز.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_notification.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';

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
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.turquoise,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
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
        child: StreamBuilder<List<AppNotification>>(
          stream: repo.watchNotifications(uid),
          builder: (context, snapshot) {
            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.navySurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: Text(
                    AppStrings.tr(
                      isArabic,
                      'لا توجد إشعارات جديدة حالياً.',
                      'No notifications yet.',
                    ),
                    style: const TextStyle(color: AppColors.textLightSecondary),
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
                  _DateHeader(title: AppStrings.tr(isArabic, 'اليوم', 'Today')),
                  ...today.map(
                    (n) => _NotificationCard(n: n, isArabic: isArabic),
                  ),
                ],
                if (earlier.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DateHeader(
                    title: AppStrings.tr(
                      isArabic,
                      'أمس / سابقاً',
                      'Yesterday / Earlier',
                    ),
                  ),
                  ...earlier.map(
                    (n) => _NotificationCard(n: n, isArabic: isArabic),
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

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.turquoiseLight,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.n, required this.isArabic});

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
      NotificationType.match => Icons.auto_awesome_rounded,
      NotificationType.message => Icons.chat_bubble_outline_rounded,
      NotificationType.reportApproved => Icons.verified_outlined,
      NotificationType.system => Icons.info_outline_rounded,
    };

    return InkWell(
      onTap: () => repo.markNotificationRead(n.id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.navyPrimary.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: n.isRead
                ? AppColors.darkBorder
                : accent.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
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
                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.localizedBody(isArabic),
                    style: const TextStyle(
                      color: AppColors.textLightSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (!n.isRead)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }
}
