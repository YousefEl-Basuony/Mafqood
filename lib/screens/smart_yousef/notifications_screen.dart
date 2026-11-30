/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: NotificationsScreen — تصميم Production متكامل مع الطابع الزمني النسبي.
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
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
                        size: 44,
                        color: AppColors.tealTextIcon,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.tr(
                          isArabic,
                          'لا توجد إشعارات جديدة حالياً.',
                          'No notifications yet.',
                        ),
                        style: const TextStyle(
                          color: AppColors.textLightMuted,
                          fontWeight: FontWeight.w600,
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (today.isNotEmpty) ...[
                  _DateSectionHeader(
                    title: AppStrings.tr(isArabic, 'اليوم', 'Today'),
                  ),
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
                  _DateSectionHeader(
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

class _DateSectionHeader extends StatelessWidget {
  const _DateSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textLightLabel,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Divider(
              height: 1,
              color: AppColors.darkBorder,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.n, required this.isArabic});

  final AppNotification n;
  final bool isArabic;

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return isArabic ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isArabic ? 'منذ $m دقيقة' : '${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      if (isArabic) {
        return h == 1 ? 'منذ ساعة' : (h == 2 ? 'منذ ساعتين' : 'منذ $h ساعات');
      }
      return '${h}h ago';
    }
    if (diff.inDays == 1) {
      return isArabic ? 'أمس' : 'Yesterday';
    }
    return isArabic ? 'منذ ${diff.inDays} أيام' : '${diff.inDays}d ago';
  }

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
      NotificationType.match => Icons.sync_rounded,
      NotificationType.message => Icons.chat_bubble_outline_rounded,
      NotificationType.reportApproved => Icons.check_circle_outline_rounded,
      NotificationType.system => Icons.error_outline_rounded,
    };

    return MafqoodSurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      backgroundColor:
          n.isRead ? AppColors.cardSurface : AppColors.unreadCardSurface,
      borderColor: n.isRead
          ? AppColors.darkBorder
          : accent.withValues(alpha: 0.42),
      onTap: () => repo.markNotificationRead(n.id),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.30)),
                ),
                child: Icon(icon, color: textAccent, size: 21),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    n.localizedTitle(isArabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textLightHeading,
                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.localizedBody(isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textLightMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!n.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: n.type == NotificationType.reportApproved
                          ? AppColors.foundEmeraldTint
                          : AppColors.mintHighlight,
                      shape: BoxShape.circle,
                    ),
                  )
                else
                  const SizedBox(height: 8),
                const SizedBox(height: 14),
                Text(
                  _relativeTime(n.createdAt),
                  style: const TextStyle(
                    color: AppColors.textLightSubtle,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
