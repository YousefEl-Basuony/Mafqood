import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_user.dart';
import '../../core/models/chat_message.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/app_card.dart';
import '../../ui/widgets/app_screen_container.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key, this.onNavigateTab});

  final ValueChanged<int>? onNavigateTab;

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  ReportType _selectedType = ReportType.lost;
  String _quickQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repository = context.read<MafqoodRepository>();
    final currentUser = context.watch<AuthRepository>().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScreenContainer(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          _buildHeader(context, isArabic, isDark, repository, currentUser),
          const SizedBox(height: 10),
          _buildSearchBar(context, isArabic, isDark),
          const SizedBox(height: 10),
          _buildQuickActionsStrip(context, isArabic, isDark),
          const SizedBox(height: 10),
          _buildRecentHeader(context, isArabic, isDark),
          const SizedBox(height: 8),
          _buildTypeToggle(isArabic, isDark),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<List<ReportItem>>(
              stream: repository.watchReports(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brandTeal),
                  );
                }

                final allReports = snapshot.data ?? [];
                final filteredReports = allReports.where((item) {
                  if (!item.isApproved) return false;
                  if (item.status == ReportStatus.found) return false;
                  if (item.type != _selectedType) return false;
                  if (_quickQuery.trim().isEmpty) return true;
                  final q = _quickQuery.toLowerCase();
                  return item.title.toLowerCase().contains(q) ||
                      item.description.toLowerCase().contains(q) ||
                      item.location.toLowerCase().contains(q);
                }).toList();

                if (filteredReports.isEmpty) {
                  return RefreshIndicator(
                    color: AppColors.brandTeal,
                    onRefresh: () => repository.refreshData(),
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight,
                          child: _buildEmptyState(context, isArabic),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.brandTeal,
                  onRefresh: () => repository.refreshData(),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    child: ListView.builder(
                      key: ValueKey(_selectedType),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 108),
                      itemCount: filteredReports.length,
                      itemBuilder: (context, index) {
                        final report = filteredReports[index];
                        return _StaggeredFeedCard(
                          index: index,
                          child: _FeedReportCard(
                            report: report,
                            isArabic: isArabic,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.itemDetails,
                              arguments: report,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isArabic,
    bool isDark,
    MafqoodRepository repository,
    AppUser? currentUser,
  ) {
    final currentUid = currentUser?.uid ?? '';
    final fullName = (currentUser?.name ?? '').trim();
    final firstName = fullName.isNotEmpty
        ? fullName.split(RegExp(r'\s+')).first
        : AppStrings.tr(isArabic, 'يا بطل', 'Friend');
    final avatarUrl = currentUser?.avatarUrl;

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            if (widget.onNavigateTab != null) {
              widget.onNavigateTab!(3);
            } else {
              Navigator.pushNamed(context, AppRoutes.myProfile);
            }
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.tealTextIcon.withValues(alpha: 0.7),
                    width: 1.8,
                  ),
                ),
                child: ClipOval(
                  child: MafqoodNetworkImage(
                    source: avatarUrl,
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    fallback: CircleAvatar(
                      backgroundColor: isDark
                          ? AppColors.elevatedContainer
                          : AppColors.lightSurfaceVariant,
                      child: Text(
                        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'م',
                        style: const TextStyle(
                          color: AppColors.tealTextIcon,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.foundEmeraldTint,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.bgBottom : AppColors.lightBackground,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  AppStrings.tr(
                    isArabic,
                    'أهلاً، $firstName 👋',
                    'Hey, $firstName 👋',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16.5,
                  ),
                ),
              ),
              Text(
                AppStrings.tr(
                  isArabic,
                  'نوّرت مفقود.. دوّر على حاجتك بسهولة',
                  'Find & report lost items easily',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.textLightMuted
                      : AppColors.textDarkSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _ThemeModeSwitchButton(
          isDark: isDark,
          onTap: () =>
              context.read<AppSettingsManager>().toggleDarkMode(!isDark),
        ),
        const SizedBox(width: 8),
        StreamBuilder<List<ChatThread>>(
          stream: currentUid.isEmpty
              ? const Stream<List<ChatThread>>.empty()
              : repository.watchChats(currentUid),
          builder: (context, snap) {
            final hasUnread = (snap.data ?? const <ChatThread>[])
                .any((t) => t.unreadCountFor(currentUid) > 0);
            return _HeaderActionButton(
              icon: Icons.chat_bubble_outline_rounded,
              isDark: isDark,
              showDot: hasUnread,
              onTap: () => Navigator.pushNamed(context, AppRoutes.chatsInbox),
            );
          },
        ),
        const SizedBox(width: 8),
        _HeaderActionButton(
          icon: Icons.notifications_none_rounded,
          isDark: isDark,
          showDot: true,
          onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
        ),
      ],
    );
  }

  Widget _buildQuickActionsStrip(
    BuildContext context,
    bool isArabic,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionTile(
              icon: Icons.search_off_rounded,
              label: AppStrings.tr(isArabic, 'ضاع مني', 'Lost Item'),
              accent: AppColors.lostAmberTint,
              isDark: isDark,
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.reportItem,
                arguments: ReportType.lost,
              ),
            ),
          ),
          Expanded(
            child: _QuickActionTile(
              icon: Icons.volunteer_activism_outlined,
              label: AppStrings.tr(isArabic, 'لاقيت حاجة', 'Found Item'),
              accent: AppColors.tealTextIcon,
              isDark: isDark,
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.reportItem,
                arguments: ReportType.found,
              ),
            ),
          ),
          Expanded(
            child: _QuickActionTile(
              icon: Icons.auto_awesome_outlined,
              label: AppStrings.tr(isArabic, 'التطابقات', 'Matches'),
              accent: AppColors.matchBadgeTint,
              isDark: isDark,
              onTap: () {
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(2);
                } else {
                  Navigator.pushNamed(context, AppRoutes.smartMatches);
                }
              },
            ),
          ),
          Expanded(
            child: _QuickActionTile(
              icon: Icons.folder_copy_outlined,
              label: AppStrings.tr(isArabic, 'بلاغاتي', 'My Reports'),
              accent: AppColors.foundEmeraldTint,
              isDark: isDark,
              onTap: () {
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(3);
                } else {
                  Navigator.pushNamed(context, AppRoutes.myProfile);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentHeader(
    BuildContext context,
    bool isArabic,
    bool isDark,
  ) {
    return Row(
      children: [
        Text(
          AppStrings.tr(isArabic, 'أخر حاجه', 'Recent Items'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        const Spacer(),
        InkWell(
          onTap: () {
            if (widget.onNavigateTab != null) {
              widget.onNavigateTab!(1);
            } else {
              Navigator.pushNamed(context, AppRoutes.searchFilter);
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              AppStrings.tr(isArabic, 'كله ›', 'All ›'),
              style: TextStyle(
                color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isArabic, bool isDark) {
    final surfaceColor =
    isDark ? AppColors.elevatedContainer : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(
            Icons.search_rounded,
            color: AppColors.tealTextIcon,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _quickQuery = value),
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: AppStrings.tr(
                  isArabic,
                  'بتدوّر على إيه؟ (موبايل، محفظة، مكان...)',
                  'What are you looking for? (phone, wallet...)',
                ),
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.textLightSubtle
                      : AppColors.textDarkSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          if (_quickQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              color: AppColors.textLightMuted,
              onPressed: () {
                _searchController.clear();
                setState(() => _quickQuery = '');
              },
            ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'بحث متقدم', 'Advanced Filter'),
            icon: Icon(
              Icons.tune_rounded,
              size: 20,
              color: isDark
                  ? AppColors.textLightMuted
                  : AppColors.textDarkSecondary,
            ),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.searchFilter),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeToggle(bool isArabic, bool isDark) {
    final containerBg =
        isDark ? AppColors.cardSurface : AppColors.lightSurfaceVariant;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: AppStrings.tr(isArabic, 'مفقود', 'Lost Items'),
              isSelected: _selectedType == ReportType.lost,
              isDark: isDark,
              activeGradient: const [
                Color(0xFF14B8A6),
                Color(0xFF0D9488),
              ],
              onTap: () => setState(() => _selectedType = ReportType.lost),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: AppStrings.tr(isArabic, 'معثور عليه', 'Found Something'),
              isSelected: _selectedType == ReportType.found,
              isDark: isDark,
              activeGradient: const [
                Color(0xFF2DD4BF),
                Color(0xFF14B8A6),
              ],
              onTap: () => setState(() => _selectedType = ReportType.found),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isArabic) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 84),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: AppColors.tealTextIcon.withValues(alpha: 0.75),
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.tr(
                isArabic,
                'مفيش حاجات هنا دلوقتي.. لو ضاع منك أو لاقيت حاجة بلّغ على طول',
                'Nothing posted here yet.. add a quick report anytime',
              ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textLightMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: isDark ? AppColors.darkButtonBorder : AppColors.lightBorder,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isDark
                  ? AppColors.textLightBody
                  : AppColors.textDarkPrimary,
            ),
            if (showDot)
              Positioned(
                top: 9,
                right: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.tealTextIcon,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.activeGradient,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isDark;
  final List<Color> activeGradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: activeGradient,
                )
              : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isSelected
                ? AppColors.darkContrast
                : (isDark
                    ? AppColors.textLightMuted
                    : AppColors.textDarkSecondary),
          ),
        ),
      ),
    );
  }
}

class _StaggeredFeedCard extends StatelessWidget {
  const _StaggeredFeedCard({
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (index > 5) return child;
    final delay = index * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 240 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, val, inner) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - val)),
          child: inner,
        ),
      ),
      child: child,
    );
  }
}

class _FeedReportCard extends StatelessWidget {
  const _FeedReportCard({
    required this.report,
    required this.isArabic,
    required this.onTap,
  });

  final ReportItem report;
  final bool isArabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLost = report.type == ReportType.lost;
    final badgeText = isLost ? AppColors.lostAmberText : AppColors.foundEmeraldText;
    final badgeTint = isLost ? AppColors.lostAmberTint : AppColors.foundEmeraldTint;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _categoryGradient(report.category),
                ),
              ),
              child: report.imageUrl != null && report.imageUrl!.isNotEmpty
                  ? MafqoodNetworkImage(
                      source: report.imageUrl!,
                      fit: BoxFit.cover,
                      blurred: report.type == ReportType.found,
                      blurSigma: 9,
                      fallback: Icon(
                        _categoryIcon(report.category),
                        size: 32,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _categoryIcon(report.category),
                      size: 32,
                      color: Colors.white,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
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
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  report.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.textLightMuted
                        : AppColors.textDarkSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.tealTextIcon,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.tealTextIcon,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _categoryGradient(ItemCategory category) {
    switch (category) {
      case ItemCategory.wallet:
        return const [Color(0xFF7C4A2D), Color(0xFF2B585E)];
      case ItemCategory.phone:
        return const [Color(0xFF1F4E5F), Color(0xFF2A9D8F)];
      case ItemCategory.keys:
        return const [Color(0xFF2C4268), Color(0xFF2D6A74)];
      case ItemCategory.bag:
        return const [Color(0xFF334155), Color(0xFF265C63)];
      case ItemCategory.cards:
        return const [Color(0xFF3B4D6B), Color(0xFF2A9D8F)];
      case ItemCategory.other:
        return const [Color(0xFF263348), Color(0xFF2A9D8F)];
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


class _ThemeModeSwitchButton extends StatelessWidget {
  const _ThemeModeSwitchButton({
    required this.isDark,
    required this.onTap,
  });

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = !isDark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: isLight
              ? AppColors.lostAmberTint.withValues(alpha: 0.14)
              : AppColors.elevatedContainer,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: isLight
                ? AppColors.lostAmberTint.withValues(alpha: 0.5)
                : AppColors.darkButtonBorder,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, anim) => RotationTransition(
            turns: Tween(begin: 0.75, end: 1.0).animate(anim),
            child: ScaleTransition(scale: anim, child: child),
          ),
          child: Icon(
            isLight ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            key: ValueKey(isLight),
            size: 20,
            color: isLight ? AppColors.lostAmberTint : AppColors.tealTextIcon,
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatefulWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_QuickActionTile> createState() => _QuickActionTileState();
}

class _QuickActionTileState extends State<_QuickActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.93 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.isDark
                        ? [
                            widget.accent.withValues(alpha: 0.20),
                            AppColors.elevatedContainer,
                          ]
                        : [
                            widget.accent.withValues(alpha: 0.18),
                            widget.accent.withValues(alpha: 0.08),
                          ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.isDark
                        ? widget.accent.withValues(alpha: 0.35)
                        : widget.accent.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.accent,
                  size: 20,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: widget.isDark
                      ? AppColors.textLightHeading
                      : AppColors.textDarkPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
