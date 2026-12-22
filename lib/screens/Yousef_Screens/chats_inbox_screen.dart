/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: ChatsInboxScreen — قائمة محادثات المستخدم النشطة.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_user.dart';
import '../../core/models/chat_message.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/mafqood_network_image.dart';
import 'widgets/smart_ui_kit.dart';

/// Displays all active in-app chats for the currently signed-in user.
class ChatsInboxScreen extends StatelessWidget {
  const ChatsInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUser = context.watch<AuthRepository>().currentUser;
    final currentUid = currentUser?.uid ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final bodyLabelColor =
        isDark ? AppColors.textLightLabel : AppColors.textDarkSecondary;
    final accentIconColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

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
          AppStrings.tr(isArabic, 'المحادثات', 'Chats'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: headingColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: Icon(
              Icons.notifications_outlined,
              color: accentIconColor,
            ),
          ),
        ],
      ),
      body: MafqoodScreenBackdrop(
        child: currentUid.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: MafqoodSurfaceCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 40,
                          color: accentIconColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.tr(
                            isArabic,
                            'سجل الدخول لعرض محادثاتك',
                            'Sign in to view your chats',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: headingColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : StreamBuilder<List<ChatThread>>(
                stream: repo.watchChats(currentUid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.tealTextIcon,
                      ),
                    );
                  }

                  final threads = snapshot.data ?? const <ChatThread>[];
                  if (threads.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: MafqoodSurfaceCard(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.forum_outlined,
                                size: 44,
                                color: mutedColor,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'لسه مفيش شات بينكم دلوقتي',
                                  'No conversations yet',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: headingColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'افتح أي بلاغ واضغط «تواصل بأمان» وابدأ الكلام على طول',
                                  'Open any report and tap "Contact Safely" to start chatting.',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return StreamBuilder<List<AppUser>>(
                    stream: repo.watchUsers(),
                    builder: (context, usersSnap) {
                      final usersById = <String, AppUser>{
                        for (final u in (usersSnap.data ?? const <AppUser>[]))
                          u.uid: u,
                      };

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        itemCount: threads.length,
                        itemBuilder: (context, index) {
                          final thread = threads[index];
                          final peerId = thread.peerIdFor(currentUid) ?? '';
                          final peerUser = usersById[peerId];
                          final liveUserName = (peerUser?.name ?? '').trim();
                          final rawPeerName = (liveUserName.isNotEmpty &&
                                  liveUserName != 'مستخدم مفقود')
                              ? liveUserName
                              : thread.peerNameFor(
                                  currentUid,
                                  fallback: AppStrings.tr(
                                    isArabic,
                                    'طالب السلاب',
                                    'Student',
                                  ),
                                );
                          final peerName = rawPeerName;
                          final peerAvatar = peerUser?.avatarUrl;
                          final isPeerOnline = peerUser != null &&
                              peerUser.isOnline &&
                              (peerUser.lastSeen == null ||
                                  DateTime.now()
                                          .difference(peerUser.lastSeen!)
                                          .inMinutes
                                          .abs() <=
                                      10);
                          final unreadCount = thread.unreadCountFor(currentUid);
                          final hasUnread = unreadCount > 0;
                          final itemTitle = thread.itemTitle.isNotEmpty
                              ? thread.itemTitle
                              : AppStrings.tr(isArabic, 'بلاغ مفقود', 'Report');
                          final timeStr = AppStrings.formatTime12h(
                            thread.lastMessageTime,
                            isArabic,
                          );

                          return SmoothListEntry(
                            index: index,
                            child: MafqoodSurfaceCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              borderColor: hasUnread
                                  ? AppColors.brandTeal.withValues(alpha: 0.55)
                                  : null,
                              onTap: () {
                                repo.markChatAsRead(thread.id, currentUid);
                                Navigator.of(context).pushNamed(
                                  AppRoutes.safeChat,
                                  arguments: {
                                    'chatId': thread.id,
                                    'peerName': peerName,
                                    'peerUserId': peerId,
                                    'itemTitle': itemTitle,
                                  },
                                );
                              },
                              child: Row(
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.tealTextIcon
                                                .withValues(alpha: 0.14),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.tealTextIcon
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: peerAvatar != null &&
                                                  peerAvatar.isNotEmpty
                                              ? MafqoodNetworkImage(
                                                  source: peerAvatar,
                                                  fit: BoxFit.cover,
                                                  fallback: Center(
                                                    child: Text(
                                                      peerName.isNotEmpty
                                                          ? peerName
                                                              .characters.first
                                                              .toUpperCase()
                                                          : '?',
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .tealTextIcon,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 18,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : Center(
                                                  child: Text(
                                                    peerName.isNotEmpty
                                                        ? peerName
                                                            .characters.first
                                                            .toUpperCase()
                                                        : '?',
                                                    style: const TextStyle(
                                                      color: AppColors
                                                          .tealTextIcon,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 18,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ),
                                      if (isPeerOnline)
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
                                                color: isDark
                                                    ? AppColors.cardSurface
                                                    : AppColors.lightSurface,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (hasUnread)
                                        Positioned(
                                          top: -1,
                                          right: -1,
                                          child: Container(
                                            width: 13,
                                            height: 13,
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
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                peerName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: headingColor,
                                                  fontWeight: hasUnread
                                                      ? FontWeight.w800
                                                      : FontWeight.w700,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              timeStr,
                                              style: TextStyle(
                                                color: hasUnread
                                                    ? accentIconColor
                                                    : mutedColor,
                                                fontWeight: hasUnread
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          itemTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: accentIconColor,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (thread.lastMessage.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            thread.lastMessage,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: hasUnread
                                                  ? headingColor
                                                  : bodyLabelColor,
                                              fontWeight: hasUnread
                                                  ? FontWeight.w700
                                                  : FontWeight.w400,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (hasUnread)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.brandTeal,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        unreadCount > 99 ? '99+' : '$unreadCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    )
                                  else
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: mutedColor,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
