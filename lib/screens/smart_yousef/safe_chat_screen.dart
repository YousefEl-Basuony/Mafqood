/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: SafeChatScreen — تصميم Production متكامل مع Empty State مرسوم وردود سريعة.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/chat_message.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import 'widgets/smart_ui_kit.dart';

class SafeChatScreen extends StatefulWidget {
  const SafeChatScreen({
    super.key,
    required this.chatId,
    required this.peerName,
    required this.peerUserId,
    required this.itemTitle,
  });

  final String chatId;
  final String peerName;
  final String peerUserId;
  final String itemTitle;

  @override
  State<SafeChatScreen> createState() => _SafeChatScreenState();
}

class _SafeChatScreenState extends State<SafeChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? quickText]) async {
    final text = (quickText ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;
    if (quickText == null) _msgCtrl.clear();

    final auth = context.read<AuthRepository>();
    final repo = context.read<MafqoodRepository>();
    final user = auth.currentUser;

    final msg = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      chatId: widget.chatId,
      senderId: user?.uid ?? 'guest',
      senderName: user?.name ?? 'مستخدم مفقود',
      text: text,
      timestamp: DateTime.now(),
    );

    await repo.sendMessage(msg, receiverUserId: widget.peerUserId);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 90,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUid = context.watch<AuthRepository>().currentUser?.uid ?? '';

    final quickReplies = isArabic
        ? const [
            (Icons.location_on_outlined, 'ممكن نتقابل فين؟', false),
            (Icons.description_outlined, 'محتاج تفاصيل أكتر', false),
            (Icons.check_circle_outline_rounded, 'تم التسليم', true),
          ]
        : const [
            (Icons.location_on_outlined, 'Where to meet?', false),
            (Icons.description_outlined, 'Need more details', false),
            (Icons.check_circle_outline_rounded, 'Handed over', true),
          ];

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textLightHeading,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.tealTextIcon, width: 1.5),
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.cardSurface,
                child: Text(
                  widget.peerName.isNotEmpty ? widget.peerName[0] : 'م',
                  style: const TextStyle(
                    color: AppColors.tealTextIcon,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textLightHeading,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.foundEmeraldTint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppStrings.tr(isArabic, 'متصل الآن', 'Online'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.foundEmeraldText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.elevatedContainer.withValues(alpha: 0.72),
                border: const Border(
                  top: BorderSide(color: AppColors.darkBorder),
                  bottom: BorderSide(color: AppColors.darkBorder),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: AppColors.tealTextIcon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.itemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLightBody,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: repo.watchMessages(widget.chatId),
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? [];
                  if (messages.isEmpty) {
                    return _EmptyChatIllustration(isArabic: isArabic);
                  }

                  return ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == currentUid;

                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, child) => Opacity(
                          opacity: val,
                          child: Transform.translate(
                            offset: Offset(0, 10 * (1 - val)),
                            child: child,
                          ),
                        ),
                        child: Align(
                          alignment: isMe
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                            ),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: isMe
                                  ? const LinearGradient(
                                      colors: [
                                        AppColors.outgoingChatStart,
                                        AppColors.outgoingChatEnd,
                                      ],
                                    )
                                  : null,
                              color: isMe ? null : AppColors.cardSurface,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(isMe ? 16 : 4),
                                bottomRight: Radius.circular(isMe ? 4 : 16),
                              ),
                              border: isMe
                                  ? null
                                  : Border.all(color: AppColors.darkBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.text,
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                    fontSize: 13.5,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isMe
                                            ? AppColors.textLightLabel
                                            : AppColors.textLightSubtle,
                                      ),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.done_all_rounded,
                                        size: 13,
                                        color: AppColors.mintHighlight,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: quickReplies.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final (icon, text, isAccent) = quickReplies[idx];
                  return InkWell(
                    onTap: () => _send(text),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.chipSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isAccent
                              ? AppColors.brandTeal.withValues(alpha: 0.65)
                              : AppColors.darkBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 15,
                            color: isAccent
                                ? AppColors.tealTextIcon
                                : AppColors.textLightLabel,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            text,
                            style: const TextStyle(
                              color: AppColors.textLightBody,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.darkBorder),
                      ),
                      child: IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.unreadCardSurface,
                              content: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'إرفاق الصور متاح قريباً',
                                  'Image attachment coming soon',
                                ),
                                style: const TextStyle(
                                  color: AppColors.textLightHeading,
                                ),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: AppColors.textLightLabel,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        style: const TextStyle(color: AppColors.textLightBody),
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.cardSurface,
                          hintText: AppStrings.tr(
                            isArabic,
                            'اكتب رسالتك...',
                            'Type your message...',
                          ),
                          hintStyle: const TextStyle(
                            color: AppColors.textLightMuted,
                            fontSize: 13,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.darkBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.darkBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.brandTeal,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.brandTeal,
                            AppColors.brandCyanTeal,
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: () => _send(),
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.darkContrast,
                          minimumSize: const Size(46, 46),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChatIllustration extends StatefulWidget {
  const _EmptyChatIllustration({required this.isArabic});

  final bool isArabic;

  @override
  State<_EmptyChatIllustration> createState() => _EmptyChatIllustrationState();
}

class _EmptyChatIllustrationState extends State<_EmptyChatIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _floatCtrl,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -6 * _floatCtrl.value),
                child: child,
              ),
              child: SizedBox(
                width: 170,
                height: 145,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pedestal glow
                    Positioned(
                      bottom: 8,
                      child: Container(
                        width: 120,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: RadialGradient(
                            colors: [
                              AppColors.tealTextIcon.withValues(alpha: 0.35),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Back slate bubble
                    Positioned(
                      top: 10,
                      left: 18,
                      child: Container(
                        width: 88,
                        height: 62,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF364B6E), Color(0xFF22304A)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _BubbleDot(),
                            SizedBox(width: 6),
                            _BubbleDot(),
                            SizedBox(width: 6),
                            _BubbleDot(),
                          ],
                        ),
                      ),
                    ),
                    // Front teal bubble
                    Positioned(
                      bottom: 24,
                      right: 16,
                      child: Container(
                        width: 92,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.mintHighlight,
                              AppColors.brandTeal,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.brandTeal.withValues(alpha: 0.35),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _BubbleDot(color: AppColors.darkContrast),
                            SizedBox(width: 6),
                            _BubbleDot(color: AppColors.darkContrast),
                            SizedBox(width: 6),
                            _BubbleDot(color: AppColors.darkContrast),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.tr(
                widget.isArabic,
                'ابدأ المحادثة لتنسيق التسليم بأمان',
                'Start chatting to coordinate handover safely',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textLightHeading,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.tr(
                widget.isArabic,
                'يمكنك التواصل مع الطرف الآخر ومتابعة تفاصيل عملية التسليم',
                'Message the other party and track handover details',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textLightMuted,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubbleDot extends StatelessWidget {
  const _BubbleDot({this.color = AppColors.textLightHeading});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
