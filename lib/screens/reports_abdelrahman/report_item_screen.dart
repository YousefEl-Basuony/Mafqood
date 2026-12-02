import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/data/campus_locations.dart';
import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../ui/widgets/app_screen_container.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({super.key, this.existingReport});

  final ReportItem? existingReport;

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
      if (existing.imageUrl != null && existing.imageUrl!.isNotEmpty) {
        _pickedImageName = 'صورة حالية';
      }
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
    final currentUser = context.read<AuthRepository>().currentUser ??
        context.read<SavedAccountManager>().activeAccount;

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
        );
        await repo.updateReport(updated);
      } else {
        final newReport = ReportItem(
          id: '',
          userId: currentUser?.uid ?? 'user_abdelrahman',
          userName: currentUser?.name ?? 'مستخدم مفقود',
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
                    'تم حفظ تعديلات البلاغ بنجاح!',
                    'Report updated successfully!',
                  )
                : AppStrings.tr(
                    isArabic,
                    'تم نشر البلاغ بنجاح وتفعيل المطابقة الذكية!',
                    'Report submitted & Smart Matching activated!',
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
          const SizedBox(height: 16),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _buildTypeToggle(isArabic, isDark),
                  const SizedBox(height: 18),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(
                      isArabic,
                      'عنوان البلاغ',
                      'Item Title',
                    ),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleController,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppStrings.tr(isArabic, 'أدخل عنوان البلاغ', 'Enter item title')
                        : null,
                    decoration: _inputDecoration(
                      isDark,
                      hint: AppStrings.tr(
                        isArabic,
                        'مثال: محفظة جلد بنية / مفاتيح سيارة',
                        'e.g. Brown leather wallet / Car keys',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(isArabic, 'الفئة', 'Category'),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  _buildCategoryDropdown(isArabic, isDark),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFieldLabel(
                              context,
                              AppStrings.tr(isArabic, 'الموقع', 'Location'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _locationController,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? AppStrings.tr(isArabic, 'مطلوب', 'Required')
                                  : null,
                              decoration: _inputDecoration(
                                isDark,
                                hint: AppStrings.tr(
                                  isArabic,
                                  'مثال: أكاديمية السلاب أو أي مكان',
                                  'e.g. El-Sallab Academy or any location',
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
                                  'مثال: أسود / بني',
                                  'e.g. Black / Brown',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(
                      isArabic,
                      'اختيار سريع: أماكن أكاديمية السلاب (المنصورة)',
                      'Quick Pick: El-Sallab Campus (Mansoura)',
                    ),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: CampusLocations.presets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final item = CampusLocations.presets[idx];
                        final label = isArabic ? item.ar : item.en;
                        final selected = _locationController.text == label;
                        return ChoiceChip(
                          label: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.darkContrast
                                  : (isDark
                                      ? AppColors.textLightLabel
                                      : AppColors.textDarkPrimary),
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.brandTeal,
                          backgroundColor: isDark
                              ? AppColors.chipSurface
                              : AppColors.lightSurfaceVariant,
                          side: BorderSide(
                            color: selected
                                ? AppColors.brandTeal
                                : (isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder),
                          ),
                          onSelected: (_) {
                            setState(() => _locationController.text = label);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(
                      isArabic,
                      'تاريخ الفقدان أو العثور',
                      'Date',
                    ),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.elevatedContainer
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: AppColors.tealTextIcon,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(
                      isArabic,
                      'الوصف الدقيق',
                      'Detailed Description',
                    ),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppStrings.tr(isArabic, 'أدخل وصف العنصر', 'Enter description')
                        : null,
                    decoration: _inputDecoration(
                      isDark,
                      hint: AppStrings.tr(
                        isArabic,
                        'اكتب مواصفات العنصر ومكان وتاريخ الفقدان أو العثور...',
                        'Describe item details, place and time lost or found...',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldLabel(
                    context,
                    AppStrings.tr(
                      isArabic,
                      'صورة العنصر',
                      'Item Photo',
                    ),
                    isDark,
                  ),
                  const SizedBox(height: 8),
                  _buildImageUploadBox(isArabic, isDark),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandTeal,
                        foregroundColor: AppColors.darkContrast,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.darkContrast,
                        ),
                      )
                          : Text(
                        _isEditing
                            ? AppStrings.tr(isArabic, 'حفظ التعديلات', 'Save Changes')
                            : AppStrings.tr(isArabic, 'إرسال البلاغ', 'Submit Report'),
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
                  : AppStrings.tr(isArabic, 'بلاغ جديد', 'New Report'),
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
              label: AppStrings.tr(isArabic, 'مفقود', 'Lost'),
              selected: _selectedType == ReportType.lost,
              isDark: isDark,
              onTap: () => setState(() => _selectedType = ReportType.lost),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildSegment(
              label: AppStrings.tr(
                isArabic,
                'معثور عليه',
                'Found',
              ),
              selected: _selectedType == ReportType.found,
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
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandTeal : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected
                ? AppColors.darkContrast
                : (isDark ? AppColors.textLightLabel : AppColors.textDarkSecondary),
          ),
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

  InputDecoration _inputDecoration(bool isDark, {required String hint}) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: isDark ? AppColors.textLightSubtle : AppColors.textDarkSecondary,
        fontSize: 13,
      ),
      filled: true,
      fillColor: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.brandTeal, width: 1.5),
      ),
    );
  }

  Widget _buildCategoryDropdown(bool isArabic, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ItemCategory>(
          value: _selectedCategory,
          isExpanded: true,
          dropdownColor:
          isDark ? AppColors.cardSurface : AppColors.lightSurface,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.tealTextIcon,
          ),
          items: ItemCategory.values.map((category) {
            return DropdownMenuItem(
              value: category,
              child: Text(
                AppStrings.categoryLabel(category, isArabic),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedCategory = val);
          },
        ),
      ),
    );
  }

  Future<void> _pickReportImage() async {
    if (_isUploadingImage) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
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
      onTap: _isUploadingImage ? null : _pickReportImage,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.elevatedContainer : AppColors.lightSurface,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: MafqoodNetworkImage(
                  source: _uploadedImageUrl!,
                  width: 140,
                  height: 140,
                  fit: BoxFit.cover,
                  fallback: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 36,
                    color: AppColors.tealTextIcon,
                  ),
                ),
              )
            else
              const Icon(
                Icons.cloud_upload_outlined,
                size: 32,
                color: AppColors.tealTextIcon,
              ),
            const SizedBox(height: 10),
            Text(
              hasImage
                  ? AppStrings.tr(
                      isArabic,
                      'تم اختيار الصورة — اضغط للتغيير',
                      'Photo attached — tap to change',
                    )
                  : (_pickedImageName ??
                      AppStrings.tr(
                        isArabic,
                        'اضغط لإضافة صورة من المعرض',
                        'Tap to upload photo from gallery',
                      )),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.tealTextIcon,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.tr(
                isArabic,
                'JPG أو PNG لوضوح التطابق',
                'JPG or PNG for clearer matching',
              ),
              style: TextStyle(
                color: isDark
                    ? AppColors.textLightSubtle
                    : AppColors.textDarkSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}