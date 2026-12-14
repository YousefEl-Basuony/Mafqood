import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/app_card.dart';
import '../../ui/widgets/app_screen_container.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({super.key});

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  ItemCategory? _selectedCategory; // null = All
  ReportType? _selectedType; // null = All

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repository = context.read<MafqoodRepository>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.canPop(context);

    return AppScreenContainer(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (canPop) ...[
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.elevatedContainer
                          : AppColors.lightSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: isDark
                          ? AppColors.textLightBody
                          : AppColors.textDarkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  AppStrings.tr(
                    isArabic,
                    'البحث والتصفية • Search',
                    'Search & Filter • البحث',
                  ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
              ),
              if (_selectedCategory != null ||
                  _selectedType != null ||
                  _query.isNotEmpty)
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                      _selectedCategory = null;
                      _selectedType = null;
                    });
                  },
                  child: Text(
                    AppStrings.tr(isArabic, 'إعادة ضبط', 'Reset'),
                    style: const TextStyle(
                      color: AppColors.tealTextIcon,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSearchField(context, isArabic, isDark),
          const SizedBox(height: 12),
          _buildCategoryChips(isArabic, isDark),
          const SizedBox(height: 10),
          _buildTypeChips(isArabic, isDark),
          const SizedBox(height: 14),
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

                final reports = (snapshot.data ?? []).where((item) {
                  if (!item.isApproved) return false;
                  if (item.status == ReportStatus.found) return false;
                  if (_selectedCategory != null &&
                      item.category != _selectedCategory) {
                    return false;
                  }
                  if (_selectedType != null && item.type != _selectedType) {
                    return false;
                  }
                  if (_query.trim().isEmpty) return true;
                  final q = _query.toLowerCase();
                  return item.title.toLowerCase().contains(q) ||
                      item.description.toLowerCase().contains(q) ||
                      item.location.toLowerCase().contains(q) ||
                      item.color.toLowerCase().contains(q);
                }).toList();

                if (reports.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 52,
                          color: AppColors.tealTextIcon.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          AppStrings.tr(
                            isArabic,
                            'لا توجد نتائج مطابقة لبحثك',
                            'No results match your search',
                          ),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 108),
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    final delay = (index * 55).clamp(0, 260);
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 260 + delay),
                      curve: Curves.easeOutCubic,
                      builder: (context, val, child) => Opacity(
                        opacity: val,
                        child: Transform.translate(
                          offset: Offset(0, 14 * (1 - val)),
                          child: child,
                        ),
                      ),
                      child: _SearchResultCard(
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context, bool isArabic, bool isDark) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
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
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: AppStrings.tr(
                  isArabic,
                  'ابحث بالاسم، المدينة، أو كلمة مفتاحية...',
                  'Search by item, city, or keyword...',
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
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(bool isArabic, bool isDark) {
    final items = <ItemCategory?>[null, ...ItemCategory.values];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = items[index];
          final selected = _selectedCategory == cat;
          final label = cat == null
              ? AppStrings.tr(isArabic, 'الكل', 'All')
              : AppStrings.categoryLabel(cat, isArabic);

          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.brandTeal
                    : (isDark
                    ? AppColors.elevatedContainer
                    : AppColors.lightSurface),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? AppColors.brandTeal
                      : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.darkContrast
                      : (isDark
                      ? AppColors.textLightLabel
                      : AppColors.textDarkSecondary),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTypeChips(bool isArabic, bool isDark) {
    final types = <ReportType?>[null, ReportType.lost, ReportType.found];
    return Row(
      children: types.map((t) {
        final selected = _selectedType == t;
        final text = t == null
            ? AppStrings.tr(isArabic, 'جميع الحالات', 'All Types')
            : AppStrings.reportTypeLabel(t, isArabic);
        return Padding(
          padding: const EdgeInsets.only(left: 8, right: 4),
          child: ChoiceChip(
            label: Text(text),
            selected: selected,
            selectedColor: AppColors.brandTeal.withValues(alpha: 0.25),
            backgroundColor:
            isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected
                  ? AppColors.tealTextIcon
                  : (isDark
                  ? AppColors.textLightMuted
                  : AppColors.textDarkSecondary),
            ),
            side: BorderSide(
              color: selected
                  ? AppColors.brandTeal
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
            onSelected: (_) => setState(() => _selectedType = t),
          ),
        );
      }).toList(),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({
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
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF263348), Color(0xFF2A9D8F)],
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
                        size: 30,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _categoryIcon(report.category),
                      size: 30,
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
                    Text(
                      AppStrings.reportTypeLabel(report.type, isArabic),
                      style: TextStyle(
                        color: isDark ? badgeText : badgeTint,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  report.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.textLightMuted
                        : AppColors.textDarkSecondary,
                  ),
                ),
                const SizedBox(height: 6),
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