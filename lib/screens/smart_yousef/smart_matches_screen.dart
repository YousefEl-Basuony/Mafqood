/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: SmartMatchesScreen — التطابقات الذكية بألوان Mafqood الرسمية.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/match_result.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/mafqood_network_image.dart';
import 'widgets/smart_ui_kit.dart';

class SmartMatchesScreen extends StatefulWidget {
  const SmartMatchesScreen({super.key});

  @override
  State<SmartMatchesScreen> createState() => _SmartMatchesScreenState();
}

class _SmartMatchesScreenState extends State<SmartMatchesScreen> {
  bool _showRequestsOnly = false;
  bool _recomputing = false;

  void _showSnack(BuildContext context, String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.unreadCardSurface,
        content: Text(
          text,
          style: const TextStyle(color: AppColors.textLightHeading),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<MafqoodRepository>().recomputeMatches().catchError((_) {});
      }
    });
  }

  Future<void> _recomputeMatches() async {
    if (_recomputing) return;
    setState(() => _recomputing = true);
    final isArabic = context.read<AppSettingsManager>().isArabic;
    try {
      await context.read<MafqoodRepository>().recomputeMatches();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.unreadCardSurface,
          content: Text(
            AppStrings.tr(
              isArabic,
              'تم فحص التطابقات وتحديث القائمة',
              'Smart matches refreshed',
            ),
            style: const TextStyle(color: AppColors.textLightHeading),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _recomputing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUid = context.watch<AuthRepository>().currentUser?.uid ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final accentIcon =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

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
          AppStrings.tr(isArabic, 'التطابقات', 'Matches'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: headingColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'تحديث التطابقات', 'Scan Matches'),
            onPressed: _recomputing ? null : _recomputeMatches,
            icon: _recomputing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentIcon,
                    ),
                  )
                : Icon(
                    Icons.sync_rounded,
                    color: accentIcon,
                  ),
          ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: Icon(
              Icons.notifications_outlined,
              color: accentIcon,
            ),
          ),
        ],
      ),
      body: MafqoodScreenBackdrop(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                height: 42,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.elevatedContainer
                      : AppColors.lightSurfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Stack(
                  children: [
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: _showRequestsOnly
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.brandTeal,
                                AppColors.brandCyanTeal,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _showRequestsOnly = false),
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'تطابقات مقترحة',
                                  'Suggested',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: !_showRequestsOnly
                                      ? AppColors.darkContrast
                                      : mutedColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _showRequestsOnly = true),
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'طلبات الاستلام',
                                  'Claim Requests',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: _showRequestsOnly
                                      ? AppColors.darkContrast
                                      : mutedColor,
                                ),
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
            Expanded(
              child: StreamBuilder<List<ReportItem>>(
                stream: repo.watchReports(),
                builder: (context, reportSnap) {
                  final reportsById = {
                    for (final r in (reportSnap.data ?? <ReportItem>[])) r.id: r,
                  };

                  return StreamBuilder<List<MatchResult>>(
                    stream: repo.watchMatches(),
                    builder: (context, matchSnap) {
                      final hasReportsSnapshot = reportSnap.hasData;
                      final activeMatches = (matchSnap.data ?? []).where((m) {
                        if (!hasReportsSnapshot) return true;
                        final lost = reportsById[m.lostReportId];
                        final found = reportsById[m.foundReportId];
                        if (lost == null || found == null) return false;
                        if (!lost.isApproved || !found.isApproved) return false;
                        if (lost.status == ReportStatus.found ||
                            found.status == ReportStatus.found ||
                            lost.status == ReportStatus.rejected ||
                            found.status == ReportStatus.rejected) {
                          return false;
                        }
                        return true;
                      }).toList();
                      final filtered = _showRequestsOnly
                          ? activeMatches
                              .where((m) => m.status == MatchStatus.claimRequested)
                              .toList()
                          : activeMatches;

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: MafqoodSurfaceCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.search_off_rounded,
                                    size: 40,
                                    color: AppColors.textLightMuted,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    AppStrings.tr(
                                      isArabic,
                                      'لسه مفيش تطابق.. أول ما نلاقي حاجة هنبعتلك فوراً',
                                      'No matches yet.. we will notify you right away when we find one',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: mutedColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    onPressed: _recomputing ? null : _recomputeMatches,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.brandTeal,
                                      foregroundColor: AppColors.darkContrast,
                                    ),
                                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                                    label: Text(
                                      AppStrings.tr(
                                        isArabic,
                                        'ابحث عن تطابقات الآن',
                                        'Scan for Matches',
                                      ),
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final match = filtered[index];
                          final lostReport = reportsById[match.lostReportId];
                          final foundReport = reportsById[match.foundReportId];
                          final hasFoundImage =
                              foundReport?.imageUrl != null &&
                              foundReport!.imageUrl!.isNotEmpty &&
                              foundReport.shouldBlurPhoto;
                          final imageUrl =
                              foundReport?.imageUrl ?? lostReport?.imageUrl;
                          final location =
                              foundReport?.location ?? lostReport?.location ?? '';
                          final peerId = match.lostUserId == currentUid
                              ? match.foundUserId
                              : match.lostUserId;
                          final rawName = match.lostUserId == currentUid
                              ? (foundReport?.userName ?? '')
                              : (lostReport?.userName ?? '');
                          final peerName = (rawName.trim().isNotEmpty &&
                                  rawName.trim() != 'مستخدم مفقود')
                              ? rawName.trim()
                              : (match.lostUserId == currentUid
                                  ? AppStrings.tr(isArabic, 'الواجد', 'Finder')
                                  : AppStrings.tr(isArabic, 'المالك', 'Owner'));

                          final isFoundOwner =
                              currentUid.isNotEmpty &&
                              currentUid == match.foundUserId;
                          final isLostOwner =
                              currentUid.isNotEmpty &&
                              currentUid == match.lostUserId &&
                              !isFoundOwner;

                          return SmoothListEntry(
                            index: index,
                            child: _MatchItemCard(
                              match: match,
                              imageUrl: imageUrl,
                              isFoundImage: hasFoundImage,
                              location: location,
                              isArabic: isArabic,
                              isLostOwner: isLostOwner,
                              isFoundOwner: isFoundOwner,
                              onRequestClaim: () async {
                                await repo.requestMatchClaim(match.id);
                                if (!context.mounted) return;
                                _showSnack(
                                  context,
                                  AppStrings.tr(
                                    isArabic,
                                    'تم إرسال طلب الاستلام للواجد.. اتكلم معاه في الشات للتأكيد',
                                    'Claim request sent! Message the finder to confirm.',
                                  ),
                                );
                              },
                              onRejectClaim: () async {
                                await repo.rejectMatchClaim(match.id);
                                if (!context.mounted) return;
                                _showSnack(
                                  context,
                                  AppStrings.tr(
                                    isArabic,
                                    'تم رفض طلب الاستلام',
                                    'Claim request declined',
                                  ),
                                );
                              },
                              onConfirm: () async {
                                await repo.confirmMatch(match.id);
                                if (!context.mounted) return;
                                _showSnack(
                                  context,
                                  AppStrings.tr(
                                    isArabic,
                                    'تم تأكيد التسليم بنجاح!',
                                    'Handover confirmed!',
                                  ),
                                );
                              },
                              onMessage: () {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.safeChat,
                                  arguments: {
                                    'chatId':
                                        '${match.lostReportId}_${match.foundReportId}',
                                    'peerName': peerName,
                                    'peerUserId': peerId,
                                    'itemTitle': match.lostItemTitle,
                                  },
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchItemCard extends StatelessWidget {
  const _MatchItemCard({
    required this.match,
    required this.imageUrl,
    required this.isFoundImage,
    required this.location,
    required this.isArabic,
    required this.isLostOwner,
    required this.isFoundOwner,
    required this.onRequestClaim,
    required this.onRejectClaim,
    required this.onConfirm,
    required this.onMessage,
  });

  final MatchResult match;
  final String? imageUrl;
  final bool isFoundImage;
  final String location;
  final bool isArabic;
  final bool isLostOwner;
  final bool isFoundOwner;
  final VoidCallback onRequestClaim;
  final VoidCallback onRejectClaim;
  final VoidCallback onConfirm;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final isClaimRequested = match.status == MatchStatus.claimRequested;
    final isConfirmed = match.status == MatchStatus.confirmed;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final subLabelColor =
        isDark ? AppColors.textLightLabel : AppColors.textDarkSecondary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return MafqoodSurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      borderColor: isClaimRequested
          ? AppColors.brandTeal.withValues(alpha: 0.65)
          : (isConfirmed
              ? AppColors.foundEmeraldTint.withValues(alpha: 0.45)
              : borderCol),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isClaimRequested && (isFoundOwner || isLostOwner)) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: (isFoundOwner
                        ? AppColors.brandTeal
                        : AppColors.lostAmberTint)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (isFoundOwner
                          ? AppColors.brandTeal
                          : AppColors.lostAmberTint)
                      .withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isFoundOwner
                        ? Icons.mark_email_unread_outlined
                        : Icons.hourglass_top_rounded,
                    size: 16,
                    color: isFoundOwner
                        ? AppColors.tealTextIcon
                        : AppColors.lostAmberText,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      isFoundOwner
                          ? AppStrings.tr(
                              isArabic,
                              'وصلك طلب استلام من صاحب البلاغ — اتأكد في الشات واقبل التسليم',
                              'Owner sent a claim request — verify in chat and accept handover',
                            )
                          : AppStrings.tr(
                              isArabic,
                              'طلب الاستلام اتبعت — مستني موافقة اللي لاقى الحاجة',
                              'Claim request sent — awaiting finder approval',
                            ),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isFoundOwner
                            ? AppColors.tealTextIcon
                            : (isDark
                                ? AppColors.lostAmberText
                                : AppColors.lostAmberTint),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF24344D), Color(0xFF245B5B)],
                    ),
                  ),
                  child: imageUrl != null && imageUrl!.isNotEmpty
                      ? MafqoodNetworkImage(
                          source: imageUrl!,
                          fit: BoxFit.cover,
                          blurred: isFoundImage,
                          blurSigma: 9,
                          fallback: const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.textLightLabel,
                            size: 28,
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.textLightLabel,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.lostItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: headingColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      match.foundItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subLabelColor,
                        fontSize: 12.5,
                      ),
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: isDark
                                ? AppColors.tealTextIcon
                                : AppColors.brandCyanTeal,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              MatchScoreBadge(percentage: match.matchPercentage),
            ],
          ),
          if (match.matchedAttributes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: match.matchedAttributes
                  .map(
                    (attr) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.matchBadgeTint.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        attr,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.matchBadgeText
                              : AppColors.brandCyanTeal,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: borderCol),
          const SizedBox(height: 12),
          _buildActionButtons(isDark, isClaimRequested),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isDark, bool isClaimRequested) {
    final messageButton = OutlinedButton(
      onPressed: onMessage,
      style: OutlinedButton.styleFrom(
        foregroundColor:
            isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
        side: const BorderSide(color: AppColors.brandTeal),
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Text(
        AppStrings.tr(isArabic, 'مراسلة', 'Message'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );

    if (isFoundOwner) {
      if (isClaimRequested) {
        return Row(
          children: [
            Expanded(
              flex: 2,
              child: _buildPrimaryGradientButton(
                label: AppStrings.tr(
                  isArabic,
                  'قبول وتأكيد التسليم',
                  'Accept & Handover',
                ),
                onPressed: onConfirm,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 42,
              height: 42,
              child: OutlinedButton(
                onPressed: onRejectClaim,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: AppColors.deleteRoseText,
                  side: BorderSide(
                    color: AppColors.deleteRoseTint.withValues(alpha: 0.55),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Icon(Icons.close_rounded, size: 18),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: messageButton),
          ],
        );
      }
      return Row(
        children: [
          Expanded(
            child: _buildPrimaryGradientButton(
              label: AppStrings.tr(isArabic, 'مراسلة', 'Message'),
              onPressed: onMessage,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: onConfirm,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.foundEmeraldText,
                side: BorderSide(
                  color: AppColors.foundEmeraldTint.withValues(alpha: 0.6),
                ),
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                AppStrings.tr(isArabic, 'تأكيد التسليم', 'Confirm Handover'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (isLostOwner) {
      return Row(
        children: [
          Expanded(
            child: isClaimRequested
                ? ElevatedButton(
                    onPressed: null,
                    style: ElevatedButton.styleFrom(
                      disabledBackgroundColor:
                          AppColors.lostAmberTint.withValues(alpha: 0.16),
                      disabledForegroundColor: isDark
                          ? AppColors.lostAmberText
                          : AppColors.lostAmberTint,
                      minimumSize: const Size(0, 42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      AppStrings.tr(isArabic, 'بانتظار الواجد ⏳', 'Pending ⏳'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  )
                : _buildPrimaryGradientButton(
                    label: AppStrings.tr(
                      isArabic,
                      'إرسال طلب استلام',
                      'Request Claim',
                    ),
                    onPressed: onRequestClaim,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(child: messageButton),
        ],
      );
    }

    return SizedBox(width: double.infinity, child: messageButton);
  }

  Widget _buildPrimaryGradientButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.approvedStart, AppColors.approvedEnd],
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: AppColors.darkContrast,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
    );
  }
}
