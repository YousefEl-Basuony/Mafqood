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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgTop : AppColors.lightBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: headingColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: headingColor,
          ),
        ),
        actions: [
          if (uid.isNotEmpty)
            IconButton(
              tooltip: AppStrings.tr(isArabic, 'حذف الكل', 'Clear All'),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: isDark
                        ? AppColors.cardSurface
                        : AppColors.lightSurface,
                    title: Text(
                      AppStrings.tr(
                        isArabic,
                        'حذف جميع الإشعارات؟',
                        'Clear all notifications?',
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: headingColor,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(
                          AppStrings.tr(isArabic, 'إلغاء', 'Cancel'),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.deleteRoseTint,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          AppStrings.tr(isArabic, 'حذف الكل', 'Clear All'),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  await repo.clearNotifications(uid);
                }
              },
              icon: Icon(
                Icons.delete_sweep_outlined,
                color: mutedColor,
              ),
            ),
        ],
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
                          'كله تمام.. مفيش إشعارات جديدة دلوقتي',
                          'All caught up.. no notifications right now.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedColor,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              color: isDark ? AppColors.textLightLabel : AppColors.textDarkPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Divider(
              height: 1,
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = switch (n.type) {
      NotificationType.match => AppColors.matchBadgeTint,
      NotificationType.message => AppColors.tealTextIcon,
      NotificationType.reportApproved => AppColors.foundEmeraldTint,
      NotificationType.system => AppColors.lostAmberTint,
    };
    final textAccent = switch (n.type) {
      NotificationType.match =>
        isDark ? AppColors.matchBadgeText : AppColors.matchBadgeTint,
      NotificationType.message =>
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
      NotificationType.reportApproved =>
        isDark ? AppColors.foundEmeraldText : AppColors.foundEmeraldTint,
      NotificationType.system =>
        isDark ? AppColors.lostAmberText : AppColors.lostAmberTint,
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
      backgroundColor: n.isRead
          ? (isDark ? AppColors.cardSurface : AppColors.lightSurface)
          : (isDark
              ? AppColors.unreadCardSurface
              : accent.withValues(alpha: 0.08)),
      borderColor: n.isRead
          ? (isDark ? AppColors.darkBorder : AppColors.lightBorder)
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
                      color: isDark
                          ? AppColors.textLightHeading
                          : AppColors.textDarkPrimary,
                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.localizedBody(isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textLightMuted
                          : AppColors.textDarkSecondary,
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!n.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        decoration: BoxDecoration(
                          color: n.type == NotificationType.reportApproved
                              ? AppColors.foundEmeraldTint
                              : AppColors.brandTeal,
                          shape: BoxShape.circle,
                        ),
                      ),
                    InkWell(
                      onTap: () {
                        final uid =
                            context.read<AuthRepository>().currentUser?.uid ??
                                '';
                        repo.deleteNotification(n.id, uid);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: isDark
                              ? AppColors.deleteRoseText
                              : AppColors.deleteRoseTint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _relativeTime(n.createdAt),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textLightSubtle
                        : AppColors.textDarkSecondary,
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
