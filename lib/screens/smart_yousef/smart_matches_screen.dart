/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: SmartMatchesScreen — التطابقات الذكية بهوية كحلي غامق وتركواز متناسقة مع شاشات الفريق.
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
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.turquoise,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.tr(isArabic, 'تطابقات ذكية', 'Smart Matches'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textLightPrimary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.turquoiseLight,
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyDeep, Color(0xFF131F38)],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _FilterPill(
                      label: AppStrings.tr(
                        isArabic,
                        'تطابقات ذكية',
                        'Smart Matches',
                      ),
                      selected: !_showConfirmedOnly,
                      onTap: () => setState(() => _showConfirmedOnly = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FilterPill(
                      label: AppStrings.tr(
                        isArabic,
                        'تم تأكيدها',
                        'Confirmed',
                      ),
                      selected: _showConfirmedOnly,
                      onTap: () => setState(() => _showConfirmedOnly = true),
                    ),
                  ),
                ],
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
                        return _EmptyMatchesState(isArabic: isArabic);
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

                          return _SmartMatchCard(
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
                                            'تم تأكيد التطابق بنجاح!',
                                            'Match confirmed successfully!',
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.turquoise : AppColors.navySurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppColors.turquoise : AppColors.darkBorder,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color:
                selected ? AppColors.navyDeep : AppColors.textLightSecondary,
          ),
        ),
      ),
    );
  }
}

class _SmartMatchCard extends StatelessWidget {
  const _SmartMatchCard({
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

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.navyPrimary.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isConfirmed
              ? AppColors.foundGreen.withValues(alpha: 0.6)
              : AppColors.turquoise.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 86,
                  height: 86,
                  color: AppColors.navySurface,
                  child: imageUrl != null && imageUrl!.isNotEmpty
                      ? Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.turquoiseLight,
                            size: 34,
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.turquoiseLight,
                          size: 34,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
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
                            color: AppColors.turquoise.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.turquoise.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            '${match.matchPercentage}% ${AppStrings.tr(isArabic, "تطابق", "Match")}',
                            style: const TextStyle(
                              color: AppColors.turquoiseLight,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (isConfirmed)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.foundGreen.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              AppStrings.tr(isArabic, 'مؤكد', 'Confirmed'),
                              style: const TextStyle(
                                color: AppColors.foundGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      match.lostItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLightPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      match.foundItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLightSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (location.isNotEmpty) ...[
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
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textLightSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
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
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navySurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.darkBorder),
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isConfirmed
                        ? AppColors.foundGreen.withValues(alpha: 0.25)
                        : AppColors.turquoise,
                    foregroundColor: isConfirmed
                        ? AppColors.foundGreen
                        : AppColors.navyDeep,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    isConfirmed
                        ? Icons.verified_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: Text(
                    AppStrings.tr(
                      isArabic,
                      isConfirmed ? 'تم التأكيد' : 'تأكيد',
                      isConfirmed ? 'Confirmed' : 'Confirm',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMessage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.turquoiseLight,
                    side: const BorderSide(color: AppColors.turquoise),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: Text(
                    AppStrings.tr(isArabic, 'المراسلة', 'Message'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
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

class _EmptyMatchesState extends StatelessWidget {
  const _EmptyMatchesState({required this.isArabic});

  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.navySurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.darkBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.manage_search_rounded,
                size: 46,
                color: AppColors.turquoise,
              ),
              const SizedBox(height: 12),
              Text(
                AppStrings.tr(
                  isArabic,
                  'لا توجد تطابقات في هذا القسم حالياً',
                  'No matches in this section yet',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textLightPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
