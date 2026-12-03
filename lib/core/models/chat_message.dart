/// Represents a single message inside a safe in-app chat thread.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.imageUrl,
    this.audioUrl,
    this.audioDurationSec,
    required this.timestamp,
    this.isRead = false,
  });

  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String text;
  final String? imageUrl;
  final String? audioUrl;
  final int? audioDurationSec;
  final DateTime timestamp;
  final bool isRead;

  factory ChatMessage.fromMap(Map<String, dynamic> map, {String? docId}) {
    return ChatMessage(
      id: (map['id'] as String?) ?? docId ?? '',
      chatId: (map['chatId'] as String?) ?? '',
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      imageUrl: map['imageUrl'] as String?,
      audioUrl: map['audioUrl'] as String?,
      audioDurationSec: (map['audioDurationSec'] as num?)?.toInt(),
      timestamp: _parseDate(map['timestamp']),
      isRead: (map['isRead'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatId': chatId,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'imageUrl': imageUrl,
      'audioUrl': audioUrl,
      'audioDurationSec': audioDurationSec,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
    };
  }

  ChatMessage copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? text,
    String? imageUrl,
    String? audioUrl,
    int? audioDurationSec,
    DateTime? timestamp,
    bool? isRead,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      audioUrl: audioUrl ?? this.audioUrl,
      audioDurationSec: audioDurationSec ?? this.audioDurationSec,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}

/// Summary metadata for an in-app chat conversation listed in [ChatsInboxScreen].
class ChatThread {
  const ChatThread({
    required this.id,
    this.reportId = '',
    this.itemTitle = '',
    this.participantIds = const [],
    this.participantNames = const {},
    this.lastMessage = '',
    this.lastSenderId = '',
    this.unreadCounts = const {},
    required this.lastMessageTime,
  });

  final String id;
  final String reportId;
  final String itemTitle;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String lastMessage;
  final String lastSenderId;
  final Map<String, int> unreadCounts;
  final DateTime lastMessageTime;

  int unreadCountFor(String myUid) {
    if (myUid.isEmpty) return 0;
    return unreadCounts[myUid] ?? 0;
  }

  String? peerIdFor(String myUid) {
    for (final id in participantIds) {
      if (id.isNotEmpty && id != myUid) return id;
    }
    return null;
  }

  String peerNameFor(String myUid, {String fallback = 'طالب السلاب'}) {
    final peerId = peerIdFor(myUid);
    if (peerId != null) {
      final candidate = (participantNames[peerId] ?? '').trim();
      if (candidate.isNotEmpty && candidate != 'مستخدم مفقود') {
        return candidate;
      }
    }
    for (final entry in participantNames.entries) {
      final val = entry.value.trim();
      if (entry.key != myUid && val.isNotEmpty && val != 'مستخدم مفقود') {
        return val;
      }
    }
    return fallback;
  }

  ChatThread copyWith({
    String? id,
    String? reportId,
    String? itemTitle,
    List<String>? participantIds,
    Map<String, String>? participantNames,
    String? lastMessage,
    String? lastSenderId,
    Map<String, int>? unreadCounts,
    DateTime? lastMessageTime,
  }) {
    return ChatThread(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      itemTitle: itemTitle ?? this.itemTitle,
      participantIds: participantIds ?? this.participantIds,
      participantNames: participantNames ?? this.participantNames,
      lastMessage: lastMessage ?? this.lastMessage,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      unreadCounts: unreadCounts ?? this.unreadCounts,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
    );
  }

  factory ChatThread.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawNames = map['participantNames'];
    final parsedNames = <String, String>{};
    if (rawNames is Map) {
      for (final entry in rawNames.entries) {
        parsedNames[entry.key.toString()] = (entry.value ?? '').toString();
      }
    }
    final rawUnread = map['unreadCounts'];
    final parsedUnread = <String, int>{};
    if (rawUnread is Map) {
      for (final entry in rawUnread.entries) {
        final v = entry.value;
        parsedUnread[entry.key.toString()] = (v is num) ? v.toInt() : 0;
      }
    }
    return ChatThread(
      id: (map['id'] as String?) ?? docId ?? '',
      reportId: (map['reportId'] as String?) ?? '',
      itemTitle: (map['itemTitle'] as String?) ?? '',
      participantIds: List<String>.from(
        (map['participantIds'] as List<dynamic>?) ?? const [],
      ),
      participantNames: parsedNames,
      lastMessage: (map['lastMessage'] as String?) ?? '',
      lastSenderId: (map['lastSenderId'] as String?) ?? '',
      unreadCounts: parsedUnread,
      lastMessageTime: ChatMessage._parseDate(map['lastMessageTime']),
    );
  }
}
