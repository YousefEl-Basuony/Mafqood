import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/app_card.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class ItemDetailsScreen extends StatelessWidget {
  const ItemDetailsScreen({
    super.key,
    required this.report,
  });

  final ReportItem report;

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLost = report.type == ReportType.lost;
    final badgeText = isLost ? AppColors.lostAmberText : AppColors.foundEmeraldText;
    final badgeTint = isLost ? AppColors.lostAmberTint : AppColors.foundEmeraldTint;

    final formattedDate =
        '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgTop : AppColors.lightBackground,
      body: Column(
        children: [
          _buildHeroHeader(context, isDark, isArabic),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.title,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 21,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppStrings.categoryLabel(report.category, isArabic)} • ${report.color}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.textLightMuted
                                  : AppColors.textDarkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeTint.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: badgeTint.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        AppStrings.reportTypeLabel(report.type, isArabic),
                        style: TextStyle(
                          color: isDark ? badgeText : badgeTint,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.location_on_outlined,
                        label: AppStrings.tr(
                          isArabic,
                          'الموقع',
                          'Location',
                        ),
                        value: report.location,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.calendar_today_outlined,
                        label: AppStrings.tr(
                          isArabic,
                          'التاريخ',
                          'Date',
                        ),
                        value: formattedDate,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.tr(
                          isArabic,
                          'التفاصيل الكاملة',
                          'Full Description',
                        ),
                        style: const TextStyle(
                          color: AppColors.tealTextIcon,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        report.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          height: 1.55,
                          color: isDark
                              ? AppColors.textLightBody
                              : AppColors.textDarkPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor:
                            AppColors.brandTeal.withValues(alpha: 0.2),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 18,
                              color: AppColors.tealTextIcon,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (report.userName.trim().isEmpty ||
                                      report.userName.trim() == 'مستخدم مفقود')
                                  ? AppStrings.tr(isArabic, 'طالب السلاب', 'Student')
                                  : report.userName,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            AppStrings.statusLabel(report.status, isArabic),
                            style: const TextStyle(
                              color: AppColors.tealTextIcon,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Builder(
                builder: (context) {
                  final currentUid =
                      context.watch<AuthRepository>().currentUser?.uid ?? '';
                  final isOwner = currentUid.isNotEmpty &&
                      report.userId == currentUid;
                  final isResolved = report.status == ReportStatus.found;

                  if (isOwner) {
                    return Row(
                      children: [
                        SizedBox(
                          width: 50,
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: isDark
                                      ? AppColors.cardSurface
                                      : AppColors.lightSurface,
                                  title: Text(
                                    AppStrings.tr(
                                      isArabic,
                                      'حذف البلاغ؟',
                                      'Delete report?',
                                    ),
                                  ),
                                  content: Text(
                                    AppStrings.tr(
                                      isArabic,
                                      'سيتم حذف البلاغ وأي تطابقات ومحادثات مرتبطة به نهائياً.',
                                      'This report and its linked matches and chats will be deleted.',
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: Text(
                                        AppStrings.tr(
                                          isArabic,
                                          'إلغاء',
                                          'Cancel',
                                        ),
                                      ),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, true),
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            AppColors.deleteRoseTint,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: Text(
                                        AppStrings.tr(
                                          isArabic,
                                          'حذف',
                                          'Delete',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true && context.mounted) {
                                await context
                                    .read<MafqoodRepository>()
                                    .deleteReport(report.id);
                                if (context.mounted) Navigator.pop(context);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.deleteRoseTint,
                              side: BorderSide(
                                color: AppColors.deleteRoseTint
                                    .withValues(alpha: 0.6),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.reportItem,
                                  arguments: report,
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                foregroundColor: AppColors.tealTextIcon,
                                side: const BorderSide(
                                  color: AppColors.brandTeal,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.edit_outlined, size: 18),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppStrings.tr(isArabic, 'تعديل', 'Edit'),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: isResolved
                                  ? null
                                  : () async {
                                      await context
                                          .read<MafqoodRepository>()
                                          .updateReportStatus(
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
                                              'الحمد لله! اتقفل البلاغ واتشال من القائمة والتطابقات',
                                              'Marked as found & removed from active feed',
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.darkContrast,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      );
                                      Navigator.pop(context);
                                    },
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                backgroundColor: isResolved
                                    ? AppColors.foundEmeraldTint
                                        .withValues(alpha: 0.2)
                                    : AppColors.foundEmeraldTint,
                                foregroundColor: isResolved
                                    ? AppColors.foundEmeraldText
                                    : AppColors.darkContrast,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isResolved
                                          ? Icons.verified_rounded
                                          : Icons.check_circle_outline_rounded,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppStrings.tr(
                                        isArabic,
                                        isResolved
                                            ? 'الحاجة رجعت خلاص'
                                            : 'تم التسليم',
                                        isResolved ? 'Resolved' : 'Mark Found',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  final peerSuffix = currentUid.isEmpty ? 'guest' : currentUid;
                  return SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.safeChat,
                          arguments: {
                            'chatId': 'chat_${report.id}_$peerSuffix',
                            'peerName': (report.userName.trim().isEmpty ||
                                    report.userName.trim() == 'مستخدم مفقود')
                                ? ''
                                : report.userName,
                            'peerUserId': report.userId,
                            'itemTitle': report.title,
                            'reportId': report.id,
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandTeal,
                        foregroundColor: AppColors.darkContrast,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 20,
                      ),
                      label: Text(
                        AppStrings.tr(
                          isArabic,
                          'تواصل بأمان',
                          'Contact Safely',
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openFullPhoto(BuildContext context, String source, bool isArabic) {
    final isFoundPhoto = report.type == ReportType.found;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: MafqoodNetworkImage(
                  source: source,
                  fit: BoxFit.contain,
                  blurred: isFoundPhoto,
                  blurSigma: 18,
                  fallback: _buildIconBox(),
                ),
              ),
            ),
            if (isFoundPhoto)
              Positioned(
                bottom: 14,
                left: 14,
                right: 14,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.blur_on_rounded,
                          color: AppColors.tealTextIcon,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppStrings.tr(
                              isArabic,
                              'الصورة مموهة لحماية الحاجة.. اتكلم في الشات للتأكيد',
                              'Blurred for safety • Verify details in chat',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                onPressed: () => Navigator.pop(ctx),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context, bool isDark, bool isArabic) {
    final hasImage = report.imageUrl != null && report.imageUrl!.isNotEmpty;
    final isFoundPhoto = report.type == ReportType.found;
    return Container(
      height: 270,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _heroGradient(report.category),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            GestureDetector(
              onTap: () => _openFullPhoto(context, report.imageUrl!, isArabic),
              child: MafqoodNetworkImage(
                source: report.imageUrl!,
                fit: BoxFit.cover,
                blurred: isFoundPhoto,
                blurSigma: 16,
                fallback: Center(child: _buildIconBox()),
              ),
            )
          else
            SafeArea(
              bottom: false,
              child: Center(child: _buildIconBox()),
            ),
          if (hasImage)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.42),
                    ],
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 16,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (hasImage && isFoundPhoto)
                  Positioned(
                    bottom: 12,
                    left: 14,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.blur_on_rounded,
                              color: AppColors.tealTextIcon,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'صورة مموهة',
                                'Blurred',
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (hasImage)
                  Positioned(
                    bottom: 12,
                    right: 14,
                    child: GestureDetector(
                      onTap: () =>
                          _openFullPhoto(context, report.imageUrl!, isArabic),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.zoom_out_map_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'اضغط لتكبير الصورة',
                                'Tap to zoom',
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconBox() {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Icon(
        _categoryIcon(report.category),
        size: 46,
        color: Colors.white,
      ),
    );
  }

  List<Color> _heroGradient(ItemCategory category) {
    switch (category) {
      case ItemCategory.wallet:
        return const [Color(0xFF5C3A24), Color(0xFF19363F)];
      case ItemCategory.phone:
        return const [Color(0xFF173B48), Color(0xFF1E5E59)];
      case ItemCategory.keys:
        return const [Color(0xFF1E3250), Color(0xFF1D4D57)];
      case ItemCategory.bag:
        return const [Color(0xFF263348), Color(0xFF1B454B)];
      case ItemCategory.cards:
        return const [Color(0xFF2B3A55), Color(0xFF1E5E59)];
      case ItemCategory.other:
        return const [Color(0xFF1E293B), Color(0xFF1E5E59)];
    }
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

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.tealTextIcon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textLightMuted
                        : AppColors.textDarkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}