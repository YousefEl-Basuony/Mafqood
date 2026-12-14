import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/app_card.dart';
import '../../ui/widgets/app_screen_container.dart';
import '../../ui/widgets/mafqood_network_image.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

enum _ProfileReportFilter { all, active, resolved }

class _MyProfileScreenState extends State<MyProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _uploadingAvatar = false;
  bool _signingOut = false;
  _ProfileReportFilter _reportFilter = _ProfileReportFilter.all;

  static const _departments = [
    {'ar': 'علوم الحاسب (CS)', 'en': 'Computer Science (CS)'},
    {'ar': 'نظم المعلومات الإدارية (MIS)', 'en': 'Management Info Systems (MIS)'},
    {'ar': 'الهندسة (Engineering)', 'en': 'Engineering'},
    {'ar': 'التجارة وإدارة الأعمال (Business)', 'en': 'Business & Commerce'},
    {'ar': 'أخرى (Other)', 'en': 'Other'},
  ];

  Future<void> _showEditProfileSheet(bool isArabic, bool isDark) async {
    final auth = context.read<AuthRepository>();
    final saved = context.read<SavedAccountManager>();
    final user = auth.currentUser;
    if (user == null) return;

    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    final options = _departments
        .map((d) => AppStrings.tr(isArabic, d['ar']!, d['en']!))
        .toList();

    String? selectedDept;
    final currentDept = user.department.trim();
    if (currentDept.isNotEmpty) {
      if (options.contains(currentDept)) {
        selectedDept = currentDept;
      } else {
        final matched = _departments.where(
              (d) => d['ar'] == currentDept || d['en'] == currentDept,
        );
        if (matched.isNotEmpty) {
          selectedDept = AppStrings.tr(
            isArabic,
            matched.first['ar']!,
            matched.first['en']!,
          );
        } else {
          options.insert(0, currentDept);
          selectedDept = currentDept;
        }
      }
    }

    final titleColor =
    isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final subtitleColor =
    isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final fieldFill =
    isDark ? AppColors.elevatedContainer : AppColors.lightBackground;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.cardSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: borderColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppColors.brandTeal.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.manage_accounts_outlined,
                            color: AppColors.tealTextIcon,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'تعديل بيانات الحساب',
                                  'Edit Profile',
                                ),
                                style: TextStyle(
                                  color: titleColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                ),
                              ),
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'حدّث اسمك ورقم التواصل والشعبة',
                                  'Update your name, phone, and department',
                                ),
                                style: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: fieldFill.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.alternate_email_rounded,
                            size: 18,
                            color: subtitleColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              user.email,
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: subtitleColor,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameController,
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return AppStrings.tr(
                            isArabic,
                            'أدخل اسماً لا يقل عن 3 أحرف',
                            'Enter a valid name (min 3 chars)',
                          );
                        }
                        return null;
                      },
                      decoration: _inputDecoration(
                        label: AppStrings.tr(
                          isArabic,
                          'الاسم بالكامل',
                          'Full Name',
                        ),
                        icon: Icons.person_outline_rounded,
                        fillColor: fieldFill,
                        borderColor: borderColor,
                        subtitleColor: subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                      ),
                      validator: (v) {
                        final clean = (v ?? '').trim();
                        if (clean.isNotEmpty && clean.length < 8) {
                          return AppStrings.tr(
                            isArabic,
                            'رقم الهاتف غير صحيح',
                            'Invalid phone number',
                          );
                        }
                        return null;
                      },
                      decoration: _inputDecoration(
                        label: AppStrings.tr(
                          isArabic,
                          'رقم الهاتف',
                          'Phone Number',
                        ),
                        icon: Icons.phone_outlined,
                        fillColor: fieldFill,
                        borderColor: borderColor,
                        subtitleColor: subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDept,
                      dropdownColor: isDark
                          ? AppColors.cardSurface
                          : AppColors.lightSurface,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.tealTextIcon,
                      ),
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      decoration: _inputDecoration(
                        label: AppStrings.tr(
                          isArabic,
                          'الشعبة / التخصص',
                          'Department / Major',
                        ),
                        icon: Icons.school_outlined,
                        fillColor: fieldFill,
                        borderColor: borderColor,
                        subtitleColor: subtitleColor,
                      ),
                      items: options
                          .map(
                            (dept) => DropdownMenuItem<String>(
                          value: dept,
                          child: Text(dept),
                        ),
                      )
                          .toList(),
                      onChanged: (val) =>
                          setSheetState(() => selectedDept = val),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                            saving ? null : () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: subtitleColor,
                              side: BorderSide(color: borderColor),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              AppStrings.tr(isArabic, 'إلغاء', 'Cancel'),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                              if (!formKey.currentState!.validate()) {
                                return;
                              }
                              setSheetState(() => saving = true);
                              try {
                                final updatedUser =
                                await auth.updateProfileData(
                                  name: nameController.text,
                                  phone: phoneController.text,
                                  department: selectedDept ?? '',
                                );
                                await saved.saveAccount(updatedUser);
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                setState(() {});
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.brandTeal,
                                    content: Text(
                                      AppStrings.tr(
                                        isArabic,
                                        'تم حفظ التعديلات بنجاح!',
                                        'Profile updated successfully!',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.darkContrast,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                );
                              } catch (e) {
                                setSheetState(() => saving = false);
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brandTeal,
                              foregroundColor: AppColors.darkContrast,
                              minimumSize: const Size(0, 48),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: saving
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.darkContrast,
                              ),
                            )
                                : const Icon(Icons.check_rounded, size: 20),
                            label: Text(
                              AppStrings.tr(
                                isArabic,
                                'حفظ التغييرات',
                                'Save Changes',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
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
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    required Color fillColor,
    required Color borderColor,
    required Color subtitleColor,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: subtitleColor, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.tealTextIcon, size: 20),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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

  Future<void> _pickAndUploadAvatar(bool isArabic, bool isDark) async {
    if (_uploadingAvatar) return;
    final source = await showModalBottomSheet<ImageSource>(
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
                  AppStrings.tr(isArabic, 'اختيار صورة من المعرض', 'From Gallery'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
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
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 45,
      maxWidth: 420,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final auth = context.read<AuthRepository>();
      final repo = context.read<MafqoodRepository>();
      final saved = context.read<SavedAccountManager>();
      final uid = auth.currentUser?.uid ?? 'user';
      final url = await repo.uploadImage(bytes, 'avatars/$uid.jpg');
      final updatedUser = await auth.updateProfileAvatar(url);
      await saved.saveAccount(updatedUser);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.brandTeal,
          content: Text(
            AppStrings.tr(
              isArabic,
              'تم تحديث صورة البروفايل بنجاح!',
              'Profile photo updated!',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _confirmDeleteReport(
      BuildContext context,
      MafqoodRepository repo,
      ReportItem report,
      bool isArabic,
      bool isDark,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.cardSurface : AppColors.lightSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppStrings.tr(isArabic, 'حذف البلاغ', 'Delete Report'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: isDark
                ? AppColors.textLightHeading
                : AppColors.textDarkPrimary,
          ),
        ),
        content: Text(
          AppStrings.tr(
            isArabic,
            'هل أنت متأكد من حذف "${report.title}" نهائياً؟',
            'Are you sure you want to delete "${report.title}"?',
          ),
          style: TextStyle(
            color: isDark
                ? AppColors.textLightMuted
                : AppColors.textDarkSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.tr(isArabic, 'إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.deleteRoseText,
            ),
            child: Text(
              AppStrings.tr(isArabic, 'حذف', 'Delete'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await repo.deleteReport(report.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(isArabic, 'تم حذف البلاغ', 'Report deleted'),
          ),
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    final auth = context.read<AuthRepository>();
    final saved = context.read<SavedAccountManager>();
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await Future.wait([
        auth.signOut(),
        saved.clearActiveAccount(),
      ]);
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsManager>();
    final isArabic = settings.isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthRepository>();
    final repo = context.watch<MafqoodRepository>();
    final user = auth.currentUser;

    final titleColor =
    isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final subtitleColor =
    isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;

    return AppScreenContainer(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: titleColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'حسابي', 'My Account'),
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'تعديل البيانات', 'Edit Profile'),
            onPressed: () => _showEditProfileSheet(isArabic, isDark),
            icon: Icon(
              Icons.edit_note_rounded,
              size: 26,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
          ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: Icon(
              Icons.notifications_none_rounded,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
          ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإعدادات', 'Settings'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal,
            ),
          ),
        ],
      ),
      child: StreamBuilder<List<ReportItem>>(
        stream: repo.watchReports(),
        builder: (context, snapshot) {
          final allReports = snapshot.data ?? [];
          final myReports = user == null
              ? allReports
              : allReports.where((r) => r.userId == user.uid).toList();
          final resolvedCount =
              myReports.where((r) => r.status == ReportStatus.found).length;
          final activeCount = myReports.length - resolvedCount;

          final displayedReports = myReports.where((r) {
            switch (_reportFilter) {
              case _ProfileReportFilter.all:
                return true;
              case _ProfileReportFilter.active:
                return r.status != ReportStatus.found;
              case _ProfileReportFilter.resolved:
                return r.status == ReportStatus.found;
            }
          }).toList();

          return ListView(
            padding: const EdgeInsets.only(bottom: 108),
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, val, child) => Opacity(
                  opacity: val,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - val)),
                    child: child,
                  ),
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _pickAndUploadAvatar(isArabic, isDark),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.brandTeal,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Container(
                                      width: 62,
                                      height: 62,
                                      color: AppColors.brandTeal
                                          .withValues(alpha: 0.16),
                                      child: _uploadingAvatar
                                          ? const Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child:
                                          CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color:
                                            AppColors.tealTextIcon,
                                          ),
                                        ),
                                      )
                                          : (user?.avatarUrl != null &&
                                          user!.avatarUrl!.isNotEmpty)
                                          ? MafqoodNetworkImage(
                                        source: user.avatarUrl!,
                                        fit: BoxFit.cover,
                                        fallback: const Icon(
                                          Icons.person_rounded,
                                          size: 32,
                                          color:
                                          AppColors.tealTextIcon,
                                        ),
                                      )
                                          : const Icon(
                                        Icons.person_rounded,
                                        size: 32,
                                        color: AppColors.tealTextIcon,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: AppColors.brandTeal,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isDark
                                            ? AppColors.cardSurface
                                            : AppColors.lightSurface,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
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
                                        user?.name ??
                                            AppStrings.tr(
                                              isArabic,
                                              'يوسف محمد البسيوني',
                                              'Mafqood User',
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: titleColor,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    if (user?.isAdmin == true) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.brandTeal
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          AppStrings.tr(
                                            isArabic,
                                            'أدمن',
                                            'Admin',
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.tealTextIcon,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => _showEditProfileSheet(
                                        isArabic,
                                        isDark,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: AppColors.brandTeal
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.edit_outlined,
                                          size: 15,
                                          color: AppColors.tealTextIcon,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  user?.email ?? 'yousef@mafqood.app',
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user?.phone.isNotEmpty == true
                                      ? user!.phone
                                      : AppStrings.tr(
                                    isArabic,
                                    'أضف رقم الهاتف',
                                    'Add phone number',
                                  ),
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12,
                                  ),
                                ),
                                if (user?.department.isNotEmpty == true) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    user!.department,
                                    style: const TextStyle(
                                      color: AppColors.tealTextIcon,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        height: 1,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'بلاغاتي',
                                'My Reports',
                              ),
                              value: '${myReports.length}',
                              color: AppColors.tealTextIcon,
                            ),
                          ),
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'قيد البحث',
                                'Active',
                              ),
                              value: '$activeCount',
                              color: AppColors.lostAmberTint,
                            ),
                          ),
                          Expanded(
                            child: _ProfileMiniStat(
                              label: AppStrings.tr(
                                isArabic,
                                'تم العثور',
                                'Resolved',
                              ),
                              value: '$resolvedCount',
                              color: AppColors.foundEmeraldTint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.auto_awesome_outlined,
                      label: AppStrings.tr(
                        isArabic,
                        'التطابقات الذكية',
                        'Smart Matches',
                      ),
                      titleColor: titleColor,
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.smartMatches),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.info_outline_rounded,
                      label: AppStrings.tr(
                        isArabic,
                        'الإعدادات وعن التطبيق',
                        'Settings & About',
                      ),
                      titleColor: titleColor,
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRoutes.settings),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (user?.isAdmin == true) ...[
                AppCard(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.adminDashboard),
                  borderColor: AppColors.brandTeal.withValues(alpha: 0.45),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.brandTeal.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_outlined,
                          color: AppColors.tealTextIcon,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'لوحة تحكم الإدارة',
                                'Admin Dashboard',
                              ),
                              style: TextStyle(
                                color: titleColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'مراجعة البلاغات المعلقة والموافقة عليها',
                                'Review and approve pending reports',
                              ),
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: subtitleColor),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr(isArabic, 'بلاغاتي النشطة', 'My Reports'),
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.reportItem),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      AppStrings.tr(isArabic, 'بلاغ جديد', 'New Report'),
                    ),
                  ),
                ],
              ),
              if (myReports.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    _FilterPill(
                      label: AppStrings.tr(isArabic, 'الكل', 'All'),
                      selected: _reportFilter == _ProfileReportFilter.all,
                      isDark: isDark,
                      onTap: () => setState(
                            () => _reportFilter = _ProfileReportFilter.all,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: AppStrings.tr(isArabic, 'قيد البحث', 'Active'),
                      selected: _reportFilter == _ProfileReportFilter.active,
                      isDark: isDark,
                      onTap: () => setState(
                            () => _reportFilter = _ProfileReportFilter.active,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: AppStrings.tr(isArabic, 'تم العثور', 'Resolved'),
                      selected: _reportFilter == _ProfileReportFilter.resolved,
                      isDark: isDark,
                      onTap: () => setState(
                            () => _reportFilter = _ProfileReportFilter.resolved,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              if (displayedReports.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    AppStrings.tr(
                      isArabic,
                      myReports.isEmpty
                          ? 'لا توجد بلاغات مسجلة باسمك حالياً.'
                          : 'لا توجد بلاغات في هذا التصنيف.',
                      myReports.isEmpty
                          ? 'No reports submitted under your account yet.'
                          : 'No reports in this filter.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: subtitleColor),
                  ),
                )
              else
                ...displayedReports.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final report = entry.value;
                  final resolved = report.status == ReportStatus.found;
                  final badgeTint = resolved
                      ? AppColors.foundEmeraldTint
                      : AppColors.lostAmberTint;
                  final delay = (idx * 55).clamp(0, 220).toInt();

                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 260 + delay),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, child) => Opacity(
                      opacity: val,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - val)),
                        child: child,
                      ),
                    ),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.itemDetails,
                        arguments: report,
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                AppColors.brandTeal.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: report.imageUrl != null &&
                                  report.imageUrl!.isNotEmpty
                                  ? MafqoodNetworkImage(
                                source: report.imageUrl!,
                                fit: BoxFit.cover,
                                fallback: Icon(
                                  AppStrings.categoryIcon(report.category),
                                  color: AppColors.tealTextIcon,
                                  size: 22,
                                ),
                              )
                                  : Icon(
                                AppStrings.categoryIcon(report.category),
                                color: AppColors.tealTextIcon,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  report.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeTint.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    AppStrings.statusLabel(
                                      report.status,
                                      isArabic,
                                    ),
                                    style: TextStyle(
                                      color: badgeTint,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: AppStrings.tr(isArabic, 'تعديل', 'Edit'),
                            onPressed: () => Navigator.of(context).pushNamed(
                              AppRoutes.reportItem,
                              arguments: report,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.tealTextIcon,
                              size: 20,
                            ),
                          ),
                          if (!resolved)
                            IconButton(
                              tooltip: AppStrings.tr(
                                isArabic,
                                'تحديد كـ تم العثور',
                                'Mark as found',
                              ),
                              onPressed: () async {
                                await repo.updateReportStatus(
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
                                        'تم تحديث حالة البلاغ إلى تم العثور!',
                                        'Report marked as found!',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.darkContrast,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.foundEmeraldText,
                                size: 21,
                              ),
                            ),
                          IconButton(
                            tooltip: AppStrings.tr(isArabic, 'حذف', 'Delete'),
                            onPressed: () => _confirmDeleteReport(
                              context,
                              repo,
                              report,
                              isArabic,
                              isDark,
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.deleteRoseText,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _signingOut ? null : () => _logout(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.deleteRoseText,
                  backgroundColor:
                  AppColors.deleteRoseTint.withValues(alpha: 0.10),
                  side: BorderSide(
                    color: AppColors.deleteRoseTint.withValues(alpha: 0.45),
                  ),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _signingOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.deleteRoseText,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),
                label: Text(
                  AppStrings.tr(isArabic, 'تسجيل الخروج', 'Sign Out'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.brandTeal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.tealTextIcon),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.brandTeal
              : (isDark ? AppColors.elevatedContainer : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.brandTeal
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected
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

class _ProfileMiniStat extends StatelessWidget {
  const _ProfileMiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: isDark
                ? AppColors.textLightMuted
                : AppColors.textDarkSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}