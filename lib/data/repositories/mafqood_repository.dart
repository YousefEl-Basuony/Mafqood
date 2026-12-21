import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/data/mock_data_provider.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/app_user.dart';
import '../../core/models/chat_message.dart';
import '../../core/models/match_result.dart';
import '../../core/models/report_item.dart';
import '../../core/utils/security_hash.dart';

/// Repository contract for reports, smart matching, safe chat, users, and notifications.
abstract class MafqoodRepository {
  Stream<List<ReportItem>> watchReports();
  Stream<List<MatchResult>> watchMatches();
  Stream<List<ChatThread>> watchChats(String userId);
  Stream<List<ChatMessage>> watchMessages(String chatId);
  Stream<List<AppNotification>> watchNotifications(String userId);
  Stream<List<AppNotification>> watchAdminNotifications();
  Stream<List<AppUser>> watchUsers();

  Future<ReportItem> createReport(ReportItem report);
  Future<void> updateReport(ReportItem report);
  Future<void> approveReport(String reportId);
  Future<void> deleteReport(String reportId);
  Future<void> updateReportStatus(String reportId, ReportStatus status);
  Future<void> recomputeMatches();
  Future<void> refreshData();
  Future<void> requestMatchClaim(String matchId);
  Future<void> rejectMatchClaim(String matchId);
  Future<void> confirmMatch(String matchId);
  Future<void> sendMessage(
    ChatMessage message, {
    String? receiverUserId,
    String? receiverName,
    String? itemTitle,
    String? reportId,
  });
  Future<void> markChatAsRead(String chatId, String userId);
  Future<void> deleteMessage(String chatId, String messageId);
  Future<void> clearChatMessages(String chatId);
  Future<void> markNotificationRead(String notificationId);
  Future<void> deleteNotification(String notificationId, String userId);
  Future<void> clearNotifications(String userId);
  Future<void> sendAdminNotification({
    required String targetUserId,
    required String title,
    required String body,
  });
  Future<bool> verifyAdminPasscode(String passcode);
  Future<void> updateAdminPasscode(String newPasscode);
  Future<String> uploadImage(Uint8List bytes, String storagePath);
  Future<String> uploadAudio(Uint8List bytes, String storagePath);
}

/// In-memory real-time repository with Smart Matching and instant notifications.
class FakeMafqoodRepository implements MafqoodRepository {
  String _adminPasscodeHash = SecurityHash.defaultAdminPasscodeHash;
  final List<ReportItem> _reports = List.of(MockDataProvider.initialReports);
  final List<MatchResult> _matches = List.of(MockDataProvider.initialMatches);
  final List<ChatMessage> _messages = List.of(MockDataProvider.initialMessages);
  final Map<String, ChatThread> _chats = {};
  final List<AppNotification> _notifications =
      List.of(MockDataProvider.initialNotifications);
  final List<AppUser> _users = List.of(MockDataProvider.demoUsers);

  final _reportsController = StreamController<List<ReportItem>>.broadcast();
  final _matchesController = StreamController<List<MatchResult>>.broadcast();
  final _chatsController = StreamController<List<ChatThread>>.broadcast();
  final _messagesController = StreamController<List<ChatMessage>>.broadcast();
  final _notificationsController =
      StreamController<List<AppNotification>>.broadcast();
  final _usersController = StreamController<List<AppUser>>.broadcast();

  @override
  Stream<List<ReportItem>> watchReports() async* {
    yield List.unmodifiable(_reports);
    yield* _reportsController.stream;
  }

  @override
  Stream<List<MatchResult>> watchMatches() async* {
    yield List.unmodifiable(_matches);
    yield* _matchesController.stream;
  }

  @override
  Stream<List<ChatThread>> watchChats(String userId) async* {
    yield _filterChats(userId);
    yield* _chatsController.stream.map((_) => _filterChats(userId));
  }

  List<ChatThread> _filterChats(String userId) {
    final list = _chats.values
        .where((c) => c.participantIds.contains(userId))
        .toList()
      ..sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
    return list;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) async* {
    yield _messages.where((m) => m.chatId == chatId).toList();
    yield* _messagesController.stream.map(
      (all) => all.where((m) => m.chatId == chatId).toList(),
    );
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) async* {
    yield _filterNotifications(userId);
    yield* _notificationsController.stream.map(
      (_) => _filterNotifications(userId),
    );
  }

  @override
  Stream<List<AppNotification>> watchAdminNotifications() async* {
    List<AppNotification> filter() => _notifications
        .where((n) => n.type == NotificationType.system)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    yield filter();
    yield* _notificationsController.stream.map((_) => filter());
  }

  @override
  Stream<List<AppUser>> watchUsers() async* {
    yield List.unmodifiable(_users);
    yield* _usersController.stream;
  }

  List<AppNotification> _filterNotifications(String userId) {
    final list = _notifications
        .where(
          (n) =>
              (n.userId == userId || n.userId == 'all') &&
              !n.dismissedBy.contains(userId),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<ReportItem> createReport(ReportItem report) async {
    final created = report.copyWith(
      id: report.id.isEmpty
          ? 'rep_${DateTime.now().millisecondsSinceEpoch}'
          : report.id,
    );
    _reports.insert(0, created);
    _runSmartMatching(created);
    _reportsController.add(List.unmodifiable(_reports));
    return created;
  }

  @override
  Future<void> updateReport(ReportItem report) async {
    final idx = _reports.indexWhere((r) => r.id == report.id);
    if (idx < 0) return;
    _reports[idx] = report;
    _runSmartMatching(report);
    _reportsController.add(List.unmodifiable(_reports));
  }

  @override
  Future<void> recomputeMatches() async {
    for (final r in List.of(_reports)) {
      if (r.isApproved && r.status != ReportStatus.found) {
        _runSmartMatching(r);
      }
    }
  }

  @override
  Future<void> refreshData() async {
    await recomputeMatches();
    _reportsController.add(List.unmodifiable(_reports));
    _matchesController.add(List.unmodifiable(_matches));
    _usersController.add(List.unmodifiable(_users));
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  void _runSmartMatching(ReportItem newReport) {
    final oppositeType =
        newReport.type == ReportType.lost ? ReportType.found : ReportType.lost;
    final candidates = _reports.where(
      (r) =>
          r.id != newReport.id &&
          r.type == oppositeType &&
          r.isApproved &&
          r.status != ReportStatus.found,
    );

    for (final candidate in candidates) {
      final lost = newReport.type == ReportType.lost ? newReport : candidate;
      final found = newReport.type == ReportType.found ? newReport : candidate;
      final alreadyExists = _matches.any(
        (m) => m.lostReportId == lost.id && m.foundReportId == found.id,
      );
      if (alreadyExists) continue;

      final evaluated = _evaluateReportPair(newReport, candidate);
      if (evaluated != null) {
        final match = MatchResult(
          id: 'match_${lost.id}_${found.id}',
          lostReportId: lost.id,
          foundReportId: found.id,
          lostItemTitle: lost.title,
          foundItemTitle: found.title,
          lostUserId: lost.userId,
          foundUserId: found.userId,
          matchPercentage: evaluated.score,
          matchedAttributes: evaluated.attributes,
          createdAt: DateTime.now(),
        );
        _matches.insert(0, match);
        _matchesController.add(List.unmodifiable(_matches));

        for (final targetUserId in {lost.userId, found.userId}) {
          _notifications.insert(
            0,
            AppNotification(
              id: 'notif_${DateTime.now().millisecondsSinceEpoch}_$targetUserId',
              userId: targetUserId,
              title: 'تطابق ذكي بنسبة ${evaluated.score}%!',
              titleEn: '${evaluated.score}% Smart Match Found!',
              body: 'تم العثور على بلاغ مشابه لـ "${newReport.title}".',
              bodyEn: 'A matching report was found for "${newReport.title}".',
              type: NotificationType.match,
              relatedId: match.id,
              createdAt: DateTime.now(),
            ),
          );
        }
        _notificationsController.add(List.unmodifiable(_notifications));
      }
    }
  }

  @override
  Future<void> approveReport(String reportId) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx < 0) return;
    final updated = _reports[idx].copyWith(
      isApproved: true,
      status: ReportStatus.searching,
    );
    _reports[idx] = updated;
    _reportsController.add(List.unmodifiable(_reports));

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_app_${DateTime.now().millisecondsSinceEpoch}',
        userId: updated.userId,
        title: 'تمت الموافقة على بلاغك',
        titleEn: 'Your report was approved',
        body: 'تم نشر "${updated.title}" بنجاح.',
        bodyEn: '"${updated.title}" is now published.',
        type: NotificationType.reportApproved,
        relatedId: updated.id,
        createdAt: DateTime.now(),
      ),
    );
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> deleteReport(String reportId) async {
    _reports.removeWhere((r) => r.id == reportId);
    _reportsController.add(List.unmodifiable(_reports));

    _matches.removeWhere(
      (m) => m.lostReportId == reportId || m.foundReportId == reportId,
    );
    _matchesController.add(List.unmodifiable(_matches));

    final chatIdsToDelete = _chats.entries
        .where(
          (e) =>
              e.value.reportId == reportId ||
              _chatMatchesReport(e.key, reportId),
        )
        .map((e) => e.key)
        .toList();
    for (final cid in chatIdsToDelete) {
      _chats.remove(cid);
      _messages.removeWhere((m) => m.chatId == cid);
    }
    _chatsController.add(_chats.values.toList());
    _messagesController.add(List.unmodifiable(_messages));
  }

  @override
  Future<void> updateReportStatus(String reportId, ReportStatus status) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx >= 0) {
      _reports[idx] = _reports[idx].copyWith(status: status);
      _reportsController.add(List.unmodifiable(_reports));
    }
    if (status == ReportStatus.found || status == ReportStatus.rejected) {
      _matches.removeWhere(
        (m) => m.lostReportId == reportId || m.foundReportId == reportId,
      );
      _matchesController.add(List.unmodifiable(_matches));
    }
  }

  @override
  Future<void> requestMatchClaim(String matchId) async {
    final idx = _matches.indexWhere((m) => m.id == matchId);
    if (idx < 0) return;
    final match = _matches[idx];
    if (match.status != MatchStatus.pending) return;
    _matches[idx] = match.copyWith(status: MatchStatus.claimRequested);
    _matchesController.add(List.unmodifiable(_matches));

    if (match.foundUserId.isNotEmpty) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif_claim_${DateTime.now().millisecondsSinceEpoch}',
          userId: match.foundUserId,
          title: 'طلب استلام جديد',
          titleEn: 'New Claim Request',
          body: 'صاحب "${match.lostItemTitle}" بعت طلب استلام. اتأكد في الشات واقبل التسليم لو الحاجة بتاعته.',
          bodyEn: 'Owner of "${match.lostItemTitle}" sent a claim request. Verify in chat and accept if it matches.',
          type: NotificationType.match,
          relatedId: match.id,
          createdAt: DateTime.now(),
        ),
      );
      _notificationsController.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> rejectMatchClaim(String matchId) async {
    final idx = _matches.indexWhere((m) => m.id == matchId);
    if (idx < 0) return;
    final match = _matches[idx];
    _matches[idx] = match.copyWith(status: MatchStatus.pending);
    _matchesController.add(List.unmodifiable(_matches));

    if (match.lostUserId.isNotEmpty) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif_claim_rej_${DateTime.now().millisecondsSinceEpoch}',
          userId: match.lostUserId,
          title: 'تم رفض طلب الاستلام',
          titleEn: 'Claim Request Declined',
          body: 'الواجد رفض طلب الاستلام لبلاغ "${match.lostItemTitle}". تقدر تتواصل معاه في الشات للتوضيح.',
          bodyEn: 'The finder declined the claim request for "${match.lostItemTitle}". Message them in chat to clarify.',
          type: NotificationType.match,
          relatedId: match.id,
          createdAt: DateTime.now(),
        ),
      );
      _notificationsController.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> confirmMatch(String matchId) async {
    final idx = _matches.indexWhere((m) => m.id == matchId);
    if (idx < 0) return;
    final match = _matches[idx];
    await updateReportStatus(match.lostReportId, ReportStatus.found);
    await updateReportStatus(match.foundReportId, ReportStatus.found);
    _matches.removeWhere(
      (m) =>
          m.id == matchId ||
          m.lostReportId == match.lostReportId ||
          m.foundReportId == match.foundReportId,
    );
    _matchesController.add(List.unmodifiable(_matches));

    if (match.lostUserId.isNotEmpty) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif_handover_${DateTime.now().millisecondsSinceEpoch}',
          userId: match.lostUserId,
          title: 'تم تأكيد التسليم!',
          titleEn: 'Handover Confirmed!',
          body: 'الواجد قبل الطلب وأكّد تسليم "${match.lostItemTitle}".',
          bodyEn: 'The finder accepted and confirmed handover for "${match.lostItemTitle}".',
          type: NotificationType.match,
          relatedId: match.lostReportId,
          createdAt: DateTime.now(),
        ),
      );
      _notificationsController.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> sendMessage(
    ChatMessage message, {
    String? receiverUserId,
    String? receiverName,
    String? itemTitle,
    String? reportId,
  }) async {
    _messages.add(message);
    _messagesController.add(List.unmodifiable(_messages));

    final existing = _chats[message.chatId];
    final resolvedReceiver = (receiverUserId != null &&
            receiverUserId.isNotEmpty &&
            receiverUserId != message.senderId)
        ? receiverUserId
        : existing?.peerIdFor(message.senderId);

    final participants = <String>{
      ...?existing?.participantIds,
      message.senderId,
      if (resolvedReceiver != null && resolvedReceiver.isNotEmpty)
        resolvedReceiver,
    }.toList();
    final names = <String, String>{
      ...?existing?.participantNames,
      message.senderId: message.senderName,
      if (resolvedReceiver != null &&
          resolvedReceiver.isNotEmpty &&
          receiverName != null &&
          receiverName.isNotEmpty)
        resolvedReceiver: receiverName,
    };
    final unread = Map<String, int>.from(existing?.unreadCounts ?? const {});
    unread[message.senderId] = 0;
    if (resolvedReceiver != null && resolvedReceiver.isNotEmpty) {
      unread[resolvedReceiver] = (unread[resolvedReceiver] ?? 0) + 1;
    }
    _chats[message.chatId] = ChatThread(
      id: message.chatId,
      reportId: (reportId != null && reportId.isNotEmpty)
          ? reportId
          : (existing?.reportId ?? ''),
      itemTitle: (itemTitle != null && itemTitle.isNotEmpty)
          ? itemTitle
          : (existing?.itemTitle ?? ''),
      participantIds: participants,
      participantNames: names,
      lastMessage: _chatSummaryText(message),
      lastSenderId: message.senderId,
      unreadCounts: unread,
      lastMessageTime: message.timestamp,
    );
    _chatsController.add(_chats.values.toList());

    if (resolvedReceiver != null && resolvedReceiver.isNotEmpty) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif_msg_${DateTime.now().millisecondsSinceEpoch}',
          userId: resolvedReceiver,
          title: 'رسالة جديدة من ${message.senderName}',
          titleEn: 'New message from ${message.senderName}',
          body: _chatSummaryText(message),
          bodyEn: _chatSummaryTextEn(message),
          type: NotificationType.message,
          relatedId: message.chatId,
          createdAt: DateTime.now(),
        ),
      );
      _notificationsController.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> markChatAsRead(String chatId, String userId) async {
    if (userId.isEmpty) return;
    final existing = _chats[chatId];
    if (existing != null) {
      final updatedUnread = Map<String, int>.from(existing.unreadCounts);
      if ((updatedUnread[userId] ?? 0) > 0) {
        updatedUnread[userId] = 0;
        _chats[chatId] = ChatThread(
          id: existing.id,
          reportId: existing.reportId,
          itemTitle: existing.itemTitle,
          participantIds: existing.participantIds,
          participantNames: existing.participantNames,
          lastMessage: existing.lastMessage,
          lastSenderId: existing.lastSenderId,
          unreadCounts: updatedUnread,
          lastMessageTime: existing.lastMessageTime,
        );
        _chatsController.add(_chats.values.toList());
      }
    }
    bool changedMessages = false;
    for (var i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      if (m.chatId == chatId && m.senderId != userId && !m.isRead) {
        _messages[i] = m.copyWith(isRead: true);
        changedMessages = true;
      }
    }
    if (changedMessages) {
      _messagesController.add(List.unmodifiable(_messages));
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> deleteMessage(String chatId, String messageId) async {
    _messages.removeWhere((m) => m.chatId == chatId && m.id == messageId);
    _messagesController.add(List.unmodifiable(_messages));
    final remaining = _messages.where((m) => m.chatId == chatId).toList();
    final existing = _chats[chatId];
    if (existing != null) {
      final latest = remaining.isNotEmpty ? remaining.last : null;
      _chats[chatId] = existing.copyWith(
        lastMessage: latest == null ? '' : _chatSummaryText(latest),
      );
      _chatsController.add(_chats.values.toList());
    }
  }

  @override
  Future<void> clearChatMessages(String chatId) async {
    _messages.removeWhere((m) => m.chatId == chatId);
    _messagesController.add(List.unmodifiable(_messages));
    final existing = _chats[chatId];
    if (existing != null) {
      _chats[chatId] = existing.copyWith(lastMessage: '');
      _chatsController.add(_chats.values.toList());
    }
  }

  @override
  Future<void> deleteNotification(String notificationId, String userId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0) return;
    final target = _notifications[idx];
    if (target.userId == 'all' && userId.isNotEmpty) {
      _notifications[idx] = target.copyWith(
        dismissedBy: [...target.dismissedBy, userId],
      );
    } else {
      _notifications.removeAt(idx);
    }
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> clearNotifications(String userId) async {
    final visible = _filterNotifications(userId);
    for (final n in visible) {
      await deleteNotification(n.id, userId);
    }
  }

  @override
  Future<void> sendAdminNotification({
    required String targetUserId,
    required String title,
    required String body,
  }) async {
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_adm_${DateTime.now().millisecondsSinceEpoch}',
        userId: targetUserId,
        title: title,
        titleEn: title,
        body: body,
        bodyEn: body,
        type: NotificationType.system,
        createdAt: DateTime.now(),
      ),
    );
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<bool> verifyAdminPasscode(String passcode) async {
    return SecurityHash.sha256Hex(passcode.trim()) == _adminPasscodeHash;
  }

  @override
  Future<void> updateAdminPasscode(String newPasscode) async {
    final clean = newPasscode.trim();
    if (clean.length < 6) {
      throw ArgumentError('Passcode must be at least 6 characters.');
    }
    _adminPasscodeHash = SecurityHash.sha256Hex(clean);
  }

  @override
  Future<String> uploadImage(Uint8List bytes, String storagePath) async {
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  @override
  Future<String> uploadAudio(Uint8List bytes, String storagePath) async {
    return 'data:audio/mp4;base64,${base64Encode(bytes)}';
  }
}

/// Production Firestore + Storage repository with index-free real-time Streams.
class FirebaseMafqoodRepository implements MafqoodRepository {
  FirebaseMafqoodRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    fb_auth.FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? fb_auth.FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final fb_auth.FirebaseAuth _auth;

  @override
  Stream<List<ReportItem>> watchReports() {
    return _firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ReportItem.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  @override
  Stream<List<MatchResult>> watchMatches() {
    return _firestore
        .collection('matches')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MatchResult.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  @override
  Stream<List<ChatThread>> watchChats(String userId) {
    return _firestore
        .collection('chats')
        .where('participantIds', arrayContains: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ChatThread.fromMap(doc.data(), docId: doc.id))
          .toList()
        ..sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      return list;
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatMessage.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) {
    if (userId.trim().isEmpty) {
      return Stream.value(const <AppNotification>[]);
    }
    // Scoped by userId / 'all' so Firestore security rules authorize the query
    // without requiring a composite index; sorted newest-first in Dart.
    return _firestore
        .collection('notifications')
        .where('userId', whereIn: [userId, 'all'])
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => AppNotification.fromMap(doc.data(), docId: doc.id))
          .where((n) => !n.dismissedBy.contains(userId))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Stream<List<AppNotification>> watchAdminNotifications() {
    return _firestore
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => AppNotification.fromMap(doc.data(), docId: doc.id))
          .where((n) => n.type == NotificationType.system)
          .toList();
    });
  }

  @override
  Stream<List<AppUser>> watchUsers() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AppUser.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  @override
  Future<ReportItem> createReport(ReportItem report) async {
    final docRef = _firestore.collection('reports').doc();
    final created = report.copyWith(id: docRef.id);
    await docRef.set(created.toMap());
    await _runFirestoreSmartMatching(created);
    return created;
  }

  @override
  Future<void> updateReport(ReportItem report) async {
    await _firestore
        .collection('reports')
        .doc(report.id)
        .set(report.toMap(), SetOptions(merge: true));
    if (report.status == ReportStatus.found ||
        report.status == ReportStatus.rejected ||
        !report.isApproved) {
      await _deleteMatchesForReport(report.id);
    } else {
      await _runFirestoreSmartMatching(report);
    }
  }

  Future<bool> _isCurrentUserAdmin() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return false;
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(fbUser.uid)
          .get()
          .timeout(const Duration(seconds: 4));
      final role = (userDoc.data()?['role'] as String?) ?? 'user';
      return role == 'admin';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> recomputeMatches() async {
    final callerUid = _auth.currentUser?.uid ?? '';
    if (callerUid.isEmpty) return;
    final callerIsAdmin = await _isCurrentUserAdmin();

    final snap = await _firestore.collection('reports').get();
    final allDocs = snap.docs
        .map((d) => ReportItem.fromMap(d.data(), docId: d.id))
        .toList();
    final reportsById = {for (final r in allDocs) r.id: r};

    // Prune any orphaned or closed matches that the current caller can clean up.
    try {
      final matchesSnap = await _firestore.collection('matches').get();
      final batch = _firestore.batch();
      int pruneCount = 0;
      for (final mDoc in matchesSnap.docs) {
        final m = MatchResult.fromMap(mDoc.data(), docId: mDoc.id);
        final lost = reportsById[m.lostReportId];
        final found = reportsById[m.foundReportId];
        final isStale = lost == null ||
            found == null ||
            !lost.isApproved ||
            !found.isApproved ||
            lost.status == ReportStatus.found ||
            found.status == ReportStatus.found ||
            lost.status == ReportStatus.rejected ||
            found.status == ReportStatus.rejected;
        final canDelete = callerIsAdmin ||
            m.lostUserId == callerUid ||
            m.foundUserId == callerUid;
        if (isStale && canDelete) {
          batch.delete(mDoc.reference);
          pruneCount++;
        }
      }
      if (pruneCount > 0) {
        await batch.commit();
      }
    } catch (_) {}

    final reports = allDocs
        .where((r) =>
            r.isApproved &&
            r.status != ReportStatus.found &&
            r.status != ReportStatus.rejected)
        .toList();
    final targets = callerIsAdmin
        ? reports.where((r) => r.type == ReportType.lost)
        : reports.where((r) => r.userId == callerUid);
    for (final target in targets) {
      await _runFirestoreSmartMatching(target, preloadedReports: reports);
    }
  }

  @override
  Future<void> refreshData() async {
    try {
      await _firestore
          .collection('reports')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      await _firestore
          .collection('users')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      await recomputeMatches();
    } catch (_) {}
  }

  Future<void> _runFirestoreSmartMatching(
    ReportItem newReport, {
    List<ReportItem>? preloadedReports,
  }) async {
    if (!newReport.isApproved || newReport.status == ReportStatus.found) return;
    final opposite =
        newReport.type == ReportType.lost ? ReportType.found : ReportType.lost;

    final List<ReportItem> candidates;
    if (preloadedReports != null) {
      candidates = preloadedReports
          .where(
            (r) =>
                r.id != newReport.id &&
                r.type == opposite &&
                r.isApproved &&
                r.status != ReportStatus.found,
          )
          .toList();
    } else {
      final snap = await _firestore
          .collection('reports')
          .where('type', isEqualTo: opposite.name)
          .get();
      candidates = snap.docs
          .map((doc) => ReportItem.fromMap(doc.data(), docId: doc.id))
          .where(
            (r) =>
                r.id != newReport.id &&
                r.isApproved &&
                r.status != ReportStatus.found,
          )
          .toList();
    }

    for (final candidate in candidates) {
      final evaluated = _evaluateReportPair(newReport, candidate);
      if (evaluated == null) continue;

      final lost = newReport.type == ReportType.lost ? newReport : candidate;
      final found = newReport.type == ReportType.found ? newReport : candidate;
      final deterministicId = 'match_${lost.id}_${found.id}';
      final matchRef = _firestore.collection('matches').doc(deterministicId);
      final existing = await matchRef.get();
      if (existing.exists) continue;

      final match = MatchResult(
        id: deterministicId,
        lostReportId: lost.id,
        foundReportId: found.id,
        lostItemTitle: lost.title,
        foundItemTitle: found.title,
        lostUserId: lost.userId,
        foundUserId: found.userId,
        matchPercentage: evaluated.score,
        matchedAttributes: evaluated.attributes,
        createdAt: DateTime.now(),
      );
      await matchRef.set(match.toMap());

      for (final uid in {lost.userId, found.userId}) {
        if (uid.isEmpty) continue;
        final nRef = _firestore.collection('notifications').doc();
        await nRef.set(
          AppNotification(
            id: nRef.id,
            userId: uid,
            title: 'تطابق ذكي بنسبة ${match.matchPercentage}%!',
            titleEn: '${match.matchPercentage}% Smart Match!',
            body: 'يوجد تطابق لبلاغ "${lost.title}".',
            bodyEn: 'A new match was found for "${lost.title}".',
            type: NotificationType.match,
            relatedId: match.id,
            createdAt: DateTime.now(),
          ).toMap(),
        );
      }
    }
  }

  @override
  Future<void> approveReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).update({
      'isApproved': true,
      'status': ReportStatus.searching.name,
    });
  }

  @override
  Future<void> deleteReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).delete();
    await _deleteMatchesForReport(reportId);
    await _deleteChatsForReport(reportId);
  }

  @override
  Future<void> updateReportStatus(String reportId, ReportStatus status) async {
    await _firestore
        .collection('reports')
        .doc(reportId)
        .update({'status': status.name});
    if (status == ReportStatus.found || status == ReportStatus.rejected) {
      await _deleteMatchesForReport(reportId);
    }
  }

  @override
  Future<void> requestMatchClaim(String matchId) async {
    final matchDoc = _firestore.collection('matches').doc(matchId);
    final snap = await matchDoc.get();
    final data = snap.data();
    if (!snap.exists || data == null) return;
    final currentStatus = (data['status'] as String?) ?? 'pending';
    if (currentStatus != MatchStatus.pending.name) return;

    await matchDoc.update({'status': MatchStatus.claimRequested.name});
    final foundUserId = (data['foundUserId'] as String?) ?? '';
    final lostTitle = (data['lostItemTitle'] as String?) ?? '';
    if (foundUserId.isNotEmpty) {
      final nRef = _firestore.collection('notifications').doc();
      await nRef.set(
        AppNotification(
          id: nRef.id,
          userId: foundUserId,
          title: 'طلب استلام جديد',
          titleEn: 'New Claim Request',
          body: 'صاحب "$lostTitle" بعت طلب استلام. اتأكد في الشات واقبل التسليم لو الحاجة بتاعته.',
          bodyEn: 'Owner of "$lostTitle" sent a claim request. Verify in chat and accept if it matches.',
          type: NotificationType.match,
          relatedId: matchId,
          createdAt: DateTime.now(),
        ).toMap(),
      ).catchError((_) {});
    }
  }

  @override
  Future<void> rejectMatchClaim(String matchId) async {
    final matchDoc = _firestore.collection('matches').doc(matchId);
    final snap = await matchDoc.get();
    final data = snap.data();
    if (!snap.exists || data == null) return;

    await matchDoc.update({'status': MatchStatus.pending.name});
    final lostUserId = (data['lostUserId'] as String?) ?? '';
    final lostTitle = (data['lostItemTitle'] as String?) ?? '';
    if (lostUserId.isNotEmpty) {
      final nRef = _firestore.collection('notifications').doc();
      await nRef.set(
        AppNotification(
          id: nRef.id,
          userId: lostUserId,
          title: 'تم رفض طلب الاستلام',
          titleEn: 'Claim Request Declined',
          body: 'الواجد رفض طلب الاستلام لبلاغ "$lostTitle". تقدر تتواصل معاه في الشات للتوضيح.',
          bodyEn: 'The finder declined the claim request for "$lostTitle". Message them in chat to clarify.',
          type: NotificationType.match,
          relatedId: matchId,
          createdAt: DateTime.now(),
        ).toMap(),
      ).catchError((_) {});
    }
  }

  @override
  Future<void> confirmMatch(String matchId) async {
    final matchDoc = _firestore.collection('matches').doc(matchId);
    final snap = await matchDoc.get();
    final data = snap.data();
    final lostId = (data?['lostReportId'] as String?) ?? '';
    final foundId = (data?['foundReportId'] as String?) ?? '';
    final lostUserId = (data?['lostUserId'] as String?) ?? '';
    final lostTitle = (data?['lostItemTitle'] as String?) ?? '';

    if (lostId.isNotEmpty) {
      try {
        await updateReportStatus(lostId, ReportStatus.found);
      } catch (_) {}
    }
    if (foundId.isNotEmpty) {
      try {
        await updateReportStatus(foundId, ReportStatus.found);
      } catch (_) {}
    }
    if (lostUserId.isNotEmpty) {
      final nRef = _firestore.collection('notifications').doc();
      await nRef.set(
        AppNotification(
          id: nRef.id,
          userId: lostUserId,
          title: 'تم تأكيد التسليم!',
          titleEn: 'Handover Confirmed!',
          body: 'الواجد قبل الطلب وأكّد تسليم "$lostTitle".',
          bodyEn: 'The finder accepted and confirmed handover for "$lostTitle".',
          type: NotificationType.match,
          relatedId: lostId,
          createdAt: DateTime.now(),
        ).toMap(),
      ).catchError((_) {});
    }
    await matchDoc.delete().catchError((_) {});
  }

  Future<void> _deleteMatchesForReport(String reportId) async {
    try {
      final lostMatches = await _firestore
          .collection('matches')
          .where('lostReportId', isEqualTo: reportId)
          .get();
      final foundMatches = await _firestore
          .collection('matches')
          .where('foundReportId', isEqualTo: reportId)
          .get();
      final batch = _firestore.batch();
      for (final doc in {...lostMatches.docs, ...foundMatches.docs}) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (_) {}
  }

  Future<void> _deleteChatsForReport(String reportId) async {
    try {
      final callerUid = _auth.currentUser?.uid ?? '';
      final callerIsAdmin = await _isCurrentUserAdmin();
      final QuerySnapshot<Map<String, dynamic>> chatsSnap;
      if (callerIsAdmin) {
        chatsSnap = await _firestore.collection('chats').get();
      } else if (callerUid.isNotEmpty) {
        chatsSnap = await _firestore
            .collection('chats')
            .where('participantIds', arrayContains: callerUid)
            .get();
      } else {
        return;
      }
      for (final chatDoc in chatsSnap.docs) {
        final data = chatDoc.data();
        final metaReportId = (data['reportId'] as String?) ?? '';
        if (metaReportId == reportId || _chatMatchesReport(chatDoc.id, reportId)) {
          await _deleteChatDocumentAndMessages(chatDoc.reference);
        }
      }
    } catch (_) {}
  }

  Future<void> _deleteChatDocumentAndMessages(
    DocumentReference<Map<String, dynamic>> chatRef,
  ) async {
    final msgsSnap = await chatRef.collection('messages').get();
    if (msgsSnap.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (final msgDoc in msgsSnap.docs) {
        batch.delete(msgDoc.reference);
      }
      await batch.commit();
    }
    await chatRef.delete();
  }

  @override
  Future<void> sendMessage(
    ChatMessage message, {
    String? receiverUserId,
    String? receiverName,
    String? itemTitle,
    String? reportId,
  }) async {
    final chatDoc = _firestore.collection('chats').doc(message.chatId);
    String? resolvedReceiver = (receiverUserId != null &&
            receiverUserId.isNotEmpty &&
            receiverUserId != message.senderId)
        ? receiverUserId
        : null;

    if (resolvedReceiver == null) {
      try {
        final existingSnap = await chatDoc.get();
        final data = existingSnap.data();
        if (data != null && data['participantIds'] is List) {
          for (final id in (data['participantIds'] as List)) {
            final s = id.toString();
            if (s.isNotEmpty && s != message.senderId) {
              resolvedReceiver = s;
              break;
            }
          }
        }
      } catch (_) {}
    }

    final participants = <String>[
      message.senderId,
      if (resolvedReceiver != null && resolvedReceiver.isNotEmpty)
        resolvedReceiver,
    ];
    final names = <String, dynamic>{
      message.senderId: message.senderName,
      if (resolvedReceiver != null &&
          resolvedReceiver.isNotEmpty &&
          receiverName != null &&
          receiverName.isNotEmpty)
        resolvedReceiver: receiverName,
    };

    final unreadUpdate = <String, dynamic>{
      message.senderId: 0,
      if (resolvedReceiver != null && resolvedReceiver.isNotEmpty)
        resolvedReceiver: FieldValue.increment(1),
    };

    final meta = <String, dynamic>{
      'id': message.chatId,
      'participantIds': FieldValue.arrayUnion(participants),
      'participantNames': names,
      'lastMessage': _chatSummaryText(message),
      'lastSenderId': message.senderId,
      'unreadCounts': unreadUpdate,
      'lastMessageTime': message.timestamp.toIso8601String(),
    };
    if (itemTitle != null && itemTitle.isNotEmpty) {
      meta['itemTitle'] = itemTitle;
    }
    if (reportId != null && reportId.isNotEmpty) {
      meta['reportId'] = reportId;
    }
    await chatDoc.set(meta, SetOptions(merge: true));

    final ref = chatDoc.collection('messages').doc();
    await ref.set(message.copyWith(id: ref.id).toMap());
    if (resolvedReceiver != null && resolvedReceiver.isNotEmpty) {
      final nRef = _firestore.collection('notifications').doc();
      await nRef.set(
        AppNotification(
          id: nRef.id,
          userId: resolvedReceiver,
          title: 'رسالة جديدة من ${message.senderName}',
          titleEn: 'New message from ${message.senderName}',
          body: _chatSummaryText(message),
          bodyEn: _chatSummaryTextEn(message),
          type: NotificationType.message,
          relatedId: message.chatId,
          createdAt: DateTime.now(),
        ).toMap(),
      );
    }
  }

  @override
  Future<void> markChatAsRead(String chatId, String userId) async {
    if (userId.isEmpty) return;
    final chatDoc = _firestore.collection('chats').doc(chatId);
    try {
      final chatSnap = await chatDoc.get();
      if (!chatSnap.exists) return;
      await chatDoc.set(
        {
          'unreadCounts': {userId: 0},
        },
        SetOptions(merge: true),
      );
      final unreadSnap = await chatDoc
          .collection('messages')
          .where('isRead', isEqualTo: false)
          .get();
      if (unreadSnap.docs.isEmpty) return;
      final batch = _firestore.batch();
      int count = 0;
      for (final doc in unreadSnap.docs) {
        final sender = (doc.data()['senderId'] ?? '').toString();
        if (sender != userId) {
          batch.update(doc.reference, {'isRead': true});
          count++;
        }
      }
      if (count > 0) {
        await batch.commit();
      }
    } catch (_) {
      // Ignore read-receipt sync failure on transient offline state.
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  @override
  Future<void> deleteMessage(String chatId, String messageId) async {
    final chatRef = _firestore.collection('chats').doc(chatId);
    await chatRef.collection('messages').doc(messageId).delete();
    try {
      final remaining = await chatRef
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();
      if (remaining.docs.isEmpty) {
        await chatRef.set({'lastMessage': ''}, SetOptions(merge: true));
      } else {
        final latest = ChatMessage.fromMap(
          remaining.docs.first.data(),
          docId: remaining.docs.first.id,
        );
        await chatRef.set(
          {
            'lastMessage': _chatSummaryText(latest),
            'lastSenderId': latest.senderId,
            'lastMessageTime': latest.timestamp.toIso8601String(),
          },
          SetOptions(merge: true),
        );
      }
    } catch (_) {}
  }

  @override
  Future<void> clearChatMessages(String chatId) async {
    final chatRef = _firestore.collection('chats').doc(chatId);
    final msgsSnap = await chatRef.collection('messages').get();
    if (msgsSnap.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (final doc in msgsSnap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await chatRef.set(
      {'lastMessage': ''},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteNotification(String notificationId, String userId) async {
    final docRef = _firestore.collection('notifications').doc(notificationId);
    final snap = await docRef.get();
    if (!snap.exists) return;
    final targetUser = (snap.data()?['userId'] as String?) ?? '';
    if (targetUser == 'all' && userId.isNotEmpty) {
      await docRef.set(
        {
          'dismissedBy': FieldValue.arrayUnion([userId]),
        },
        SetOptions(merge: true),
      );
    } else {
      await docRef.delete();
    }
  }

  @override
  Future<void> clearNotifications(String userId) async {
    if (userId.isEmpty) return;
    final snap = await _firestore
        .collection('notifications')
        .where('userId', whereIn: [userId, 'all'])
        .get();
    final batch = _firestore.batch();
    int ops = 0;
    for (final doc in snap.docs) {
      final n = AppNotification.fromMap(doc.data(), docId: doc.id);
      if (n.dismissedBy.contains(userId)) continue;
      if (n.userId == 'all') {
        batch.set(
          doc.reference,
          {
            'dismissedBy': FieldValue.arrayUnion([userId]),
          },
          SetOptions(merge: true),
        );
      } else {
        batch.delete(doc.reference);
      }
      ops++;
    }
    if (ops > 0) {
      await batch.commit();
    }
  }

  @override
  Future<void> sendAdminNotification({
    required String targetUserId,
    required String title,
    required String body,
  }) async {
    final ref = _firestore.collection('notifications').doc();
    await ref.set(
      AppNotification(
        id: ref.id,
        userId: targetUserId,
        title: title,
        titleEn: title,
        body: body,
        bodyEn: body,
        type: NotificationType.system,
        createdAt: DateTime.now(),
      ).toMap(),
    );
  }

  @override
  Future<bool> verifyAdminPasscode(String passcode) async {
    final callerUid = _auth.currentUser?.uid ?? '';
    if (callerUid.isEmpty) return false;
    final isAdmin = await _isCurrentUserAdmin();
    if (!isAdmin) return false;

    final enteredHash = SecurityHash.sha256Hex(passcode.trim());
    final configRef = _firestore.collection('app_config').doc('admin');
    try {
      final snap = await configRef.get().timeout(const Duration(seconds: 4));
      final remoteHash = (snap.data()?['passcodeHash'] as String?)?.trim() ?? '';
      if (remoteHash.isNotEmpty) {
        return enteredHash == remoteHash;
      }
      final ok = enteredHash == SecurityHash.defaultAdminPasscodeHash;
      if (ok) {
        await configRef.set(
          {
            'passcodeHash': SecurityHash.defaultAdminPasscodeHash,
            'updatedBy': callerUid,
            'updatedAt': DateTime.now().toIso8601String(),
          },
          SetOptions(merge: true),
        );
      }
      return ok;
    } catch (_) {
      return enteredHash == SecurityHash.defaultAdminPasscodeHash;
    }
  }

  @override
  Future<void> updateAdminPasscode(String newPasscode) async {
    final callerUid = _auth.currentUser?.uid ?? '';
    final clean = newPasscode.trim();
    if (clean.length < 6) {
      throw ArgumentError('Passcode must be at least 6 characters.');
    }
    final newHash = SecurityHash.sha256Hex(clean);
    await _firestore.collection('app_config').doc('admin').set(
      {
        'passcodeHash': newHash,
        'updatedBy': callerUid,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<String> uploadImage(Uint8List bytes, String storagePath) =>
      _uploadMedia(bytes, storagePath, 'image/jpeg');

  @override
  Future<String> uploadAudio(Uint8List bytes, String storagePath) =>
      _uploadMedia(bytes, storagePath, 'audio/mp4');

  Future<String> _uploadMedia(
    Uint8List bytes,
    String storagePath,
    String contentType,
  ) async {
    try {
      final ref = _storage.ref().child(storagePath);
      await ref.putData(bytes, SettableMetadata(contentType: contentType));
      return await ref.getDownloadURL();
    } catch (_) {
      // Fallback to compressed base64 data URI if Storage bucket isn't enabled yet.
      return 'data:$contentType;base64,${base64Encode(bytes)}';
    }
  }
}

bool _chatMatchesReport(String chatId, String reportId) {
  return chatId == 'chat_$reportId' ||
      chatId.startsWith('chat_${reportId}_') ||
      chatId.startsWith('${reportId}_') ||
      chatId.endsWith('_$reportId');
}

String _chatSummaryText(ChatMessage message) {
  if (message.audioUrl != null && message.audioUrl!.isNotEmpty) {
    return 'رسالة صوتية';
  }
  if (message.imageUrl != null && message.text.isEmpty) {
    return 'أرسل لك صورة';
  }
  return message.text;
}

String _chatSummaryTextEn(ChatMessage message) {
  if (message.audioUrl != null && message.audioUrl!.isNotEmpty) {
    return 'Sent a voice message';
  }
  if (message.imageUrl != null && message.text.isEmpty) {
    return 'Sent you a photo';
  }
  return message.text;
}

class _MatchEvaluation {
  const _MatchEvaluation({required this.score, required this.attributes});

  final int score;
  final List<String> attributes;
}

const Set<String> _matchStopWords = {
  'في',
  'من',
  'علي',
  'الي',
  'عند',
  'لون',
  'لونه',
  'ضاع',
  'مفقود',
  'موجود',
  'لقيت',
  'تم',
  'العثور',
  'فقدان',
  'مع',
  'داخل',
  'قرب',
  'بجانب',
  'the',
  'and',
  'with',
  'lost',
  'found',
  'near',
  'in',
  'at',
};

const Map<String, String> _synonymStems = {
  'موبايل': 'phone_item',
  'تليفون': 'phone_item',
  'تلفون': 'phone_item',
  'هاتف': 'phone_item',
  'جوال': 'phone_item',
  'فون': 'phone_item',
  'ايفون': 'phone_item',
  'سامسونج': 'phone_item',
  'شاومي': 'phone_item',
  'اوبو': 'phone_item',
  'ريلمي': 'phone_item',
  'phone': 'phone_item',
  'iphone': 'phone_item',
  'mobile': 'phone_item',
  'محفظه': 'wallet_item',
  'حافظه': 'wallet_item',
  'بوك': 'wallet_item',
  'wallet': 'wallet_item',
  'مفتاح': 'key_item',
  'مفاتيح': 'key_item',
  'سويتش': 'key_item',
  'key': 'key_item',
  'keys': 'key_item',
  'شنطه': 'bag_item',
  'حقيبه': 'bag_item',
  'باك': 'bag_item',
  'bag': 'bag_item',
  'backpack': 'bag_item',
  'كارنيه': 'card_item',
  'بطاقه': 'card_item',
  'فيزا': 'card_item',
  'كارت': 'card_item',
  'ايدي': 'card_item',
  'card': 'card_item',
  'سماعه': 'earbuds_item',
  'سماعات': 'earbuds_item',
  'ايربودز': 'earbuds_item',
  'هيدفون': 'earbuds_item',
  'airpods': 'earbuds_item',
  'ساعه': 'watch_item',
  'واتش': 'watch_item',
  'watch': 'watch_item',
  'لابتوب': 'tech_item',
  'لاب': 'tech_item',
  'شاحن': 'tech_item',
  'باوربانك': 'tech_item',
  'فلاشه': 'tech_item',
  'اسود': 'color_black',
  'سودا': 'color_black',
  'سوداء': 'color_black',
  'black': 'color_black',
  'بني': 'color_brown',
  'بنيه': 'color_brown',
  'brown': 'color_brown',
  'ابيض': 'color_white',
  'بيضا': 'color_white',
  'بيضاء': 'color_white',
  'white': 'color_white',
  'ازرق': 'color_blue',
  'زرقا': 'color_blue',
  'زرقاء': 'color_blue',
  'كحلي': 'color_blue',
  'blue': 'color_blue',
  'احمر': 'color_red',
  'حمرا': 'color_red',
  'حمراء': 'color_red',
  'red': 'color_red',
  'رمادي': 'color_gray',
  'رصاصي': 'color_gray',
  'سيلفر': 'color_gray',
  'فضي': 'color_gray',
  'gray': 'color_gray',
  'ذهبي': 'color_gold',
  'جولد': 'color_gold',
  'gold': 'color_gold',
};

String _normalizeArabic(String input) {
  return input
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
}

Set<String> _tokenize(String input, {bool expandSynonyms = false}) {
  final normalized = _normalizeArabic(input);
  final rawWords = normalized
      .split(RegExp(r'[\s\-_,،./()]+'))
      .where((w) => w.length >= 2 && !_matchStopWords.contains(w));

  final out = <String>{};
  for (final w in rawWords) {
    final stem = (w.startsWith('ال') && w.length > 3) ? w.substring(2) : w;
    out.add(stem);
    if (expandSynonyms && _synonymStems.containsKey(stem)) {
      out.add(_synonymStems[stem]!);
    }
  }
  return out;
}

bool _isUnspecifiedColor(String normalized) {
  return normalized.isEmpty ||
      normalized == 'غير محدد' ||
      normalized == 'unspecified' ||
      normalized == 'غير معروف';
}

_MatchEvaluation? _evaluateReportPair(ReportItem a, ReportItem b) {
  int score = 0;
  final attrs = <String>[];

  final sameCategory = a.category == b.category;
  if (sameCategory) {
    score += 45;
    attrs.add('الفئة');
  }

  final colorA = _normalizeArabic(a.color);
  final colorB = _normalizeArabic(b.color);
  final specColorA = !_isUnspecifiedColor(colorA);
  final specColorB = !_isUnspecifiedColor(colorB);
  if (specColorA && specColorB) {
    final colorTokensA = _tokenize(a.color, expandSynonyms: true);
    final colorTokensB = _tokenize(b.color, expandSynonyms: true);
    if (colorA.contains(colorB) ||
        colorB.contains(colorA) ||
        colorTokensA.intersection(colorTokensB).isNotEmpty) {
      score += 20;
      attrs.add('اللون');
    } else {
      score -= 10;
    }
  } else if (sameCategory) {
    score += 10;
  }

  final locA = _normalizeArabic(a.location);
  final locB = _normalizeArabic(b.location);
  if (locA.isNotEmpty && locB.isNotEmpty) {
    final locTokensA = _tokenize(a.location)..removeAll({'السلاب', 'سلاب', 'اكاديميه'});
    final locTokensB = _tokenize(b.location)..removeAll({'السلاب', 'سلاب', 'اكاديميه'});
    if (locA == locB ||
        locTokensA.intersection(locTokensB).isNotEmpty ||
        (locTokensA.isEmpty && (locA.contains(locB) || locB.contains(locA)))) {
      score += 20;
      attrs.add('الموقع القريب');
    } else if (locA.contains('سلاب') && locB.contains('سلاب')) {
      score += 10;
      attrs.add('نفس الأكاديمية');
    }
  }

  final textTokensA =
      _tokenize('${a.title} ${a.description}', expandSynonyms: true);
  final textTokensB =
      _tokenize('${b.title} ${b.description}', expandSynonyms: true);
  final sharedWords = textTokensA.intersection(textTokensB);
  if (sharedWords.isNotEmpty) {
    score += (sharedWords.length >= 2 ? 25 : 18);
    attrs.add('تشابه الوصف');
  }

  if (score < 55 || attrs.isEmpty) return null;
  return _MatchEvaluation(score: score.clamp(55, 99), attributes: attrs);
}
