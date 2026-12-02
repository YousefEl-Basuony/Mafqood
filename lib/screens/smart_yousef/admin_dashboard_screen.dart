/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: AdminDashboardScreen — لوحة تحكم الإدارة المتكاملة (البلاغات + المستخدمين + إرسال الإشعارات).
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_user.dart';
import '../../core/models/report_item.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/mafqood_repository.dart';
import 'widgets/smart_ui_kit.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();
  String _selectedTargetUid = 'all';
  bool _sendingNotif = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast(bool isArabic) async {
    final title = _notifTitleCtrl.text.trim();
    final body = _notifBodyCtrl.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.tr(
              isArabic,
              'يرجى كتابة عنوان ونص الإشعار',
              'Please enter notification title and body',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _sendingNotif = true);
    try {
      await context.read<MafqoodRepository>().sendAdminNotification(
            targetUserId: _selectedTargetUid,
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
            AppStrings.tr(
              isArabic,
              'تم إرسال الإشعار بنجاح!',
              'Notification sent successfully!',
            ),
            style: const TextStyle(
              color: AppColors.darkContrast,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingNotif = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textLightHeading,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'لوحة الإدارة', 'Admin Dashboard'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightHeading,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.tealTextIcon,
          labelColor: AppColors.tealTextIcon,
          unselectedLabelColor: AppColors.textLightMuted,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(text: AppStrings.tr(isArabic, 'البلاغات', 'Reports')),
            Tab(text: AppStrings.tr(isArabic, 'المستخدمون', 'Users')),
            Tab(text: AppStrings.tr(isArabic, 'إرسال إشعار', 'Notify')),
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
                      repo,
                      allReports,
                      allUsers.length,
                    ),
                    _buildUsersTab(context, isArabic, allUsers),
                    _buildNotifyTab(context, isArabic, allUsers),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildReportsTab(
    BuildContext context,
    bool isArabic,
    MafqoodRepository repo,
    List<ReportItem> all,
    int usersCount,
  ) {
    final activeCount = all
        .where((r) => r.isApproved && r.status != ReportStatus.found)
        .length;
    final resolvedCount =
        all.where((r) => r.status == ReportStatus.found).length;
    final pendingCount = all.where((r) => !r.isApproved).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'النشطة', 'Active'),
                value: activeCount,
                color: AppColors.tealTextIcon,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المكتملة', 'Resolved'),
                value: resolvedCount,
                color: AppColors.foundEmeraldText,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المعلقة', 'Pending'),
                value: pendingCount,
                color: AppColors.lostAmberText,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: AppStrings.tr(isArabic, 'المسجلون', 'Users'),
                value: usersCount,
                color: AppColors.matchBadgeText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.tr(
                isArabic,
                'جميع البلاغات والمفقودات المنشورة',
                'All Reports & Published Posts',
              ),
              style: const TextStyle(
                color: AppColors.textLightHeading,
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
              ),
            ),
            Text(
              '${all.length}',
              style: const TextStyle(
                color: AppColors.textLightMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (all.isEmpty)
          MafqoodSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              AppStrings.tr(
                isArabic,
                'لا توجد بلاغات مسجلة حتى الآن.',
                'No reports found yet.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textLightMuted),
            ),
          )
        else
          ...all.asMap().entries.map((entry) {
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
                            color: statusColor.withValues(alpha: 0.16),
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
                            style: const TextStyle(
                              color: AppColors.textLightMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.title,
                      style: const TextStyle(
                        color: AppColors.textLightHeading,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLightLabel,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.tealTextIcon,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            report.location,
                            style: const TextStyle(
                              color: AppColors.textLightMuted,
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
                                foregroundColor: AppColors.darkContrast,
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
                                foregroundColor: AppColors.foundEmeraldText,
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
                            onPressed: () => repo.deleteReport(report.id),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.deleteRoseText,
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
    );
  }

  Widget _buildUsersTab(
    BuildContext context,
    bool isArabic,
    List<AppUser> users,
  ) {
    if (users.isEmpty) {
      return Center(
        child: MafqoodSurfaceCard(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          child: Text(
            AppStrings.tr(
              isArabic,
              'لا يوجد مستخدمون مسجلون حتى الآن.',
              'No registered users yet.',
            ),
            style: const TextStyle(color: AppColors.textLightMuted),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      itemBuilder: (context, idx) {
        final u = users[idx];
        return SmoothListEntry(
          index: idx,
          child: MafqoodSurfaceCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.brandTeal.withValues(alpha: 0.16),
                  child: Icon(
                    u.isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.person_outline_rounded,
                    color: AppColors.tealTextIcon,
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
                              style: const TextStyle(
                                color: AppColors.textLightHeading,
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
                              child: const Text(
                                'Admin',
                                style: TextStyle(
                                  color: AppColors.tealTextIcon,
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
                        style: const TextStyle(
                          color: AppColors.textLightMuted,
                          fontSize: 12,
                        ),
                      ),
                      if (u.phone.isNotEmpty || u.department.isNotEmpty)
                        Text(
                          [
                            if (u.phone.isNotEmpty) u.phone,
                            if (u.department.isNotEmpty) u.department,
                          ].join(' • '),
                          style: const TextStyle(
                            color: AppColors.textLightSubtle,
                            fontSize: 11.5,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.tr(
                    isArabic,
                    'إرسال إشعار لهذا المستخدم',
                    'Notify this user',
                  ),
                  onPressed: () {
                    setState(() => _selectedTargetUid = u.uid);
                    _tabController.animateTo(2);
                  },
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.tealTextIcon,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotifyTab(
    BuildContext context,
    bool isArabic,
    List<AppUser> users,
  ) {
    final validTarget = _selectedTargetUid == 'all' ||
        users.any((u) => u.uid == _selectedTargetUid);
    final dropdownValue = validTarget ? _selectedTargetUid : 'all';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MafqoodSurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.tr(
                  isArabic,
                  'إرسال إشعار للمستخدمين',
                  'Send Notification',
                ),
                style: const TextStyle(
                  color: AppColors.textLightHeading,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: dropdownValue,
                dropdownColor: AppColors.cardSurface,
                style: const TextStyle(color: AppColors.textLightBody),
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isArabic, 'المستلم', 'Recipient'),
                  filled: true,
                  fillColor: AppColors.elevatedContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.darkBorder),
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text(
                      AppStrings.tr(
                        isArabic,
                        'جميع المستخدمين (Broadcast)',
                        'All Users (Broadcast)',
                      ),
                    ),
                  ),
                  ...users.map(
                    (u) => DropdownMenuItem(
                      value: u.uid,
                      child: Text('${u.name} (${u.email})'),
                    ),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedTargetUid = v);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notifTitleCtrl,
                style: const TextStyle(color: AppColors.textLightBody),
                decoration: InputDecoration(
                  labelText:
                      AppStrings.tr(isArabic, 'عنوان الإشعار', 'Title'),
                  filled: true,
                  fillColor: AppColors.elevatedContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.darkBorder),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notifBodyCtrl,
                maxLines: 3,
                style: const TextStyle(color: AppColors.textLightBody),
                decoration: InputDecoration(
                  labelText:
                      AppStrings.tr(isArabic, 'نص الإشعار', 'Message Body'),
                  filled: true,
                  fillColor: AppColors.elevatedContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.darkBorder),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed:
                    _sendingNotif ? null : () => _sendBroadcast(isArabic),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandTeal,
                  foregroundColor: AppColors.darkContrast,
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
                          color: AppColors.darkContrast,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  AppStrings.tr(isArabic, 'إرسال الإشعار', 'Send Notification'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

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
            style: const TextStyle(
              color: AppColors.textLightHeading,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textLightMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
