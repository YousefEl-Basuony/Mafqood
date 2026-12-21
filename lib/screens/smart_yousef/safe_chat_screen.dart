/// المسؤول عن الشاشة: يوسف محمد البسيوني (Yousef Mohamed El-Basuony)
/// Screen: SafeChatScreen — محادثة آمنة في الوقت الفعلي مع دعم إرسال عدة صور والرسائل الصوتية.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../../core/localization/app_strings.dart';
import '../../core/models/app_user.dart';
import '../../core/models/chat_message.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/app_settings_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mafqood_repository.dart';
import '../../ui/widgets/mafqood_network_image.dart';
import 'widgets/smart_ui_kit.dart';

class SafeChatScreen extends StatefulWidget {
  const SafeChatScreen({
    super.key,
    required this.chatId,
    required this.peerName,
    required this.peerUserId,
    required this.itemTitle,
    this.reportId = '',
  });

  final String chatId;
  final String peerName;
  final String peerUserId;
  final String itemTitle;
  final String reportId;

  @override
  State<SafeChatScreen> createState() => _SafeChatScreenState();
}

class _SafeChatScreenState extends State<SafeChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();
  final _recorder = AudioRecorder();

  bool _sendingMedia = false;
  String? _mediaProgressText;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  String? _recordingPath;
  String? _lastMarkedUnreadId;
  int _streamRetryKey = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthRepository>().currentUser?.uid ?? '';
      if (uid.isNotEmpty) {
        context.read<MafqoodRepository>().markChatAsRead(widget.chatId, uid);
      }
    });
  }

  void _scheduleMarkRead(List<ChatMessage> messages, String currentUid) {
    if (currentUid.isEmpty) return;
    final unread = messages
        .where((m) => m.senderId != currentUid && !m.isRead)
        .toList();
    if (unread.isEmpty) return;
    final newestId = unread.last.id;
    if (_lastMarkedUnreadId == newestId) return;
    _lastMarkedUnreadId = newestId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MafqoodRepository>().markChatAsRead(widget.chatId, currentUid);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? quickText]) async {
    final text = (quickText ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;

    final isArabic = context.read<AppSettingsManager>().isArabic;
    final user = context.read<AuthRepository>().currentUser;
    final repo = context.read<MafqoodRepository>();
    if (user == null) {
      _showError(
        AppStrings.tr(
          isArabic,
          'سجل الدخول أولاً لإرسال الرسائل',
          'Please sign in first to send messages',
        ),
      );
      return;
    }

    if (quickText == null) _msgCtrl.clear();

    final msg = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      chatId: widget.chatId,
      senderId: user.uid,
      senderName: user.name.isNotEmpty ? user.name : 'مستخدم مفقود',
      text: text,
      timestamp: DateTime.now(),
    );

    try {
      await repo.sendMessage(
        msg,
        receiverUserId: widget.peerUserId,
        receiverName: widget.peerName,
        itemTitle: widget.itemTitle,
        reportId: widget.reportId,
      );
      _scrollToBottom();
    } catch (e) {
      if (quickText == null && _msgCtrl.text.isEmpty) {
        _msgCtrl.text = text;
      }
      if (!mounted) return;
      _showError(
        AppStrings.tr(
          isArabic,
          'تعذر إرسال الرسالة: $e',
          'Failed to send message: $e',
        ),
      );
    }
  }

  void _showError(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _showPhotoOptions(bool isArabic, bool isDark) async {
    if (_sendingMedia) return;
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
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.collections_outlined,
                  color: AppColors.tealTextIcon,
                ),
                title: Text(
                  AppStrings.tr(
                    isArabic,
                    'اختيار صور من المعرض (صورة أو أكثر)',
                    'Choose from Gallery (1 or more)',
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSendMultipleImages();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.tealTextIcon,
                ),
                title: Text(
                  AppStrings.tr(
                    isArabic,
                    'التقاط صورة بالكاميرا',
                    'Take a Photo with Camera',
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textLightHeading
                        : AppColors.textDarkPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickCameraImage();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndSendMultipleImages() async {
    if (_sendingMedia) return;
    final isArabic = context.read<AppSettingsManager>().isArabic;
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) {
      _showError(
        AppStrings.tr(
          isArabic,
          'سجل الدخول أولاً لإرسال الصور',
          'Please sign in first to send photos',
        ),
      );
      return;
    }

    final pickedList = await _picker.pickMultiImage(
      imageQuality: 40,
      maxWidth: 720,
      limit: 5,
    );
    if (pickedList.isEmpty || !mounted) return;

    await _sendXFileList(pickedList, isArabic);
  }

  Future<void> _pickCameraImage() async {
    if (_sendingMedia) return;
    final isArabic = context.read<AppSettingsManager>().isArabic;
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) {
      _showError(
        AppStrings.tr(
          isArabic,
          'سجل الدخول أولاً لإرسال الصور',
          'Please sign in first to send photos',
        ),
      );
      return;
    }

    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 40,
      maxWidth: 720,
    );
    if (picked == null || !mounted) return;
    await _sendXFileList([picked], isArabic);
  }

  Future<void> _sendXFileList(List<XFile> files, bool isArabic) async {
    final user = context.read<AuthRepository>().currentUser;
    final repo = context.read<MafqoodRepository>();
    if (user == null) return;

    setState(() {
      _sendingMedia = true;
      _mediaProgressText = files.length > 1 ? '1/${files.length}' : null;
    });

    try {
      for (var i = 0; i < files.length; i++) {
        if (!mounted) return;
        if (files.length > 1) {
          setState(() => _mediaProgressText = '${i + 1}/${files.length}');
        }
        final bytes = await files[i].readAsBytes();
        if (!mounted) return;

        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final fileName = 'chat_${nowMs}_$i.jpg';
        final imageUrl = await repo.uploadImage(
          bytes,
          'chats/${widget.chatId}/$fileName',
        );

        final msg = ChatMessage(
          id: 'msg_${nowMs}_$i',
          chatId: widget.chatId,
          senderId: user.uid,
          senderName: user.name.isNotEmpty ? user.name : 'مستخدم مفقود',
          text: '',
          imageUrl: imageUrl,
          timestamp: DateTime.now(),
        );

        await repo.sendMessage(
          msg,
          receiverUserId: widget.peerUserId,
          receiverName: widget.peerName,
          itemTitle: widget.itemTitle,
        );
      }
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      _showError(
        AppStrings.tr(
          isArabic,
          'تعذر إرسال الصورة: $e',
          'Failed to send photo: $e',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sendingMedia = false;
          _mediaProgressText = null;
        });
      }
    }
  }

  Future<void> _startRecording() async {
    if (_isRecording || _sendingMedia) return;
    final isArabic = context.read<AppSettingsManager>().isArabic;
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) {
      _showError(
        AppStrings.tr(
          isArabic,
          'سجل الدخول أولاً لإرسال رسائل صوتية',
          'Please sign in first to send voice notes',
        ),
      );
      return;
    }

    final permitted = await _recorder.hasPermission();
    if (!permitted) {
      if (!mounted) return;
      _showError(
        AppStrings.tr(
          isArabic,
          'يرجى السماح بصلاحية الميكروفون للتسجيل',
          'Please grant microphone permission to record',
        ),
      );
      return;
    }

    final tempDir = await getTemporaryDirectory();
    final path =
        '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 32000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: path,
    );

    if (!mounted) return;
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
      _recordingPath = path;
    });

    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _recordSeconds++);
      if (_recordSeconds >= 45) {
        _stopAndSendRecording();
      }
    });
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
    final path = _recordingPath;
    if (path != null) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
      _recordingPath = null;
    });
  }

  Future<void> _stopAndSendRecording() async {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    _recordTimer = null;

    final durationSec = _recordSeconds < 1 ? 1 : _recordSeconds;
    final isArabic = context.read<AppSettingsManager>().isArabic;
    final user = context.read<AuthRepository>().currentUser;
    final repo = context.read<MafqoodRepository>();

    String? recordedPath;
    try {
      recordedPath = await _recorder.stop();
    } catch (_) {}
    recordedPath ??= _recordingPath;

    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
      _recordingPath = null;
    });

    if (recordedPath == null || user == null) return;

    setState(() => _sendingMedia = true);
    try {
      final file = File(recordedPath);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      try {
        await file.delete();
      } catch (_) {}

      if (bytes.isEmpty || !mounted) return;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final audioUrl = await repo.uploadAudio(
        bytes,
        'chats/${widget.chatId}/voice_$nowMs.m4a',
      );

      final msg = ChatMessage(
        id: 'msg_$nowMs',
        chatId: widget.chatId,
        senderId: user.uid,
        senderName: user.name.isNotEmpty ? user.name : 'مستخدم مفقود',
        text: '',
        audioUrl: audioUrl,
        audioDurationSec: durationSec,
        timestamp: DateTime.now(),
      );

      await repo.sendMessage(
        msg,
        receiverUserId: widget.peerUserId,
        receiverName: widget.peerName,
        itemTitle: widget.itemTitle,
        reportId: widget.reportId,
      );
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      _showError(
        AppStrings.tr(
          isArabic,
          'تعذر إرسال الرسالة الصوتية: $e',
          'Failed to send voice note: $e',
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 140,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _confirmDeleteMessage(
    ChatMessage msg,
    bool isArabic,
    bool isDark,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppColors.cardSurface : AppColors.lightSurface,
        title: Text(
          AppStrings.tr(isArabic, 'حذف الرسالة؟', 'Delete message?'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color:
                isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
          ),
        ),
        content: Text(
          AppStrings.tr(
            isArabic,
            'سيتم حذف هذه الرسالة من المحادثة.',
            'This message will be removed from the chat.',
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
    if (confirmed == true && mounted) {
      await context
          .read<MafqoodRepository>()
          .deleteMessage(widget.chatId, msg.id);
    }
  }

  Future<void> _confirmClearMessages(bool isArabic, bool isDark) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppColors.cardSurface : AppColors.lightSurface,
        title: Text(
          AppStrings.tr(isArabic, 'حذف جميع الرسائل؟', 'Delete all messages?'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color:
                isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary,
          ),
        ),
        content: Text(
          AppStrings.tr(
            isArabic,
            'سيتم مسح جميع الرسائل في هذه المحادثة.',
            'All messages in this conversation will be deleted.',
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
            child: Text(AppStrings.tr(isArabic, 'حذف الكل', 'Clear All')),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<MafqoodRepository>().clearChatMessages(widget.chatId);
    }
  }

  void _openImagePreview(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: MafqoodNetworkImage(
                  source: imageUrl,
                  fit: BoxFit.contain,
                  fallback: const SizedBox(
                    height: 220,
                    child: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.textLightMuted,
                        size: 48,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                onPressed: () => Navigator.pop(ctx),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<AppSettingsManager>().isArabic;
    final repo = context.watch<MafqoodRepository>();
    final currentUid = context.watch<AuthRepository>().currentUser?.uid ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final bodyColor =
        isDark ? AppColors.textLightBody : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final surfaceColor = isDark ? AppColors.cardSurface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accentColor =
        isDark ? AppColors.tealTextIcon : AppColors.brandCyanTeal;

    final quickReplies = isArabic
        ? const [
            (Icons.location_on_outlined, 'ممكن نتقابل فين؟', false),
            (Icons.photo_camera_outlined, 'معاك صورة أوضح؟', false),
            (Icons.check_circle_outline_rounded, 'تم التسليم الحمد لله', true),
          ]
        : const [
            (Icons.location_on_outlined, 'Where can we meet?', false),
            (Icons.photo_camera_outlined, 'Got a clearer photo?', false),
            (Icons.check_circle_outline_rounded, 'Handed over safely', true),
          ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgTop : AppColors.lightBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: headingColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isArabic, 'حذف الرسائل', 'Clear Messages'),
            onPressed: () => _confirmClearMessages(isArabic, isDark),
            icon: Icon(
              Icons.delete_sweep_outlined,
              color: mutedColor,
            ),
          ),
        ],
        title: StreamBuilder<List<AppUser>>(
          stream: repo.watchUsers(),
          builder: (context, userSnap) {
            final users = userSnap.data ?? const <AppUser>[];
            AppUser? peerUser;
            if (widget.peerUserId.isNotEmpty) {
              for (final u in users) {
                if (u.uid == widget.peerUserId) {
                  peerUser = u;
                  break;
                }
              }
            }
            final liveName = (peerUser?.name ?? '').trim();
            final fallbackArg = (widget.peerName.trim().isNotEmpty &&
                    widget.peerName.trim() != 'مستخدم مفقود')
                ? widget.peerName.trim()
                : AppStrings.tr(isArabic, 'طالب السلاب', 'Student');
            final displayPeerName =
                (liveName.isNotEmpty && liveName != 'مستخدم مفقود')
                    ? liveName
                    : fallbackArg;

            final isPeerOnline = peerUser != null &&
                peerUser.isOnline &&
                (peerUser.lastSeen == null ||
                    DateTime.now()
                            .difference(peerUser.lastSeen!)
                            .inMinutes
                            .abs() <=
                        10);
            final statusText = AppStrings.formatLastSeen(
              peerUser?.lastSeen,
              peerUser?.isOnline ?? false,
              isArabic,
            );
            final peerAvatar = peerUser?.avatarUrl;

            return Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accentColor, width: 1.5),
                  ),
                  child: ClipOval(
                    child: Container(
                      width: 34,
                      height: 34,
                      color: surfaceColor,
                      child: peerAvatar != null && peerAvatar.isNotEmpty
                          ? MafqoodNetworkImage(
                              source: peerAvatar,
                              fit: BoxFit.cover,
                              fallback: Center(
                                child: Text(
                                  displayPeerName.isNotEmpty
                                      ? displayPeerName.characters.first
                                          .toUpperCase()
                                      : 'S',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                displayPeerName.isNotEmpty
                                    ? displayPeerName.characters.first
                                        .toUpperCase()
                                    : 'S',
                                style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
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
                        displayPeerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: headingColor,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isPeerOnline
                                  ? AppColors.foundEmeraldTint
                                  : mutedColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: isPeerOnline
                                    ? (isDark
                                        ? AppColors.foundEmeraldText
                                        : AppColors.foundEmeraldTint)
                                    : mutedColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: MafqoodScreenBackdrop(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.elevatedContainer.withValues(alpha: 0.72)
                    : AppColors.lightSurface,
                border: Border(
                  top: BorderSide(color: borderColor),
                  bottom: BorderSide(color: borderColor),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.itemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: bodyColor,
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
                key: ValueKey(_streamRetryKey),
                stream: repo.watchMessages(widget.chatId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.tr(
                                isArabic,
                                'تعذر تحميل الرسائل: ${snapshot.error}',
                                'Could not load messages: ${snapshot.error}',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: mutedColor),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  setState(() => _streamRetryKey++),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                AppStrings.tr(
                                  isArabic,
                                  'إعادة المحاولة',
                                  'Retry',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final messages = snapshot.data ?? [];
                  _scheduleMarkRead(messages, currentUid);
                  if (messages.isEmpty) {
                    return _EmptyChatIllustration(
                      isArabic: isArabic,
                      isDark: isDark,
                    );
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
                          child: GestureDetector(
                            onLongPress: () =>
                                _confirmDeleteMessage(msg, isArabic, isDark),
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.76,
                              ),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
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
                              color: isMe ? null : surfaceColor,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(isMe ? 16 : 4),
                                bottomRight: Radius.circular(isMe ? 4 : 16),
                              ),
                              border:
                                  isMe ? null : Border.all(color: borderColor),
                              boxShadow: isDark
                                  ? null
                                  : [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (msg.imageUrl != null &&
                                    msg.imageUrl!.isNotEmpty) ...[
                                  GestureDetector(
                                    onTap: () =>
                                        _openImagePreview(msg.imageUrl!),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: MafqoodNetworkImage(
                                        source: msg.imageUrl,
                                        width: 215,
                                        height: 170,
                                        fit: BoxFit.cover,
                                        fallback: Container(
                                          width: 215,
                                          height: 120,
                                          color: isDark
                                              ? AppColors.elevatedContainer
                                              : AppColors.lightSurfaceVariant,
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            color: mutedColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (msg.text.isNotEmpty)
                                    const SizedBox(height: 6),
                                ],
                                if (msg.audioUrl != null &&
                                    msg.audioUrl!.isNotEmpty) ...[
                                  _VoiceNotePlayer(
                                    audioUrl: msg.audioUrl!,
                                    durationSec: msg.audioDurationSec ?? 0,
                                    isMe: isMe,
                                    isDark: isDark,
                                  ),
                                  if (msg.text.isNotEmpty)
                                    const SizedBox(height: 6),
                                ],
                                if (msg.text.isNotEmpty)
                                  Text(
                                    msg.text,
                                    style: TextStyle(
                                      color: isMe ? Colors.white : bodyColor,
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      AppStrings.formatTime12h(
                                        msg.timestamp,
                                        isArabic,
                                      ),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isMe
                                            ? Colors.white.withValues(alpha: 0.85)
                                            : mutedColor,
                                      ),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        msg.isRead
                                            ? Icons.done_all_rounded
                                            : Icons.done_rounded,
                                        size: 14,
                                        color: msg.isRead
                                            ? const Color(0xFFBAE6FD)
                                            : Colors.white
                                                .withValues(alpha: 0.72),
                                      ),
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () => _confirmDeleteMessage(
                                          msg,
                                          isArabic,
                                          isDark,
                                        ),
                                        child: Icon(
                                          Icons.delete_outline_rounded,
                                          size: 13,
                                          color: Colors.white
                                              .withValues(alpha: 0.70),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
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
                        color: isDark
                            ? AppColors.chipSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isAccent
                              ? AppColors.brandTeal.withValues(alpha: 0.65)
                              : borderColor,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 15,
                            color: isAccent ? accentColor : mutedColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            text,
                            style: TextStyle(
                              color: bodyColor,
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
                child: _isRecording
                    ? _buildRecordingBar(
                        isArabic,
                        surfaceColor,
                        borderColor,
                        bodyColor,
                      )
                    : _buildComposerBar(
                        isArabic,
                        isDark,
                        surfaceColor,
                        borderColor,
                        bodyColor,
                        mutedColor,
                        accentColor,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingBar(
    bool isArabic,
    Color surfaceColor,
    Color borderColor,
    Color bodyColor,
  ) {
    final mins = (_recordSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_recordSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.deleteRoseTint.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _cancelRecording,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.deleteRoseTint,
            ),
            tooltip: AppStrings.tr(isArabic, 'إلغاء', 'Cancel'),
          ),
          const Icon(
            Icons.fiber_manual_record_rounded,
            color: AppColors.deleteRoseTint,
            size: 14,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${AppStrings.tr(isArabic, 'جاري التسجيل...', 'Recording...')} $mins:$secs',
              style: TextStyle(
                color: bodyColor,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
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
              onPressed: _stopAndSendRecording,
              style: IconButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposerBar(
    bool isArabic,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color bodyColor,
    Color mutedColor,
    Color accentColor,
  ) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor),
          ),
          child: IconButton(
            tooltip: AppStrings.tr(isArabic, 'إرفاق صور', 'Attach photos'),
            onPressed: _sendingMedia
                ? null
                : () => _showPhotoOptions(isArabic, isDark),
            icon: _sendingMedia
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: accentColor,
                        ),
                      ),
                      if (_mediaProgressText != null)
                        Text(
                          _mediaProgressText!,
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            color: bodyColor,
                          ),
                        ),
                    ],
                  )
                : Icon(
                    Icons.add_photo_alternate_outlined,
                    color: mutedColor,
                    size: 20,
                  ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor),
          ),
          child: IconButton(
            tooltip: AppStrings.tr(isArabic, 'رسالة صوتية', 'Voice message'),
            onPressed: _sendingMedia ? null : _startRecording,
            icon: Icon(
              Icons.mic_none_rounded,
              color: accentColor,
              size: 21,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _msgCtrl,
            style: TextStyle(color: bodyColor),
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              filled: true,
              fillColor: surfaceColor,
              hintText: AppStrings.tr(
                isArabic,
                'اكتب رسالتك...',
                'Type your message...',
              ),
              hintStyle: TextStyle(
                color: mutedColor,
                fontSize: 13,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: AppColors.brandTeal),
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
              foregroundColor: Colors.white,
              minimumSize: const Size(46, 46),
            ),
            icon: const Icon(Icons.send_rounded, size: 20),
          ),
        ),
      ],
    );
  }
}

class _VoiceNotePlayer extends StatefulWidget {
  const _VoiceNotePlayer({
    required this.audioUrl,
    required this.durationSec,
    required this.isMe,
    required this.isDark,
  });

  final String audioUrl;
  final int durationSec;
  final bool isMe;
  final bool isDark;

  @override
  State<_VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<_VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;

  @override
  void initState() {
    super.initState();
    _total = Duration(seconds: widget.durationSec);
    _player.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _player.onDurationChanged.listen((dur) {
      if (mounted && dur.inSeconds > 0) setState(() => _total = dur);
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    try {
      if (widget.audioUrl.startsWith('data:audio')) {
        final commaIdx = widget.audioUrl.indexOf(',');
        if (commaIdx > 0) {
          final bytes = base64Decode(widget.audioUrl.substring(commaIdx + 1));
          await _player.play(BytesSource(bytes));
        }
      } else {
        await _player.play(UrlSource(widget.audioUrl));
      }
      if (mounted) setState(() => _isPlaying = true);
    } catch (_) {
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(1, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.isMe
        ? Colors.white
        : (widget.isDark ? AppColors.textLightBody : AppColors.textDarkPrimary);
    final trackBg = widget.isMe
        ? Colors.white.withValues(alpha: 0.28)
        : (widget.isDark ? AppColors.darkBorder : AppColors.lightBorder);
    final fillColor = widget.isMe ? Colors.white : AppColors.brandTeal;

    final maxMs = _total.inMilliseconds > 0 ? _total.inMilliseconds : 1;
    final progress = (_position.inMilliseconds / maxMs).clamp(0.0, 1.0);
    final shownDuration = _isPlaying && _position.inSeconds > 0
        ? _position
        : (_total.inSeconds > 0
            ? _total
            : Duration(seconds: widget.durationSec));

    return SizedBox(
      width: 210,
      child: Row(
        children: [
          InkWell(
            onTap: _togglePlay,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: widget.isMe
                    ? Colors.white.withValues(alpha: 0.22)
                    : AppColors.brandTeal.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: fg,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: trackBg,
                    valueColor: AlwaysStoppedAnimation<Color>(fillColor),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(Icons.graphic_eq_rounded, size: 13, color: fg),
                    Text(
                      _fmt(shownDuration),
                      style: TextStyle(
                        color: fg,
                        fontSize: 11,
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
    );
  }
}

class _EmptyChatIllustration extends StatefulWidget {
  const _EmptyChatIllustration({
    required this.isArabic,
    required this.isDark,
  });

  final bool isArabic;
  final bool isDark;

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
    final headingColor = widget.isDark
        ? AppColors.textLightHeading
        : AppColors.textDarkPrimary;
    final mutedColor = widget.isDark
        ? AppColors.textLightMuted
        : AppColors.textDarkSecondary;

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
                              color: Colors.black.withValues(alpha: 0.25),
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
              style: TextStyle(
                color: headingColor,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.tr(
                widget.isArabic,
                'يمكنك إرسال النصوص والصور والرسائل الصوتية بأمان',
                'Send text, multiple photos, and voice notes safely',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: mutedColor,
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
