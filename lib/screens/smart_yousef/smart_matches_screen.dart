/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: SmartMatchesScreen — واجهة احترافية نظيفة لعرض التطابقات وتأكيدها أو المراسلة.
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
import 'widgets/smart_ui_kit.dart';

class SmartMatchesScreen extends StatefulWidget {
  const SmartMatchesScreen({super.key});

  @override
  State<SmartMatchesScreen> createState() => _SmartMatchesScreenState();
}

class _SmartMatchesScreenState extends State<SmartMatchesScreen> {
  bool _showConfirmedOnly = false;

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUid = context.watch<AuthRepository>().currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      appBar: AppBar(
        backgroundColor: AppColors.navyDeep,
        foregroundColor: AppColors.textLightPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'التطابقات', 'Matches'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: const Icon(
              Icons.notifications_outlined,
              color: AppColors.textLightPrimary,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              height: 42,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.navySurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF283652)),
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: _showConfirmedOnly
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.turquoise,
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
                              setState(() => _showConfirmedOnly = false),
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
                                color: !_showConfirmedOnly
                                    ? AppColors.navyDeep
                                    : AppColors.textLightSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _showConfirmedOnly = true),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Text(
                              AppStrings.tr(
                                isArabic,
                                'تم التأكيد',
                                'Confirmed',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: _showConfirmedOnly
                                    ? AppColors.navyDeep
                                    : AppColors.textLightSecondary,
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
                    final allMatches = matchSnap.data ?? [];
                    final filtered = _showConfirmedOnly
                        ? allMatches
                            .where((m) => m.status == MatchStatus.confirmed)
                            .toList()
                        : allMatches;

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
                                  color: AppColors.textLightSecondary,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  AppStrings.tr(
                                    isArabic,
                                    'لا توجد تطابقات في هذا القسم حالياً',
                                    'No matches in this tab yet',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textLightSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final match = filtered[index];
                        final lostReport = reportsById[match.lostReportId];
                        final foundReport = reportsById[match.foundReportId];
                        final imageUrl =
                            foundReport?.imageUrl ?? lostReport?.imageUrl;
                        final location =
                            foundReport?.location ?? lostReport?.location ?? '';
                        final peerId = match.lostUserId == currentUid
                            ? match.foundUserId
                            : match.lostUserId;
                        final peerName = match.lostUserId == currentUid
                            ? (foundReport?.userName ??
                                AppStrings.tr(isArabic, 'الواجد', 'Finder'))
                            : (lostReport?.userName ??
                                AppStrings.tr(isArabic, 'المالك', 'Owner'));

                        return SmoothListEntry(
                          index: index,
                          child: _MatchItemCard(
                            match: match,
                            imageUrl: imageUrl,
                            location: location,
                            isArabic: isArabic,
                            onConfirm: match.status == MatchStatus.confirmed
                                ? null
                                : () async {
                                    await repo.confirmMatch(match.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppColors.navyCard,
                                        content: Text(
                                          AppStrings.tr(
                                            isArabic,
                                            'تم تأكيد التطابق بنجاح',
                                            'Match confirmed',
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.textLightPrimary,
                                          ),
                                        ),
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
    );
  }
}

class _MatchItemCard extends StatelessWidget {
  const _MatchItemCard({
    required this.match,
    required this.imageUrl,
    required this.location,
    required this.isArabic,
    required this.onConfirm,
    required this.onMessage,
  });

  final MatchResult match;
  final String? imageUrl;
  final String location;
  final bool isArabic;
  final VoidCallback? onConfirm;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final isConfirmed = match.status == MatchStatus.confirmed;

    return MafqoodSurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      borderColor: isConfirmed
          ? AppColors.foundGreen.withValues(alpha: 0.45)
          : const Color(0xFF283652),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 68,
                  height: 68,
                  color: AppColors.navyDeep,
                  child: imageUrl != null && imageUrl!.isNotEmpty
                      ? Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.textLightSecondary,
                            size: 28,
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.textLightSecondary,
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
                      style: const TextStyle(
                        color: AppColors.textLightPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      match.foundItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLightSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppColors.turquoise,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textLightSecondary,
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
                        color: AppColors.navyDeep,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        attr,
                        style: const TextStyle(
                          color: AppColors.textLightSecondary,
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
          const Divider(height: 1, color: Color(0xFF283652)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isConfirmed
                        ? AppColors.foundGreen.withValues(alpha: 0.16)
                        : AppColors.turquoise,
                    foregroundColor: isConfirmed
                        ? AppColors.foundGreen
                        : AppColors.navyDeep,
                    elevation: 0,
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    AppStrings.tr(
                      isArabic,
                      isConfirmed ? 'تم التأكيد' : 'تأكيد التطابق',
                      isConfirmed ? 'Confirmed' : 'Confirm',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onMessage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textLightPrimary,
                    side: const BorderSide(color: Color(0xFF36486B)),
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    AppStrings.tr(isArabic, 'مراسلة', 'Message'),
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
    );
  }
}
