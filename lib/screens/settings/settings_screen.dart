/// شاشة مشتركة: SettingsScreen — الإعدادات بألوان Mafqood الرسمية.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/app_update_service.dart';
import '../../ui/widgets/app_update_dialog.dart';
import '../../ui/widgets/mafqood_glass_background.dart';
import '../../ui/widgets/mafqood_logo.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsManager>();
    final savedAccounts = context.watch<SavedAccountManager>();
    final auth = context.read<AuthRepository>();
    final isArabic = settings.isArabic;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.bgTop : AppColors.lightBackground;
    final cardColor = isDark ? AppColors.cardSurface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final titleColor =
    isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final subtitleColor =
    isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;

    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: isDark,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.transparent : bgColor,
        foregroundColor: titleColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          AppStrings.tr(isArabic, 'الإعدادات', 'Settings'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: titleColor,
          ),
        ),
      ),
      body: _buildBody(
        isDark: isDark,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _SectionTitle(
              title: AppStrings.tr(isArabic, 'التفضيلات', 'Preferences'),
              color: subtitleColor,
            ),
            const SizedBox(height: 8),
            _SettingsGroupCard(
              cardColor: cardColor,
              borderColor: borderColor,
              children: [
                SwitchListTile.adaptive(
                  value: settings.notificationsEnabled,
                  onChanged: settings.toggleNotifications,
                  activeThumbColor: AppColors.brandTeal,
                  secondary: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.tealTextIcon,
                  ),
                  title: Text(
                    AppStrings.tr(isArabic, 'تفعيل الإشعارات', 'Notifications'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  subtitle: Text(
                    AppStrings.tr(
                      isArabic,
                      'تنبيهات التطابقات الذكية والرسائل',
                      'Smart match & chat alerts',
                    ),
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                ),
                Divider(height: 1, color: borderColor),
                SwitchListTile.adaptive(
                  value: !settings.isDarkMode,
                  onChanged: (val) => settings.toggleDarkMode(!val),
                  activeThumbColor: AppColors.brandTeal,
                  secondary: Icon(
                    settings.isDarkMode
                        ? Icons.dark_mode_outlined
                        : Icons.wb_sunny_rounded,
                    color: settings.isDarkMode
                        ? AppColors.tealTextIcon
                        : AppColors.lostAmberTint,
                  ),
                  title: Text(
                    AppStrings.tr(isArabic, 'الوضع الفاتح', 'Light Mode'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  subtitle: Text(
                    AppStrings.tr(
                      isArabic,
                      settings.isDarkMode
                          ? 'مطفأ (الوضع الليلي مفعّل)'
                          : 'مفعّل',
                      settings.isDarkMode
                          ? 'Off (Dark Mode active)'
                          : 'Enabled',
                    ),
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: const Icon(
                    Icons.language_rounded,
                    color: AppColors.tealTextIcon,
                  ),
                  title: Text(
                    AppStrings.tr(isArabic, 'اللغة', 'Language'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  subtitle: Text(
                    isArabic ? 'العربية (RTL)' : 'English (LTR)',
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                  trailing: OutlinedButton(
                    onPressed: settings.toggleLanguage,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.tealTextIcon,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      isArabic ? 'English' : 'العربية',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Divider(height: 1, color: borderColor),
                _UpdateCheckTile(
                  isArabic: isArabic,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              ],
            ),
            const SizedBox(height: 20),
            _SectionTitle(
              title: AppStrings.tr(
                isArabic,
                'الحسابات المحفوظة',
                'Saved Accounts',
              ),
              color: subtitleColor,
            ),
            const SizedBox(height: 8),
            _SettingsGroupCard(
              cardColor: cardColor,
              borderColor: borderColor,
              children: savedAccounts.savedAccounts.asMap().entries.map((entry) {
                final idx = entry.key;
                final acc = entry.value;
                final isActive = auth.currentUser?.uid == acc.uid;
                return Column(
                  children: [
                    if (idx > 0) Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                        AppColors.brandTeal.withValues(alpha: 0.16),
                        child: Icon(
                          acc.isAdmin
                              ? Icons.admin_panel_settings_outlined
                              : Icons.person_outline_rounded,
                          color: AppColors.tealTextIcon,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        acc.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: titleColor,
                        ),
                      ),
                      subtitle: Text(
                        '${acc.email} • ${acc.isAdmin ? "Admin" : "User"}',
                        style: TextStyle(fontSize: 11.5, color: subtitleColor),
                      ),
                      trailing: isActive
                          ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.foundEmeraldTint
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppStrings.tr(isArabic, 'نشط', 'Active'),
                          style: const TextStyle(
                            color: AppColors.foundEmeraldText,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      )
                          : TextButton(
                        onPressed: () async {
                          await savedAccounts.setActiveAccount(acc.uid);
                          await auth.switchUser(acc);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'تم التبديل إلى ${acc.name}',
                                  'Switched to ${acc.name}',
                                ),
                              ),
                            ),
                          );
                        },
                        child: Text(
                          AppStrings.tr(isArabic, 'تبديل', 'Switch'),
                          style: const TextStyle(
                            color: AppColors.tealTextIcon,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _SectionTitle(
              title: AppStrings.tr(isArabic, 'عن تطبيق مفقود', 'About Mafqood'),
              color: subtitleColor,
            ),
            const SizedBox(height: 8),
            _SettingsGroupCard(
              cardColor: cardColor,
              borderColor: borderColor,
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const MafqoodLogo(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'مفقود | Mafqood',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.brandTeal
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'v1.0.0',
                                  style: TextStyle(
                                    color: AppColors.tealTextIcon,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.tr(
                              isArabic,
                              'منصة ذكية للإبلاغ عن المفقودات والمعثورات',
                              'AI-Powered Lost & Found Ecosystem',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.tealTextIcon,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.tr(
                    isArabic,
                    'تطبيق مفقود هو حل تقني متكامل يهدف لمساعدة الطلاب والمجتمع في استرجاع مقتنياتهم المفقودة بسرعة وأمان، باستخدام خوارزميات المطابقة الذكية لتحليل المواصفات والصور والموقع الجغرافي، مع نظام محادثة آمن يحافظ على خصوصية المستخدمين.',
                    'Mafqood is a smart community platform built to help people recover lost belongings quickly and securely. It leverages AI-driven Smart Matching across descriptions, categories, and locations, paired with an encrypted Safe Chat to protect user privacy.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.55,
                    color: subtitleColor,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FeatureChip(
                      label: AppStrings.tr(isArabic, 'مطابقة ذكية AI', 'AI Matching'),
                    ),
                    _FeatureChip(
                      label: AppStrings.tr(isArabic, 'محادثة آمنة', 'Safe Chat'),
                    ),
                    _FeatureChip(
                      label: AppStrings.tr(isArabic, 'بحث متقدم', 'Smart Search'),
                    ),
                  ],
                ),
                Divider(height: 24, color: borderColor),
                Text(
                  AppStrings.tr(isArabic, 'فريق التطوير', 'Development Team'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 12),
                _TeamMemberItem(
                  name: 'يوسف محمد البسيوني (Yousef Mohamed El-Basuony)',
                  role: AppStrings.tr(
                    isArabic,
                    'قائد الفريق والباك إند والمطابقة الذكية',
                    'Team Lead, Architecture & Smart Backend',
                  ),
                  badge: 'Lead',
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
                Divider(height: 18, color: borderColor),
                _TeamMemberItem(
                  name: 'عبدالرحمن محمد (Abdelrahman Mohamed)',
                  role: AppStrings.tr(
                    isArabic,
                    'واجهات البلاغات والبحث ومشارك الباك إند',
                    'Reports & Search UI + Backend Co-developer',
                  ),
                  badge: 'Core Dev',
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
                Divider(height: 18, color: borderColor),
                _TeamMemberItem(
                  name: 'محمود أبو النادي (Mahmoud Abo El-Nady)',
                  role: AppStrings.tr(
                    isArabic,
                    'واجهات الدخول والبروفايل',
                    'Auth & Profile UI',
                  ),
                  badge: 'UI Dev',
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
                Divider(height: 22, color: borderColor),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                      const ClipboardData(text: 'contact@mafqood.app'),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppColors.brandTeal,
                        content: Text(
                          AppStrings.tr(
                            isArabic,
                            'تم نسخ البريد الإلكتروني: contact@mafqood.app',
                            'Copied email: contact@mafqood.app',
                          ),
                          style: const TextStyle(
                            color: AppColors.darkContrast,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.mail_outline_rounded,
                          size: 18,
                          color: AppColors.tealTextIcon,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'contact@mafqood.app',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: titleColor,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: subtitleColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody({required bool isDark, required Widget child}) {
    if (!isDark) return child;
    return MafqoodGlassBackground(child: SafeArea(child: child));
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({
    required this.cardColor,
    required this.borderColor,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  final Color cardColor;
  final Color borderColor;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.brandTeal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.brandTeal.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.tealTextIcon,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TeamMemberItem extends StatelessWidget {
  const _TeamMemberItem({
    required this.name,
    required this.role,
    required this.badge,
    required this.titleColor,
    required this.subtitleColor,
  });

  final String name;
  final String role;
  final String badge;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.brandTeal.withValues(alpha: 0.16),
          child: Text(
            name.isNotEmpty ? name[0] : 'M',
            style: const TextStyle(
              color: AppColors.tealTextIcon,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandTeal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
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
                role,
                style: TextStyle(fontSize: 12, color: subtitleColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UpdateCheckTile extends StatefulWidget {
  const _UpdateCheckTile({
    required this.isArabic,
    required this.titleColor,
    required this.subtitleColor,
  });

  final bool isArabic;
  final Color titleColor;
  final Color subtitleColor;

  @override
  State<_UpdateCheckTile> createState() => _UpdateCheckTileState();
}

class _UpdateCheckTileState extends State<_UpdateCheckTile> {
  bool _checking = false;
  String _currentVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    AppUpdateService.instance.getInstalledInfo().then((info) {
      if (mounted) setState(() => _currentVersion = info.versionName);
    });
  }

  Future<void> _checkNow() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final info = await AppUpdateService.instance.checkForUpdate(manual: true);
      if (!mounted) return;
      if (info != null) {
        await AppUpdateDialog.show(context, info, isArabic: widget.isArabic);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.brandTeal,
            content: Text(
              AppStrings.tr(
                widget.isArabic,
                'إنت على أحدث نسخة بالفعل (v$_currentVersion)',
                'You are already on the latest version (v$_currentVersion)',
              ),
              style: const TextStyle(
                color: AppColors.darkContrast,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: _checking ? null : _checkNow,
      leading: const Icon(
        Icons.system_update_rounded,
        color: AppColors.tealTextIcon,
      ),
      title: Text(
        AppStrings.tr(
          widget.isArabic,
          'تحديثات التطبيق',
          'App Updates',
        ),
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: widget.titleColor,
        ),
      ),
      subtitle: Text(
        AppStrings.tr(
          widget.isArabic,
          'النسخة الحالية v$_currentVersion • فحص تلقائي من GitHub',
          'Current v$_currentVersion • GitHub Releases OTA',
        ),
        style: TextStyle(fontSize: 12, color: widget.subtitleColor),
      ),
      trailing: _checking
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.tealTextIcon,
              ),
            )
          : TextButton(
              onPressed: _checkNow,
              child: Text(
                AppStrings.tr(widget.isArabic, 'فحص', 'Check'),
                style: const TextStyle(
                  color: AppColors.tealTextIcon,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}