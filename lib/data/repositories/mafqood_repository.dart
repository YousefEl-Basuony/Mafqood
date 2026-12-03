import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/data/mock_data_provider.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/app_user.dart';
import '../../core/models/chat_message.dart';
import '../../core/models/match_result.dart';
import '../../core/models/report_item.dart';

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
  Future<void> confirmMatch(String matchId);
  Future<void> sendMessage(
    ChatMessage message, {
    String? receiverUserId,
    String? receiverName,
    String? itemTitle,
    String? reportId,
  });
  Future<void> markNotificationRead(String notificationId);
  Future<void> sendAdminNotification({
    required String targetUserId,
    required String title,
    required String body,
  });
  Future<String> uploadImage(Uint8List bytes, String storagePath);
  Future<String> uploadAudio(Uint8List bytes, String storagePath);
}

/// In-memory real-time repository with Smart Matching and instant notifications.
class FakeMafqoodRepository implements MafqoodRepository {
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
        .where((n) => n.userId == userId || n.userId == 'all')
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
  }

  @override
  Future<void> updateReportStatus(String reportId, ReportStatus status) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx < 0) return;
    _reports[idx] = _reports[idx].copyWith(status: status);
    _reportsController.add(List.unmodifiable(_reports));
  }

  @override
  Future<void> confirmMatch(String matchId) async {
    final idx = _matches.indexWhere((m) => m.id == matchId);
    if (idx < 0) return;
    final match = _matches[idx].copyWith(status: MatchStatus.confirmed);
    _matches[idx] = match;
    _matchesController.add(List.unmodifiable(_matches));
    await updateReportStatus(match.lostReportId, ReportStatus.found);
    await updateReportStatus(match.foundReportId, ReportStatus.found);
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
    final participants = <String>{
      ...?existing?.participantIds,
      message.senderId,
      if (receiverUserId != null && receiverUserId.isNotEmpty) receiverUserId,
    }.toList();
    final names = <String, String>{
      ...?existing?.participantNames,
      message.senderId: message.senderName,
      if (receiverUserId != null &&
          receiverUserId.isNotEmpty &&
          receiverName != null &&
          receiverName.isNotEmpty)
        receiverUserId: receiverName,
    };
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
      lastMessageTime: message.timestamp,
    );
    _chatsController.add(_chats.values.toList());

    if (receiverUserId != null && receiverUserId.isNotEmpty) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif_msg_${DateTime.now().millisecondsSinceEpoch}',
          userId: receiverUserId,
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
  Future<void> markNotificationRead(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    _notificationsController.add(List.unmodifiable(_notifications));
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
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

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
    // Query ordered by createdAt only so no composite index is required,
    // and filter for user-specific + broadcast ('all') notifications in Dart.
    return _firestore
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => AppNotification.fromMap(doc.data(), docId: doc.id))
          .where((n) => n.userId == userId || n.userId == 'all')
          .toList();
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
    await _runFirestoreSmartMatching(report);
  }

  @override
  Future<void> recomputeMatches() async {
    final snap = await _firestore.collection('reports').get();
    final reports = snap.docs
        .map((d) => ReportItem.fromMap(d.data(), docId: d.id))
        .where((r) => r.isApproved && r.status != ReportStatus.found)
        .toList();
    final lostList = reports.where((r) => r.type == ReportType.lost);
    for (final lost in lostList) {
      await _runFirestoreSmartMatching(lost, preloadedReports: reports);
    }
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
  }

  @override
  Future<void> updateReportStatus(String reportId, ReportStatus status) async {
    await _firestore
        .collection('reports')
        .doc(reportId)
        .update({'status': status.name});
  }

  @override
  Future<void> confirmMatch(String matchId) async {
    await _firestore
        .collection('matches')
        .doc(matchId)
        .update({'status': MatchStatus.confirmed.name});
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
    final participants = <String>[
      message.senderId,
      if (receiverUserId != null && receiverUserId.isNotEmpty) receiverUserId,
    ];
    final names = <String, dynamic>{
      message.senderId: message.senderName,
      if (receiverUserId != null &&
          receiverUserId.isNotEmpty &&
          receiverName != null &&
          receiverName.isNotEmpty)
        receiverUserId: receiverName,
    };

    final meta = <String, dynamic>{
      'id': message.chatId,
      'participantIds': FieldValue.arrayUnion(participants),
      'participantNames': names,
      'lastMessage': _chatSummaryText(message),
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
    if (receiverUserId != null && receiverUserId.isNotEmpty) {
      final nRef = _firestore.collection('notifications').doc();
      await nRef.set(
        AppNotification(
          id: nRef.id,
          userId: receiverUserId,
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
  Future<void> markNotificationRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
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

Set<String> _tokenize(String input) {
  final normalized = _normalizeArabic(input);
  return normalized
      .split(RegExp(r'[\s\-_,،./()]+'))
      .where((w) => w.length >= 2 && !_matchStopWords.contains(w))
      .toSet();
}

_MatchEvaluation? _evaluateReportPair(ReportItem a, ReportItem b) {
  int score = 0;
  final attrs = <String>[];

  if (a.category == b.category) {
    score += 45;
    attrs.add('الفئة');
  }

  final colorA = _normalizeArabic(a.color);
  final colorB = _normalizeArabic(b.color);
  if (colorA.isNotEmpty && colorB.isNotEmpty) {
    final colorTokensA = _tokenize(a.color);
    final colorTokensB = _tokenize(b.color);
    if (colorA.contains(colorB) ||
        colorB.contains(colorA) ||
        colorTokensA.intersection(colorTokensB).isNotEmpty) {
      score += 20;
      attrs.add('اللون');
    }
  }

  final locA = _normalizeArabic(a.location);
  final locB = _normalizeArabic(b.location);
  if (locA.isNotEmpty && locB.isNotEmpty) {
    final locTokensA = _tokenize(a.location);
    final locTokensB = _tokenize(b.location);
    if (locA.contains(locB) ||
        locB.contains(locA) ||
        locTokensA.intersection(locTokensB).isNotEmpty) {
      score += 20;
      attrs.add('الموقع القريب');
    }
  }

  final textTokensA = _tokenize('${a.title} ${a.description}');
  final textTokensB = _tokenize('${b.title} ${b.description}');
  final sharedWords = textTokensA.intersection(textTokensB);
  if (sharedWords.isNotEmpty) {
    score += (sharedWords.length >= 2 ? 25 : 15);
    attrs.add('تشابه الوصف');
  }

  if (score < 60 || attrs.isEmpty) return null;
  return _MatchEvaluation(score: score.clamp(60, 99), attributes: attrs);
}
