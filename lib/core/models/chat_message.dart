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
    required this.lastMessageTime,
  });

  final String id;
  final String reportId;
  final String itemTitle;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime lastMessageTime;

  String? peerIdFor(String myUid) {
    for (final id in participantIds) {
      if (id.isNotEmpty && id != myUid) return id;
    }
    return null;
  }

  String peerNameFor(String myUid, {String fallback = 'مستخدم مفقود'}) {
    final peerId = peerIdFor(myUid);
    if (peerId != null && (participantNames[peerId] ?? '').trim().isNotEmpty) {
      return participantNames[peerId]!.trim();
    }
    for (final entry in participantNames.entries) {
      if (entry.key != myUid && entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    return fallback;
  }

  factory ChatThread.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawNames = map['participantNames'];
    final parsedNames = <String, String>{};
    if (rawNames is Map) {
      for (final entry in rawNames.entries) {
        parsedNames[entry.key.toString()] = (entry.value ?? '').toString();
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
      lastMessageTime: ChatMessage._parseDate(map['lastMessageTime']),
    );
  }
}
