/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: AdminDashboardScreen — لوحة تحكم الإدارة المحمية بكلمة مرور مع إدارة البلاغات والمستخدمين والإشعارات.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/app_user.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/mafqood_network_image.dart';
import 'widgets/smart_ui_kit.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _passCtrl = TextEditingController();
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();

  bool _isUnlocked = false;
  bool _verifyingPass = false;
  bool _obscurePass = true;
  String? _passError;

  bool _broadcastAll = true;
  String? _selectedUserUid;
  bool _sendingNotif = false;
  bool _refreshing = false;
  String _reportFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _passCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyPasscode(bool isArabic) async {
    final entered = _passCtrl.text.trim();
    if (entered.isEmpty) {
      setState(() {
        _passError = AppStrings.tr(
          isArabic,
          'أدخل كلمة المرور أولاً',
          'Please enter the admin passcode',
        );
      });
      return;
    }

    setState(() {
      _verifyingPass = true;
      _passError = null;
    });

    try {
      final authRepo = context.read<AuthRepository>();
      var currentUser = authRepo.currentUser;
      currentUser ??= await authRepo.restoreSession();
      if (!mounted) return;
      if (currentUser == null || !currentUser.isAdmin) {
        setState(() {
          _passError = AppStrings.tr(
            isArabic,
            'هذا الحساب لا يملك صلاحية الإدارة',
            'This account does not have admin privileges',
          );
        });
        return;
      }

      final valid =
          await context.read<MafqoodRepository>().verifyAdminPasscode(entered);
      if (!mounted) return;
      if (valid) {
        setState(() {
          _isUnlocked = true;
          _passError = null;
        });
      } else {
        setState(() {
          _passError = AppStrings.tr(
            isArabic,
            'كلمة المرور غير صحيحة',
            'Incorrect passcode',
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _passError = AppStrings.tr(
          isArabic,
          'تعذر التحقق من الصلاحية: $e',
          'Verification failed: $e',
        );
      });
    } finally {
      if (mounted) setState(() => _verifyingPass = false);
    }
  }

  Future<void> _openChangePasscodeDialog(bool isArabic, bool isDark) async {
    final newPass = await showDialog<String>(
      context: context,
      builder: (_) => _ChangeAdminPasscodeDialog(
        isArabic: isArabic,
        isDark: isDark,
      ),
    );
    if (newPass == null || !mounted) return;
    try {
      await context.read<MafqoodRepository>().updateAdminPasscode(newPass);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.brandTeal,
          content: Text(
            AppStrings.tr(
              isArabic,
              'تم تحديث رمز لوحة الإدارة وحفظه في الخادم بنجاح',
              'Admin passcode updated in Firestore successfully',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'فشل تحديث الرمز: $e',
              'Failed to update passcode: $e',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _sendAdminAlert(
    bool isArabic,
    List<AppUser> users,
  ) async {
    final title = _notifTitleCtrl.text.trim();
    final body = _notifBodyCtrl.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'يرجى كتابة عنوان ونص الإشعار',
              'Please enter notification title and message',
            ),
          ),
        ),
      );
      return;
    }

    final targetUid = _broadcastAll ? 'all' : (_selectedUserUid ?? '');
    if (!_broadcastAll && targetUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'اختر الطالب المستلم أولاً',
              'Please choose a recipient user',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _sendingNotif = true);
    try {
      await context.read<MafqoodRepository>().sendAdminNotification(
            targetUserId: targetUid,
            title: title,
            body: body,
          );
      _notifTitleCtrl.clear();
      _notifBodyCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.brandTeal,
          content: Text(
            _broadcastAll
                ? AppStrings.tr(
                    isArabic,
                    'تم إرسال الإشعار العام لجميع المستخدمين بنجاح',
                    'Broadcast notification sent to all users!',
                  )
                : AppStrings.tr(
                    isArabic,
                    'تم إرسال الإشعار للمستخدم بنجاح',
                    'Notification sent to user!',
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
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'فشل إرسال الإشعار: $e',
              'Failed to send notification: $e',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingNotif = false);
    }
  }

  Future<void> _confirmDeleteReport(
    BuildContext context,
    bool isArabic,
    bool isDark,
    MafqoodRepository repo,
    ReportItem report,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppColors.cardSurface : AppColors.lightSurface,
        title: Text(
          AppStrings.tr(isArabic, 'حذف البلاغ؟', 'Delete Report?'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color:
                isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
          ),
        ),
        content: Text(
          AppStrings.tr(
            isArabic,
            'سيتم حذف "${report.title}" نهائياً من قاعدة البيانات.',
            '"${report.title}" will be permanently removed.',
          ),
          style: TextStyle(
            color:
                isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.tr(isArabic, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.deleteRoseTint,
              foregroundColor: Colors.white,
            ),
            child: Text(AppStrings.tr(isArabic, 'حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repo.deleteReport(report.id);
    }
  }

  Future<void> _refreshFromFirebase(bool isArabic) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await context.read<MafqoodRepository>().refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'تم تحديث البيانات من الخادم',
              'Synced latest data from Firebase',
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'تعذر التحديث: $e',
              'Refresh failed: $e',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUser = context.read<AuthRepository>().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final accentColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

    if (currentUser == null || !currentUser.isAdmin) {
      return _buildUnauthorizedGate(
        isArabic: isArabic,
        isDark: isDark,
        headingColor: headingColor,
        mutedColor: mutedColor,
        accentColor: accentColor,
      );
    }

    if (!_isUnlocked) {
      return _buildPasscodeGate(
        isArabic: isArabic,
        isDark: isDark,
        headingColor: headingColor,
        mutedColor: mutedColor,
        accentColor: accentColor,
      );
    }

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
          AppStrings.tr(isArabic, 'لوحة الإدارة', 'Admin Dashboard'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: headingColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(
              isArabic,
              'تحديث من Firebase',
              'Refresh from Firebase',
            ),
            onPressed: _refreshing ? null : () => _refreshFromFirebase(isArabic),
            icon: _refreshing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentColor,
                    ),
                  )
                : Icon(Icons.refresh_rounded, color: accentColor),
          ),
          IconButton(
            tooltip: AppStrings.tr(
              isArabic,
              'تغيير رمز الإدارة',
              'Change Admin Passcode',
            ),
            onPressed: () => _openChangePasscodeDialog(isArabic, isDark),
            icon: Icon(Icons.vpn_key_outlined, color: accentColor),
          ),
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'قفل اللوحة', 'Lock Dashboard'),
            onPressed: () {
              _passCtrl.clear();
              setState(() {
                _isUnlocked = false;
                _passError = null;
              });
            },
            icon: Icon(Icons.lock_outline_rounded, color: accentColor),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: accentColor,
          labelColor: accentColor,
          unselectedLabelColor: mutedColor,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(text: AppStrings.tr(isArabic, 'البلاغات', 'Reports')),
            Tab(text: AppStrings.tr(isArabic, 'المستخدمون', 'Users')),
            Tab(text: AppStrings.tr(isArabic, 'الإشعارات', 'Notify')),
          ],
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: StreamBuilder<List<ReportItem>>(
          stream: repo.watchReports(),
          builder: (context, reportSnap) {
            final allReports = reportSnap.data ?? [];
            return StreamBuilder<List<AppUser>>(
              stream: repo.watchUsers(),
              builder: (context, userSnap) {
                final allUsers = userSnap.data ?? [];
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildReportsTab(
                      context,
                      isArabic,
                      isDark,
                      repo,
                      allReports,
                      allUsers.length,
                    ),
                    _buildUsersTab(
                      context,
                      isArabic,
                      isDark,
                      allUsers,
                      allReports,
                    ),
                    _buildNotifyTab(
                      context,
                      isArabic,
                      isDark,
                      repo,
                      allUsers,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildUnauthorizedGate({
    required bool isArabic,
    required bool isDark,
    required Color headingColor,
    required Color mutedColor,
    required Color accentColor,
  }) {
    return Scaffold(
      backgroundColor: isDark ? AppColors.bgTop : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: headingColor,
        elevation: 0,
        title: Text(
          AppStrings.tr(isArabic, 'لوحة الإدارة', 'Admin Dashboard'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: headingColor,
          ),
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: MafqoodSurfaceCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.gpp_bad_outlined,
                    size: 52,
                    color: AppColors.deleteRoseTint,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.tr(
                      isArabic,
                      'صلاحية غير كافية',
                      'Admin Access Required',
                    ),
                    style: TextStyle(
                      color: headingColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.tr(
                      isArabic,
                      'هذه اللوحة مخصصة لحسابات الإدارة المعتمدة فقط.',
                      'This dashboard is restricted to verified administrator accounts.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandTeal,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(AppStrings.tr(isArabic, 'رجوع', 'Back')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasscodeGate({
    required bool isArabic,
    required bool isDark,
    required Color headingColor,
    required Color mutedColor,
    required Color accentColor,
  }) {
    final inputFill =
        isDark ? AppColors.elevatedContainer : AppColors.lightSurfaceVariant;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgTop : AppColors.lightBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: headingColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          AppStrings.tr(isArabic, 'لوحة الإدارة', 'Admin Dashboard'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: headingColor,
          ),
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: MafqoodSurfaceCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.brandTeal.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.brandTeal.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings_rounded,
                        color: accentColor,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.tr(
                      isArabic,
                      'تحقق من كلمة مرور الأدمن',
                      'Admin Security Lock',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: headingColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.tr(
                      isArabic,
                      'أدخل كلمة المرور الخاصة بلوحة التحكم للمتابعة',
                      'Enter the admin dashboard passcode to continue',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscurePass,
                    onSubmitted: (_) => _verifyPasscode(isArabic),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textLightBody
                          : AppColors.textDarkPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: AppStrings.tr(
                        isArabic,
                        'كلمة مرور لوحة الإدارة',
                        'Admin Passcode',
                      ),
                      errorText: _passError,
                      filled: true,
                      fillColor: inputFill,
                      prefixIcon: Icon(Icons.lock_outline, color: accentColor),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscurePass = !_obscurePass),
                        icon: Icon(
                          _obscurePass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: mutedColor,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderCol),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderCol),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.brandTeal),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed:
                        _verifyingPass ? null : () => _verifyPasscode(isArabic),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandTeal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _verifyingPass
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.lock_open_rounded),
                    label: Text(
                      AppStrings.tr(
                        isArabic,
                        _verifyingPass ? 'جاري التحقق...' : 'فتح لوحة التحكم',
                        _verifyingPass ? 'Verifying...' : 'Unlock',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportsTab(
    BuildContext context,
    bool isArabic,
    bool isDark,
    MafqoodRepository repo,
    List<ReportItem> all,
    int usersCount,
  ) {
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final labelColor =
        isDark ? AppColors.textLightLabel : AppColors.textDarkSecondary;
    final accentColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

    final activeCount = all
        .where((r) => r.isApproved && r.status != ReportStatus.found)
        .length;
    final resolvedCount =
        all.where((r) => r.status == ReportStatus.found).length;
    final pendingCount = all.where((r) => !r.isApproved).length;

    final filtered = all.where((r) {
      return switch (_reportFilter) {
        'active' => r.isApproved && r.status != ReportStatus.found,
        'resolved' => r.status == ReportStatus.found,
        'pending' => !r.isApproved,
        _ => true,
      };
    }).toList();

    final filterOptions = [
      ('all', AppStrings.tr(isArabic, 'الكل (${all.length})', 'All (${all.length})')),
      ('active', AppStrings.tr(isArabic, 'نشط ($activeCount)', 'Active ($activeCount)')),
      ('resolved', AppStrings.tr(isArabic, 'مكتمل ($resolvedCount)', 'Found ($resolvedCount)')),
      ('pending', AppStrings.tr(isArabic, 'معلق ($pendingCount)', 'Pending ($pendingCount)')),
    ];

    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: () => _refreshFromFirebase(isArabic),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'النشطة', 'Active'),
                value: activeCount,
                color: accentColor,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المكتملة', 'Resolved'),
                value: resolvedCount,
                color: isDark
                    ? AppColors.foundEmeraldText
                    : AppColors.foundEmeraldTint,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المعلقة', 'Pending'),
                value: pendingCount,
                color: isDark ? AppColors.lostAmberText : AppColors.lostAmberTint,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المسجلون', 'Users'),
                value: usersCount,
                color: isDark
                    ? AppColors.matchBadgeText
                    : AppColors.matchBadgeTint,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filterOptions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final (key, text) = filterOptions[idx];
              final selected = _reportFilter == key;
              return ChoiceChip(
                label: Text(text),
                selected: selected,
                selectedColor: AppColors.brandTeal,
                backgroundColor: isDark
                    ? AppColors.elevatedContainer
                    : AppColors.lightSurface,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : mutedColor,
                ),
                onSelected: (_) => setState(() => _reportFilter = key),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          MafqoodSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              AppStrings.tr(
                isArabic,
                'لا توجد بلاغات في هذا التصنيف.',
                'No reports in this category.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedColor),
            ),
          )
        else
          ...filtered.asMap().entries.map((entry) {
            final idx = entry.key;
            final report = entry.value;
            final isResolved = report.status == ReportStatus.found;
            final isPending = !report.isApproved;
            final statusColor = isPending
                ? AppColors.lostAmberTint
                : (isResolved
                    ? AppColors.foundEmeraldTint
                    : AppColors.brandTeal);

            return SmoothListEntry(
              index: idx,
              child: MafqoodSurfaceCard(
                margin: const EdgeInsets.only(bottom: 12),
                onTap: () => Navigator.of(context).pushNamed(
                  AppRoutes.itemDetails,
                  arguments: report,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (report.imageUrl != null &&
                            report.imageUrl!.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: MafqoodNetworkImage(
                              source: report.imageUrl!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              fallback: const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${AppStrings.reportTypeLabel(report.type, isArabic)} • ${AppStrings.statusLabel(report.status, isArabic)}',
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      report.userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: mutedColor,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                report.title,
                                style: TextStyle(
                                  color: headingColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      report.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: labelColor,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: accentColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            report.location,
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isPending) ...[
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => repo.approveReport(report.id),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brandTeal,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                AppStrings.tr(isArabic, 'موافقة', 'Approve'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ] else if (!isResolved) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => repo.updateReportStatus(
                                report.id,
                                ReportStatus.found,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: isDark
                                    ? AppColors.foundEmeraldText
                                    : AppColors.foundEmeraldTint,
                                side: BorderSide(
                                  color: AppColors.foundEmeraldTint
                                      .withValues(alpha: 0.5),
                                ),
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'تم العثور',
                                  'Resolve',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _confirmDeleteReport(
                              context,
                              isArabic,
                              isDark,
                              repo,
                              report,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? AppColors.deleteRoseText
                                  : AppColors.deleteRoseTint,
                              backgroundColor: AppColors.deleteRoseTint
                                  .withValues(alpha: 0.10),
                              side: BorderSide(
                                color: AppColors.deleteRoseTint
                                    .withValues(alpha: 0.45),
                              ),
                              minimumSize: const Size(0, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              AppStrings.tr(isArabic, 'حذف', 'Delete'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
      ),
    );
  }

  Widget _buildUsersTab(
    BuildContext context,
    bool isArabic,
    bool isDark,
    List<AppUser> users,
    List<ReportItem> allReports,
  ) {
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final accentColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

    if (users.isEmpty) {
      return RefreshIndicator(
        color: AppColors.brandTeal,
        onRefresh: () => _refreshFromFirebase(isArabic),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 80),
            MafqoodSurfaceCard(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppStrings.tr(
                  isArabic,
                  'لا يوجد مستخدمون مسجلون حتى الآن.',
                  'No registered users yet.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: () => _refreshFromFirebase(isArabic),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (context, idx) {
          final u = users[idx];
          final userReportCount =
              allReports.where((r) => r.userId == u.uid).length;

          return SmoothListEntry(
            index: idx,
            child: MafqoodSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.brandTeal.withValues(alpha: 0.16),
                    child: ClipOval(
                      child: MafqoodNetworkImage(
                        source: u.avatarUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        fallback: Icon(
                          u.isAdmin
                              ? Icons.admin_panel_settings_outlined
                              : Icons.person_outline_rounded,
                          color: accentColor,
                        ),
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
                          Expanded(
                            child: Text(
                              u.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: headingColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (u.isAdmin)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brandTeal
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Admin',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        u.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (u.phone.isNotEmpty) u.phone,
                          if (u.department.isNotEmpty) u.department,
                          AppStrings.tr(
                            isArabic,
                            '$userReportCount بلاغ',
                            '$userReportCount reports',
                          ),
                        ].join(' • '),
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.tr(
                    isArabic,
                    'إرسال إشعار لهذا الطالب',
                    'Notify this user',
                  ),
                  onPressed: () {
                    setState(() {
                      _broadcastAll = false;
                      _selectedUserUid = u.uid;
                    });
                    _tabController.animateTo(2);
                  },
                  icon: Icon(
                    Icons.notifications_active_outlined,
                    color: accentColor,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        );
      },
      ),
    );
  }

  Widget _buildNotifyTab(
    BuildContext context,
    bool isArabic,
    bool isDark,
    MafqoodRepository repo,
    List<AppUser> users,
  ) {
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final bodyColor =
        isDark ? AppColors.textLightBody : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final inputFill =
        isDark ? AppColors.elevatedContainer : AppColors.lightSurfaceVariant;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accentColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

    final currentSelectedUid =
        users.any((u) => u.uid == _selectedUserUid) ? _selectedUserUid : null;

    final templates = [
      (
        AppStrings.tr(isArabic, 'تسليم مفقود للأمن', 'Security Desk Reminder'),
        AppStrings.tr(
          isArabic,
          'إدارة مفقود السلاب',
          'El-Sallab Mafqood Desk',
        ),
        AppStrings.tr(
          isArabic,
          'يرجى التوجه لمكتب الأمن بالبوابة الرئيسية لاستلام المفقودات المحفوظة.',
          'Please visit the main gate security desk to check newly handed-in lost items.',
        ),
      ),
      (
        AppStrings.tr(isArabic, 'تنبيه لطلبة حاسبات ونظم', 'CS & IS Alert'),
        AppStrings.tr(
          isArabic,
          'تنبيه لطلبة الأكاديمية',
          'Academy Student Notice',
        ),
        AppStrings.tr(
          isArabic,
          'تم العثور على متعلقات جديدة بالمعامل والمدرجات، تصفح التطبيق الآن.',
          'New found items were reported near labs and lecture halls. Check the app now.',
        ),
      ),
    ];

    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: () => _refreshFromFirebase(isArabic),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
        MafqoodSurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.brandTeal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.campaign_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.tr(
                        isArabic,
                        'إرسال إشعار للطلاب',
                        'Send Alert to Students',
                      ),
                      style: TextStyle(
                        color: headingColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _AudienceModeChip(
                      label: AppStrings.tr(
                        isArabic,
                        'جميع الطلاب',
                        'All Students',
                      ),
                      icon: Icons.groups_rounded,
                      selected: _broadcastAll,
                      isDark: isDark,
                      onTap: () => setState(() => _broadcastAll = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AudienceModeChip(
                      label: AppStrings.tr(
                        isArabic,
                        'طالب محدد',
                        'Specific User',
                      ),
                      icon: Icons.person_pin_outlined,
                      selected: !_broadcastAll,
                      isDark: isDark,
                      onTap: () => setState(() => _broadcastAll = false),
                    ),
                  ),
                ],
              ),
              if (!_broadcastAll) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: currentSelectedUid,
                  isExpanded: true,
                  dropdownColor:
                      isDark ? AppColors.cardSurface : AppColors.lightSurface,
                  style: TextStyle(color: bodyColor, fontSize: 13.5),
                  hint: Text(
                    AppStrings.tr(
                      isArabic,
                      'اختر الطالب المستلم',
                      'Select recipient student',
                    ),
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderCol),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderCol),
                    ),
                  ),
                  items: users
                      .map(
                        (u) => DropdownMenuItem<String>(
                          value: u.uid,
                          child: Text(
                            u.department.isNotEmpty
                                ? '${u.name} (${u.department})'
                                : '${u.name} (${u.email})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedUserUid = v),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                AppStrings.tr(isArabic, 'قوالب سريعة:', 'Quick templates:'),
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: templates.map((tpl) {
                  final (label, tTitle, tBody) = tpl;
                  return ActionChip(
                    backgroundColor: inputFill,
                    side: BorderSide(color: borderCol),
                    label: Text(
                      label,
                      style: TextStyle(
                        color: bodyColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      _notifTitleCtrl.text = tTitle;
                      _notifBodyCtrl.text = tBody;
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notifTitleCtrl,
                style: TextStyle(color: bodyColor),
                decoration: InputDecoration(
                  labelText:
                      AppStrings.tr(isArabic, 'عنوان الإشعار', 'Title'),
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: inputFill,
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
              const SizedBox(height: 12),
              TextField(
                controller: _notifBodyCtrl,
                maxLines: 3,
                style: TextStyle(color: bodyColor),
                decoration: InputDecoration(
                  labelText:
                      AppStrings.tr(isArabic, 'نص الإشعار', 'Message Body'),
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: inputFill,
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
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _sendingNotif
                    ? null
                    : () => _sendAdminAlert(isArabic, users),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandTeal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _sendingNotif
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  AppStrings.tr(isArabic, 'إرسال الإشعار الآن', 'Send Alert Now'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          AppStrings.tr(
            isArabic,
            'سجل الإشعارات المرسلة',
            'Sent Notifications Log',
          ),
          style: TextStyle(
            color: headingColor,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<AppNotification>>(
          stream: repo.watchAdminNotifications(),
          builder: (context, snap) {
            final sent = snap.data ?? const <AppNotification>[];
            if (sent.isEmpty) {
              return MafqoodSurfaceCard(
                padding: const EdgeInsets.all(18),
                child: Text(
                  AppStrings.tr(
                    isArabic,
                    'لم يتم إرسال إشعارات إدارية بعد.',
                    'No admin notifications sent yet.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedColor, fontSize: 13),
                ),
              );
            }

            return Column(
              children: sent.map((n) {
                final targetUser = users
                    .where((u) => u.uid == n.userId)
                    .map((u) => u.name)
                    .firstOrNull;
                final recipientLabel = n.userId == 'all'
                    ? AppStrings.tr(isArabic, 'جميع الطلاب', 'All Students')
                    : (targetUser ?? n.userId);

                return MafqoodSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.localizedTitle(isArabic),
                              style: TextStyle(
                                color: headingColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.brandTeal.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              recipientLabel,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n.localizedBody(isArabic),
                        style: TextStyle(color: mutedColor, fontSize: 12.5),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
      ),
    );
  }
}

class _AudienceModeChip extends StatelessWidget {
  const _AudienceModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppColors.brandTeal
        : (isDark ? AppColors.elevatedContainer : AppColors.lightSurfaceVariant);
    final border = selected
        ? AppColors.brandTeal
        : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
    final fg = selected
        ? Colors.white
        : (isDark ? AppColors.textLightLabel : AppColors.textDarkSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  final String label;
  final int value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return MafqoodSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: TextStyle(
              color:
                  isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color:
                  isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeAdminPasscodeDialog extends StatefulWidget {
  const _ChangeAdminPasscodeDialog({
    required this.isArabic,
    required this.isDark,
  });

  final bool isArabic;
  final bool isDark;

  @override
  State<_ChangeAdminPasscodeDialog> createState() =>
      _ChangeAdminPasscodeDialogState();
}

class _ChangeAdminPasscodeDialogState extends State<_ChangeAdminPasscodeDialog> {
  final _ctrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final val = _ctrl.text.trim();
    if (val.length < 6) {
      setState(() {
        _error = AppStrings.tr(
          widget.isArabic,
          'يجب أن لا يقل الرمز عن 6 أحرف',
          'Passcode must be at least 6 characters',
        );
      });
      return;
    }
    Navigator.of(context).pop(val);
  }

  @override
  Widget build(BuildContext context) {
    final headingColor = widget.isDark
        ? AppColors.textLightHeading
        : AppColors.textDarkPrimary;
    final mutedColor = widget.isDark
        ? AppColors.textLightMuted
        : AppColors.textDarkSecondary;

    return AlertDialog(
      backgroundColor:
          widget.isDark ? AppColors.cardSurface : AppColors.lightSurface,
      title: Text(
        AppStrings.tr(
          widget.isArabic,
          'تغيير رمز لوحة الإدارة',
          'Change Admin Passcode',
        ),
        style: TextStyle(color: headingColor, fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppStrings.tr(
              widget.isArabic,
              'سيتم تشفير الرمز (SHA-256) وحفظه بأمان في إعدادات Firestore.',
              'The new passcode will be hashed (SHA-256) and stored securely in Firestore.',
            ),
            style: TextStyle(color: mutedColor, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            obscureText: _obscure,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: AppStrings.tr(
                widget.isArabic,
                'الرمز الجديد',
                'New Passcode',
              ),
              errorText: _error,
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.tr(widget.isArabic, 'إلغاء', 'Cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.brandTeal),
          child: Text(AppStrings.tr(widget.isArabic, 'حفظ', 'Save')),
        ),
      ],
    );
  }
}
