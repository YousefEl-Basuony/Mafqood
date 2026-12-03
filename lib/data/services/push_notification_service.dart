import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/models/app_notification.dart';
import '../../navigation/app_routes.dart';

/// Top-level background handler required by [FirebaseMessaging].
@pragma('vm:entry-point')
Future<void> mafqoodFcmBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase may already be initialized in the background isolate.
  }
}

/// Manages Firebase Cloud Messaging (FCM), local heads-up notifications,
/// user token persistence in Firestore, and notification tap navigation.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const String campusBroadcastTopic = 'mafqood_all';
  static const String _androidChannelId = 'mafqood_high_importance';
  static const String _androidChannelName = 'إشعارات مفقود';
  static const String _androidChannelDesc =
      'تنبيهات التطابقات الذكية والرسائل وإشعارات الإدارة';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final Set<String> _shownIds = <String>{};

  GlobalKey<NavigatorState>? _navigatorKey;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _firestoreNotifSub;

  bool _initialized = false;
  bool _firebaseAvailable = false;
  bool _notificationsEnabled = true;
  bool _isArabic = true;
  String? _activeUid;
  String? _currentToken;
  final DateTime _sessionStartedAt = DateTime.now();

  String? get currentToken => _currentToken;

  /// Initializes local notification channels and FCM listeners.
  Future<void> initialize({
    required GlobalKey<NavigatorState> navigatorKey,
    required bool notificationsEnabled,
    required bool isArabic,
    required bool firebaseReady,
  }) async {
    _navigatorKey = navigatorKey;
    _notificationsEnabled = notificationsEnabled;
    _isArabic = isArabic;
    _firebaseAvailable = firebaseReady;

    if (_initialized) return;
    _initialized = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        _handlePayloadTap(response.payload);
      },
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: _androidChannelDesc,
          importance: Importance.max,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    if (!_firebaseAvailable || kIsWeb) return;

    try {
      FirebaseMessaging.onBackgroundMessage(mafqoodFcmBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      await _syncTopicSubscription();

      _tokenRefreshSub = messaging.onRegistered.listen((newToken) {
        _currentToken = newToken;
        if (_activeUid != null && _activeUid!.isNotEmpty) {
          _saveTokenToFirestore(_activeUid!, newToken);
        }
      });
      await messaging.register();

      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        if (!_notificationsEnabled) return;
        final notif = message.notification;
        final title = notif?.title ?? (message.data['title'] as String?) ?? '';
        final body = notif?.body ?? (message.data['body'] as String?) ?? '';
        if (title.isEmpty && body.isEmpty) return;

        final dedupeId =
            (message.data['notificationId'] as String?) ?? message.messageId;
        showLocalNotification(
          idKey: dedupeId ?? DateTime.now().millisecondsSinceEpoch.toString(),
          title: title.isEmpty ? 'مفقود' : title,
          body: body,
          data: message.data,
        );
      });

      _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleRemoteMessageTap(message);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleRemoteMessageTap(initialMessage);
        });
      }
    } catch (e) {
      debugPrint('FCM initialization skipped: $e');
    }
  }

  /// Updates language preference for foreground notification text.
  void updateLanguage(bool isArabic) {
    _isArabic = isArabic;
  }

  /// Toggles notification alerts and campus topic subscription.
  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    await _syncTopicSubscription();
    if (_firebaseAvailable && _activeUid != null && _activeUid!.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_activeUid)
            .set({'notificationsEnabled': enabled}, SetOptions(merge: true));
      } catch (_) {}
    }
  }

  /// Associates the device FCM token with [uid] in Firestore and listens for
  /// incoming unread alerts while the app session is active.
  Future<void> syncUserToken(String? uid) async {
    _activeUid = (uid == null || uid.trim().isEmpty) ? null : uid.trim();
    await _firestoreNotifSub?.cancel();
    _firestoreNotifSub = null;

    if (!_firebaseAvailable || _activeUid == null) return;

    try {
      if (_currentToken != null) {
        await _saveTokenToFirestore(_activeUid!, _currentToken!);
      } else {
        await FirebaseMessaging.instance.register();
      }
    } catch (e) {
      debugPrint('FCM registration sync error: $e');
    }

    _firestoreNotifSub = FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(15)
        .snapshots()
        .listen(
      (snap) {
        if (!_notificationsEnabled) return;
        for (final change in snap.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final data = change.doc.data();
          if (data == null) continue;
          final notif = AppNotification.fromMap(data, docId: change.doc.id);
          final isTarget =
              notif.userId == _activeUid || notif.userId == 'all';
          if (!isTarget || notif.isRead) continue;
          // Avoid replaying historical alerts created before app startup.
          if (notif.createdAt.isBefore(_sessionStartedAt)) continue;

          showLocalNotification(
            idKey: notif.id,
            title: notif.localizedTitle(_isArabic),
            body: notif.localizedBody(_isArabic),
            data: {
              'notificationId': notif.id,
              'type': notif.type.name,
              if (notif.relatedId != null) 'relatedId': notif.relatedId!,
            },
          );
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _saveTokenToFirestore(String uid, String token) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {
          'fcmToken': token,
          'fcmTokens': FieldValue.arrayUnion([token]),
          'notificationsEnabled': _notificationsEnabled,
          'fcmUpdatedAt': DateTime.now().toIso8601String(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Saving FCM token failed: $e');
    }
  }

  Future<void> _syncTopicSubscription() async {
    if (!_firebaseAvailable || kIsWeb) return;
    try {
      if (_notificationsEnabled) {
        await FirebaseMessaging.instance.subscribeToTopic(campusBroadcastTopic);
      } else {
        await FirebaseMessaging.instance
            .unsubscribeFromTopic(campusBroadcastTopic);
      }
    } catch (_) {}
  }

  /// Displays a heads-up notification, deduplicated by [idKey].
  Future<void> showLocalNotification({
    required String idKey,
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    if (!_notificationsEnabled || _shownIds.contains(idKey)) return;
    _shownIds.add(idKey);

    final notificationId = idKey.hashCode & 0x7fffffff;
    const androidDetails = AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      notificationId,
      title,
      body,
      details,
      payload: jsonEncode(data),
    );
  }

  void _handleRemoteMessageTap(RemoteMessage message) {
    _navigateFromData(message.data);
  }

  void _handlePayloadTap(String? payload) {
    if (payload == null || payload.isEmpty) {
      _navigatorKey?.currentState?.pushNamed(AppRoutes.notifications);
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        _navigateFromData(decoded);
        return;
      }
    } catch (_) {}
    _navigatorKey?.currentState?.pushNamed(AppRoutes.notifications);
  }

  void _navigateFromData(Map<String, dynamic> data) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return;
    final type = (data['type'] ?? '').toString();
    final relatedId = (data['relatedId'] ?? '').toString();

    if (type == 'message' && relatedId.isNotEmpty) {
      nav.pushNamed(
        AppRoutes.safeChat,
        arguments: {
          'chatId': relatedId,
          'peerName': (data['peerName'] ?? 'مستخدم مفقود').toString(),
          'peerUserId': (data['peerUserId'] ?? '').toString(),
          'itemTitle': (data['itemTitle'] ?? 'بلاغ مفقود').toString(),
        },
      );
      return;
    }
    if (type == 'match') {
      nav.pushNamed(AppRoutes.smartMatches);
      return;
    }
    nav.pushNamed(AppRoutes.notifications);
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _onMessageSub?.cancel();
    await _onOpenedSub?.cancel();
    await _firestoreNotifSub?.cancel();
  }
}
