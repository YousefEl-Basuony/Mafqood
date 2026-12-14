import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/data/campus_locations.dart';
import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../ui/widgets/app_card.dart';
import '../../ui/widgets/app_screen_container.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({
    super.key,
    this.existingReport,
    this.initialType,
  });

  final ReportItem? existingReport;
  final ReportType? initialType;

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _colorController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  ReportType _selectedType = ReportType.lost;
  ItemCategory _selectedCategory = ItemCategory.wallet;
  DateTime _selectedDate = DateTime.now();
  String? _pickedImageName;
  String? _uploadedImageUrl;
  bool _blurImage = true;
  bool _isUploadingImage = false;
  bool _isSubmitting = false;
  final _picker = ImagePicker();

  bool get _isEditing => widget.existingReport != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReport;
    if (existing != null) {
      _selectedType = existing.type;
      _selectedCategory = existing.category;
      _selectedDate = existing.date;
      _titleController.text = existing.title;
      _colorController.text = existing.color;
      _locationController.text = existing.location;
      _descriptionController.text = existing.description;
      _uploadedImageUrl = existing.imageUrl;
      _blurImage = existing.type == ReportType.found ? existing.blurImage : true;
      if (existing.imageUrl != null && existing.imageUrl!.isNotEmpty) {
        _pickedImageName = 'صورة حالية';
      }
    } else if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _colorController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    final isArabic = context.read<AppSettingsManager>().isArabic;
    final repo = context.read<MafqoodRepository>();
    final currentUser = context.read<AuthRepository>().currentUser;
    if (currentUser == null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'يجب تسجيل الدخول أولاً لإضافة بلاغ',
              'Please sign in first to submit a report',
            ),
          ),
        ),
      );
      return;
    }

    try {
      final existing = widget.existingReport;
      if (existing != null) {
        final updated = existing.copyWith(
          type: _selectedType,
          category: _selectedCategory,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          color: _colorController.text.trim().isEmpty
              ? (isArabic ? 'غير محدد' : 'Unspecified')
              : _colorController.text.trim(),
          location: _locationController.text.trim(),
          date: _selectedDate,
          imageUrl: _uploadedImageUrl,
          blurImage: _selectedType == ReportType.found ? _blurImage : false,
        );
        await repo.updateReport(updated);
      } else {
        final newReport = ReportItem(
          id: '',
          userId: currentUser.uid,
          userName: currentUser.name,
          type: _selectedType,
          category: _selectedCategory,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          color: _colorController.text.trim().isEmpty
              ? (isArabic ? 'غير محدد' : 'Unspecified')
              : _colorController.text.trim(),
          location: _locationController.text.trim(),
          date: _selectedDate,
          imageUrl: _uploadedImageUrl,
          blurImage: _selectedType == ReportType.found ? _blurImage : false,
          status: ReportStatus.searching,
          isApproved: true,
          createdAt: DateTime.now(),
        );
        await repo.createReport(newReport);
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.brandTeal,
          content: Text(
            existing != null
                ? AppStrings.tr(
                    isArabic,
                    'تمام! حفظنا تعديلات البلاغ بنجاح',
                    'Report updated successfully!',
                  )
                : AppStrings.tr(
                    isArabic,
                    'تمام! بلاغك نزل وهنبعتلك أول ما نلاقي حاجة مطابقة',
                    'Report posted! We will notify you on any match.',
                  ),
            style: const TextStyle(
              color: AppColors.darkContrast,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formattedDate =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    return AppScreenContainer(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: [
          _buildTopBar(context, isArabic, isDark),
          const SizedBox(height: 14),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  if (widget.initialType != null && !_isEditing)
                    _buildLockedTypeBanner(isArabic, isDark)
                  else
                    _buildTypeToggle(isArabic, isDark),
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader(
                          icon: Icons.inventory_2_outlined,
                          title: AppStrings.tr(
                            isArabic,
                            'بيانات العنصر',
                            'Item Details',
                          ),
                          isDark: isDark,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          context,
                          AppStrings.tr(isArabic, 'عنوان البلاغ', 'Item Title'),
                          isDark,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _titleController,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr(
                                  isArabic,
                                  'أدخل عنوان البلاغ',
                                  'Enter item title',
                                )
                              : null,
                          decoration: _inputDecoration(
                            isDark,
                            hint: AppStrings.tr(
                              isArabic,
                              'مثال: محفظة جلد بنية / مفاتيح سيارة',
                              'e.g. Brown leather wallet / Car keys',
                            ),
                            prefixIcon: Icons.title_rounded,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildFieldLabel(
                          context,
                          AppStrings.tr(isArabic, 'الفئة', 'Category'),
                          isDark,
                        ),
                        const SizedBox(height: 8),
                        _buildCategoryWrap(isArabic, isDark),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildFieldLabel(
                                    context,
                                    AppStrings.tr(isArabic, 'اللون', 'Color'),
                                    isDark,
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _colorController,
                                    decoration: _inputDecoration(
                                      isDark,
                                      hint: AppStrings.tr(
                                        isArabic,
                                        'أسود / بني...',
                                        'Black / Brown...',
                                      ),
                                      prefixIcon: Icons.palette_outlined,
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
                                  _buildFieldLabel(
                                    context,
                                    AppStrings.tr(isArabic, 'التاريخ', 'Date'),
                                    isDark,
                                  ),
                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: _pickDate,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      height: 50,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.elevatedContainer
                                            : AppColors.lightSurfaceVariant,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isDark
                                              ? AppColors.darkBorder
                                              : AppColors.lightBorder,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today_outlined,
                                            size: 17,
                                            color: isDark
                                                ? AppColors.tealTextIcon
                                                : AppColors.brandCyanTeal,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              formattedDate,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: isDark
                                                    ? AppColors.textLightBody
                                                    : AppColors.textDarkPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader(
                          icon: Icons.location_on_outlined,
                          title: AppStrings.tr(
                            isArabic,
                            'الموقع داخل الأكاديمية',
                            'Campus Location',
                          ),
                          isDark: isDark,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _locationController,
                          readOnly: true,
                          onTap: () => _openLocationPicker(isArabic, isDark),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr(
                                  isArabic,
                                  'يرجى اختيار الموقع',
                                  'Please select a location',
                                )
                              : null,
                          decoration: _inputDecoration(
                            isDark,
                            hint: AppStrings.tr(
                              isArabic,
                              'اضغط لاختيار المكان في أكاديمية السلاب...',
                              'Tap to choose a place at El-Sallab...',
                            ),
                            prefixIcon: Icons.place_outlined,
                            suffixIcon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: isDark
                                  ? AppColors.tealTextIcon
                                  : AppColors.brandCyanTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionHeader(
                          icon: Icons.description_outlined,
                          title: AppStrings.tr(
                            isArabic,
                            'الوصف والصورة',
                            'Description & Photo',
                          ),
                          isDark: isDark,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.tr(
                                  isArabic,
                                  'أدخل وصف العنصر',
                                  'Enter description',
                                )
                              : null,
                          decoration: _inputDecoration(
                            isDark,
                            hint: AppStrings.tr(
                              isArabic,
                              'اكتب علامات مميزة أو تفاصيل إضافية تساعد في التعرف عليه...',
                              'Add distinguishing marks or extra details...',
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildImageUploadBox(isArabic, isDark),
                        if (_selectedType == ReportType.found) ...[
                          const SizedBox(height: 10),
                          _buildBlurToggleTile(isArabic, isDark),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submitReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandTeal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              _isEditing
                                  ? Icons.save_outlined
                                  : Icons.publish_rounded,
                              size: 20,
                            ),
                      label: Text(
                        _isEditing
                            ? AppStrings.tr(
                                isArabic,
                                'حفظ التعديلات',
                                'Save Changes',
                              )
                            : AppStrings.tr(
                                isArabic,
                                'نشر البلاغ الآن',
                                'Submit Report',
                              ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlurToggleTile(bool isArabic, bool isDark) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final bgColor =
        isDark ? AppColors.elevatedContainer : AppColors.lightBackground;
    final titleColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile.adaptive(
        value: _blurImage,
        onChanged: (val) => setState(() => _blurImage = val),
        activeThumbColor: AppColors.brandTeal,
        secondary: const Icon(
          Icons.blur_on_rounded,
          color: AppColors.tealTextIcon,
        ),
        title: Text(
          AppStrings.tr(
            isArabic,
            'تمويه الصورة (Blur) للحماية',
            'Blur photo for privacy',
          ),
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
        subtitle: Text(
          AppStrings.tr(
            isArabic,
            'شغّله لحماية التفاصيل. لو بترفع كارنيه وعاوز يتعرف بسهولة ممكن تطفيه.',
            'Hides details by default. Turn off for ID cards if needed.',
          ),
          style: TextStyle(fontSize: 11.5, color: mutedColor),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required bool isDark,
  }) {
    final accent =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.brandTeal.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            color:
                isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
          ),
        ),
      ],
    );
  }

  Future<void> _openLocationPicker(bool isArabic, bool isDark) async {
    String searchQuery = '';
    String customLocation = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.cardSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final headingCol =
            isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
        final mutedCol =
            isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
        final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final fillCol = isDark
            ? AppColors.elevatedContainer
            : AppColors.lightSurfaceVariant;
        final accentCol =
            isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filteredPresets = CampusLocations.presets.where((item) {
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.trim().toLowerCase();
              return item.ar.toLowerCase().contains(q) ||
                  item.en.toLowerCase().contains(q);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.72,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: borderCol,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.location_city_rounded, color: accentCol),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppStrings.tr(
                              isArabic,
                              'اختر المكان داخل أكاديمية السلاب',
                              'Choose El-Sallab Campus Location',
                            ),
                            style: TextStyle(
                              color: headingCol,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: mutedCol),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (val) => setSheetState(() => searchQuery = val),
                      style: TextStyle(color: headingCol, fontSize: 13.5),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: fillCol,
                        hintText: AppStrings.tr(
                          isArabic,
                          'ابحث عن مبنى أو قاعة...',
                          'Search building or hall...',
                        ),
                        hintStyle: TextStyle(color: mutedCol, fontSize: 13),
                        prefixIcon: Icon(Icons.search_rounded, color: accentCol),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: borderCol),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: borderCol),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filteredPresets.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final preset = filteredPresets[index];
                          final label = isArabic ? preset.ar : preset.en;
                          final isSelected =
                              _locationController.text.trim() == label;

                          return InkWell(
                            onTap: () {
                              setState(() => _locationController.text = label);
                              Navigator.pop(ctx);
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.brandTeal.withValues(alpha: 0.14)
                                    : fillCol,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.brandTeal
                                      : borderCol,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 19,
                                    color: isSelected ? accentCol : mutedCol,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        color: headingCol,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: accentCol,
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: borderCol),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (val) => customLocation = val,
                            style: TextStyle(color: headingCol, fontSize: 13),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: fillCol,
                              hintText: AppStrings.tr(
                                isArabic,
                                'أو اكتب مكاناً آخر مخصصاً...',
                                'Or enter a custom location...',
                              ),
                              hintStyle:
                                  TextStyle(color: mutedCol, fontSize: 12.5),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderCol),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderCol),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            final custom = customLocation.trim();
                            if (custom.isEmpty) return;
                            setState(() => _locationController.text = custom);
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandTeal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(76, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            AppStrings.tr(isArabic, 'تأكيد', 'Use'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, bool isArabic, bool isDark) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              size: 20,
              color: isDark ? AppColors.textLightBody : AppColors.textDarkPrimary,
            ),
          ),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _isEditing
                  ? AppStrings.tr(isArabic, 'تعديل البلاغ', 'Edit Report')
                  : widget.initialType == ReportType.lost
                      ? AppStrings.tr(isArabic, 'ضاع مني حاجة', 'Lost Item')
                      : widget.initialType == ReportType.found
                          ? AppStrings.tr(isArabic, 'لاقيت حاجة', 'Found Item')
                          : AppStrings.tr(isArabic, 'إبلاغ سريع', 'Quick Report'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              AppStrings.tr(
                isArabic,
                'أكاديمية السلاب بالمنصورة',
                'El-Sallab Academy',
              ),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.textLightMuted
                    : AppColors.textDarkSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLockedTypeBanner(bool isArabic, bool isDark) {
    final isLost = _selectedType == ReportType.lost;
    final accent =
        isLost ? AppColors.lostAmberTint : AppColors.foundEmeraldTint;
    final textCol = isDark
        ? (isLost ? AppColors.lostAmberText : AppColors.foundEmeraldText)
        : accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isLost
                  ? Icons.search_off_rounded
                  : Icons.volunteer_activism_outlined,
              size: 18,
              color: textCol,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLost
                      ? AppStrings.tr(
                          isArabic,
                          'بلاغ حاجة ضاعت منك • مفقود',
                          'Lost Item Report',
                        )
                      : AppStrings.tr(
                          isArabic,
                          'بلاغ حاجة لاقيتها • معثور عليه',
                          'Found Item Report',
                        ),
                  style: TextStyle(
                    color: textCol,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  isLost
                      ? AppStrings.tr(
                          isArabic,
                          'اكتب تفاصيل الحاجة وهندور معاك عليها فوراً',
                          'Share the details and we will start matching right away',
                        )
                      : AppStrings.tr(
                          isArabic,
                          'ربنا يجازيك خير.. ساعدنا نرجعها لصاحبها',
                          'Help us return this item safely to its owner',
                        ),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textLightMuted
                        : AppColors.textDarkSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_outline_rounded, size: 16, color: textCol),
        ],
      ),
    );
  }

  Widget _buildTypeToggle(bool isArabic, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.elevatedContainer : AppColors.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegment(
              label: AppStrings.tr(isArabic, 'ضاع منك حاجة؟', 'Lost something?'),
              icon: Icons.search_off_rounded,
              selected: _selectedType == ReportType.lost,
              activeColor: AppColors.lostAmberTint,
              isDark: isDark,
              onTap: () => setState(() => _selectedType = ReportType.lost),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildSegment(
              label: AppStrings.tr(
                isArabic,
                'لاقيت حاجة؟',
                'Found something?',
              ),
              icon: Icons.check_circle_outline_rounded,
              selected: _selectedType == ReportType.found,
              activeColor: AppColors.foundEmeraldTint,
              isDark: isDark,
              onTap: () => setState(() => _selectedType = ReportType.found),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected
                  ? Colors.white
                  : (isDark
                      ? AppColors.textLightLabel
                      : AppColors.textDarkSecondary),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected
                    ? Colors.white
                    : (isDark
                        ? AppColors.textLightLabel
                        : AppColors.textDarkSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(BuildContext context, String text, bool isDark) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: isDark ? AppColors.textLightLabel : AppColors.textDarkPrimary,
        fontSize: 13,
      ),
    );
  }

  InputDecoration _inputDecoration(
    bool isDark, {
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: isDark ? AppColors.textLightSubtle : AppColors.textDarkSecondary,
        fontSize: 13,
      ),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(
              prefixIcon,
              size: 18,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark
          ? AppColors.elevatedContainer
          : AppColors.lightSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.brandTeal, width: 1.5),
      ),
    );
  }

  Widget _buildCategoryWrap(bool isArabic, bool isDark) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ItemCategory.values.map((category) {
        final selected = _selectedCategory == category;
        final bg = selected
            ? AppColors.brandTeal
            : (isDark
                ? AppColors.elevatedContainer
                : AppColors.lightSurfaceVariant);
        final border = selected
            ? AppColors.brandTeal
            : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
        final fg = selected
            ? Colors.white
            : (isDark ? AppColors.textLightLabel : AppColors.textDarkPrimary);

        return InkWell(
          onTap: () => setState(() => _selectedCategory = category),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppStrings.categoryIcon(category), size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  AppStrings.categoryLabel(category, isArabic),
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showPhotoSourceSheet(bool isArabic, bool isDark) async {
    if (_isUploadingImage) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppColors.cardSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.tealTextIcon,
                ),
                title: Text(
                  AppStrings.tr(isArabic, 'اختيار من المعرض', 'From Gallery'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReportImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.tealTextIcon,
                ),
                title: Text(
                  AppStrings.tr(isArabic, 'التقاط بالكاميرا', 'Take Photo'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReportImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickReportImage(ImageSource source) async {
    if (_isUploadingImage) return;
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 45,
      maxWidth: 800,
    );
    if (picked == null || !mounted) return;
    setState(() => _isUploadingImage = true);
    try {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final repo = context.read<MafqoodRepository>();
      final url = await repo.uploadImage(
        bytes,
        'reports/rep_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (!mounted) return;
      setState(() {
        _pickedImageName = picked.name;
        _uploadedImageUrl = url;
      });
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Widget _buildImageUploadBox(bool isArabic, bool isDark) {
    final hasImage = _uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty;

    return InkWell(
      onTap: _isUploadingImage
          ? null
          : () => _showPhotoSourceSheet(isArabic, isDark),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.elevatedContainer
              : AppColors.lightSurfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.brandTeal.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          children: [
            if (_isUploadingImage)
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.tealTextIcon,
                ),
              )
            else if (hasImage)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: MafqoodNetworkImage(
                      source: _uploadedImageUrl!,
                      width: double.infinity,
                      height: 170,
                      fit: BoxFit.cover,
                      blurred: _selectedType == ReportType.found && _blurImage,
                      blurSigma: 12,
                      fallback: const SizedBox(
                        height: 120,
                        child: Center(
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            size: 36,
                            color: AppColors.tealTextIcon,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      onPressed: () {
                        setState(() {
                          _uploadedImageUrl = null;
                          _pickedImageName = null;
                        });
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(34, 34),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              )
            else
              const Icon(
                Icons.add_a_photo_outlined,
                size: 30,
                color: AppColors.tealTextIcon,
              ),
            const SizedBox(height: 10),
            Text(
              hasImage
                  ? AppStrings.tr(
                      isArabic,
                      'تم إرفاق الصورة — اضغط للتغيير',
                      'Photo attached — tap to change',
                    )
                  : (_pickedImageName ??
                      AppStrings.tr(
                        isArabic,
                        'اضغط لإضافة صورة (المعرض أو الكاميرا)',
                        'Tap to add photo (Gallery or Camera)',
                      )),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark
                    ? AppColors.tealTextIcon
                    : AppColors.brandCyanTeal,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}