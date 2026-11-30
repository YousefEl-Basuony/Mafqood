/// شاشة مشتركة: SettingsScreen — الإعدادات بألوان Mafqood الرسمية.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../ui/widgets/mafqood_glass_background.dart';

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
          padding: const EdgeInsets.all(16),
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
                      ? Icons.light_mode_outlined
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
            padding: const EdgeInsets.all(14),
            children: [
              _TeamMemberItem(
                name: 'يوسف محمد البسيوني (Yousef Mohamed El-Basuony)',
                role: AppStrings.tr(
                  isArabic,
                  'قائد الفريق والباك إند والمطابقة الذكية',
                  'Team Lead, Architecture & Smart Backend',
                ),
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
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
              Divider(height: 18, color: borderColor),
              Row(
                children: [
                  const Icon(
                    Icons.mail_outline_rounded,
                    size: 18,
                    color: AppColors.tealTextIcon,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppStrings.tr(
                      isArabic,
                      'التواصل: contact@mafqood.app',
                      'Contact: contact@mafqood.app',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: titleColor,
                    ),
                  ),
                ],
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _TeamMemberItem extends StatelessWidget {
  const _TeamMemberItem({
    required this.name,
    required this.role,
    required this.titleColor,
    required this.subtitleColor,
  });

  final String name;
  final String role;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          role,
          style: TextStyle(fontSize: 12, color: subtitleColor),
        ),
      ],
    );
  }
}
