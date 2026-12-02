/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: ChatsInboxScreen — قائمة محادثات المستخدم النشطة.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/chat_message.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../navigation/app_routes.dart';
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
          AppStrings.tr(isArabic, 'المحادثات', 'Chats'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textLightHeading,
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'الإشعارات', 'Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.notifications),
            icon: const Icon(
              Icons.notifications_outlined,
              color: AppColors.tealTextIcon,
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
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 40,
                          color: AppColors.tealTextIcon,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.tr(
                            isArabic,
                            'سجل الدخول لعرض محادثاتك',
                            'Sign in to view your chats',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textLightHeading,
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
                              const Icon(
                                Icons.forum_outlined,
                                size: 44,
                                color: AppColors.textLightMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'لا توجد محادثات حتى الآن',
                                  'No conversations yet',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textLightHeading,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppStrings.tr(
                                  isArabic,
                                  'افتح أي بلاغ واضغط "تواصل بأمان" لبدء محادثة.',
                                  'Open any report and tap "Contact Safely" to start chatting.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textLightMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: threads.length,
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      final peerName = thread.peerNameFor(
                        currentUid,
                        fallback: AppStrings.tr(
                          isArabic,
                          'مستخدم مفقود',
                          'Mafqood User',
                        ),
                      );
                      final peerId = thread.peerIdFor(currentUid) ?? '';
                      final itemTitle = thread.itemTitle.isNotEmpty
                          ? thread.itemTitle
                          : AppStrings.tr(isArabic, 'بلاغ مفقود', 'Report');
                      final dt = thread.lastMessageTime;
                      final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
                      final minStr = dt.minute.toString().padLeft(2, '0');
                      final period = dt.hour >= 12
                          ? (isArabic ? 'م' : 'PM')
                          : (isArabic ? 'ص' : 'AM');
                      final timeStr = '$hour12:$minStr $period';

                      return SmoothListEntry(
                        index: index,
                        child: MafqoodSurfaceCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          onTap: () {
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
                              Container(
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
                                child: Center(
                                  child: Text(
                                    peerName.isNotEmpty
                                        ? peerName.characters.first.toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppColors.tealTextIcon,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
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
                                            peerName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.textLightHeading,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          timeStr,
                                          style: const TextStyle(
                                            color: AppColors.textLightMuted,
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
                                      style: const TextStyle(
                                        color: AppColors.tealTextIcon,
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
                                        style: const TextStyle(
                                          color: AppColors.textLightLabel,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textLightMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
